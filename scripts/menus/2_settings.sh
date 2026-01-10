#!/bin/sh
# Copyright (C) Juewuy

[ -n "$__IS_MODULE_2_SETTINGS_LOADED" ] && return
__IS_MODULE_2_SETTINGS_LOADED=1

# Feature Settings
settings() {
    while true; do
        # Get default display settings
        [ -z "$skip_cert" ] && skip_cert=ON
        [ -z "$sniffer" ] && sniffer=OFF
        [ -z "$dns_mod" ] && dns_mod='redir_host'

        echo "-----------------------------------------------"
        echo -e "\033[30;47mWelcome to the Feature Settings Menu:\033[0m"
        echo "-----------------------------------------------"
        echo -e " 1 Routing Mode:    \033[36m$redir_mod\033[0m"
        echo -e " 2 DNS Settings:    \033[36m$dns_mod\033[0m"
        echo -e " 3 Transparent Proxy \033[32mTraffic Filtering\033[0m"
        [ "$disoverride" != "1" ] && {
            echo -e " 4 Skip Cert Verification: \033[36m$skip_cert\033[0m"
            echo -e " 5 Enable Domain Sniffing: \033[36m$sniffer\033[0m"
            echo -e " 6 Custom \033[32mPorts & Secret Key\033[0m"
        }
        echo -e " 8 IPv6 Settings:   \033[36m$ipv6_redir\033[0m"
        echo "-----------------------------------------------"
        echo -e " 9 \033[31mReset/Backup/Restore\033[0m Script Settings"
        echo -e " 0 Return to Main Menu \033[0m"
        echo "-----------------------------------------------"
        read -p "Please enter the corresponding number > " num
        case "$num" in
        "" | 0)
            break
            ;;
        1)
            if [ "$USER" != "root" -a "$USER" != "admin" ]; then
                echo "-----------------------------------------------"
                read -p "Non-root users may not be able to configure other modes correctly! Try anyway? (1/0) > " res
                [ "$res" = 1 ] && set_redir_mod
            else
                set_redir_mod
            fi
            sleep 1
            ;;
        2)
            . "$CRASHDIR"/menus/dns.sh && set_dns_mod
            sleep 1
            ;;
        3)
            . "$CRASHDIR"/menus/fw_filter.sh && set_fw_filter
            sleep 1
            ;;
        4)
            echo "-----------------------------------------------"
            if [ "$skip_cert" = "OFF" ] >/dev/null 2>&1; then
                echo -e "\033[33mSkip local certificate verification enabled!!\033[0m"
                skip_cert=ON
            else
                echo -e "\033[33mSkip local certificate verification disabled!!\033[0m"
                skip_cert=OFF
            fi
            setconfig skip_cert $skip_cert
            ;;
        5)
            echo "-----------------------------------------------"
            if [ "$sniffer" = "OFF" ]; then
                if [ "$crashcore" = "clash" ]; then
                    rm -rf ${TMPDIR}/CrashCore
                    rm -rf "$CRASHDIR"/CrashCore
                    rm -rf "$CRASHDIR"/CrashCore.tar.gz
                    crashcore=meta
                    setconfig crashcore $crashcore
                    echo "Switched ShellCrash core to Meta core! Domain sniffing depends on Meta or high-version clashpre cores!"
                fi
                sniffer=ON
            elif [ "$crashcore" = "clashpre" -a "$dns_mod" = "redir_host" ]; then
                echo -e "\033[31mCannot disable when using clashpre core and redir-host mode is active!\033[0m"
            else
                sniffer=OFF
            fi
            setconfig sniffer $sniffer
            ;;
        6)
            if [ -n "$(pidof CrashCore)" ]; then
                echo "-----------------------------------------------"
                echo -e "\033[33mService is running, it must be stopped first!\033[0m"
                read -p "Stop the service? (1/0) > " res
                if [ "$res" = "1" ]; then
                    "$CRASHDIR"/start.sh stop
                    set_adv_config
                fi
            else
                set_adv_config
            fi
            ;;
        8)
            set_ipv6
            ;;
        9)
            echo "-----------------------------------------------"
            echo -e " 1 Backup Script Settings"
            echo -e " 2 Restore Script Settings"
            echo -e " 3 Reset Script Settings"
            echo -e " 0 Return to Upper Menu"
            echo "-----------------------------------------------"
            read -p "Please enter the corresponding number > " num
            if [ -z "$num" ]; then
                errornum
            elif [ "$num" = 0 ]; then
                i=
            elif [ "$num" = 1 ]; then
                cp -f "$CFG_PATH" "$CFG_PATH".bak
                echo -e "\033[32mScript settings backed up!\033[0m"
            elif [ "$num" = 2 ]; then
                if [ -f "$CFG_PATH.bak" ]; then
                    mv -f "$CFG_PATH" "$CFG_PATH".bak2
                    mv -f "$CFG_PATH".bak "$CFG_PATH"
                    mv -f "$CFG_PATH".bak2 "$CFG_PATH".bak
                    echo -e "\033[32mScript settings restored! (Overwritten config has been backed up!)\033[0m"
                else
                    echo -e "\033[31mBackup file not found, please backup script settings first!\033[0m"
                fi
            elif [ "$num" = 3 ]; then
                mv -f "$CFG_PATH" "$CFG_PATH".bak
                . "$CRASHDIR"/init.sh >/dev/null
                echo -e "\033[32mScript settings reset! (Old file has been backed up!)\033[0m"
            fi
            echo -e "\033[33mPlease restart the script!\033[0m"
            exit 0
            ;;
        *)
            errornum
            sleep 1
            break
            ;;
        esac
    done
}

set_redir_config() {
    setconfig redir_mod $redir_mod
    setconfig dns_mod $dns_mod
    echo "-----------------------------------------------"
    echo -e "\033[36mSet to $redir_mod !!\033[0m"
}

# Routing Mode Settings
set_redir_mod() {
    while true; do
        [ -n "$(ls /dev/net/tun 2>/dev/null)" ] || ip tuntap >/dev/null 2>&1 || modprobe tun 2>/dev/null && sup_tun=1
        [ -z "$firewall_area" ] && firewall_area=1
        [ -z "$redir_mod" ] && [ "$USER" = "root" -o "$USER" = "admin" ] && redir_mod='Redir Mode'
        [ -z "$redir_mod" ] && redir_mod='Pure Mode'
        firewall_area_dsc=$(echo "LAN-Only Host-Only LAN+Host Pure-Mode Bypass-Forwarding($bypass_host)" | cut -d' ' -f$firewall_area)
        echo "-----------------------------------------------"
        echo -e "Current routing mode: \033[47;30m$redir_mod\033[0m; ShellCrash core: \033[47;30m $crashcore \033[0m"
        echo -e "\033[33mService needs a manual restart after switching modes to take effect!\033[0m"
        echo "-----------------------------------------------"
        [ $firewall_area -le 3 ] && {
            echo -e " 1 \033[32mRedir Mode\033[0m:    Redir forwards TCP, not UDP"
            echo -e " 2 \033[36mMixed Mode\033[0m:    Redir forwards TCP, Tun forwards UDP"
            echo -e " 3 \033[32mTproxy Mode\033[0m:   Tproxy forwards TCP & UDP"
            echo -e " 4 \033[33mTun Mode\033[0m:      Tun forwards TCP & UDP (High load, not recommended)"
            echo "-----------------------------------------------"
        }
        [ "$firewall_area" = 5 ] && {
            echo -e " 5 \033[32mTCP Bypass\033[0m:    Forward only TCP traffic to bypass gateway"
            echo -e " 6 \033[36mT&U Bypass\033[0m:    Forward TCP & UDP traffic to bypass gateway"
            echo "-----------------------------------------------"
        }
        echo -e " 7 Hijack Range:    \033[47;30m$firewall_area_dsc\033[0m"
        echo -e " 8 Container/VM Hijack: \033[47;30m$vm_redir\033[0m"
        echo -e " 9 Switch Firewall App: \033[47;30m$firewall_mod\033[0m"
        echo "-----------------------------------------------"
        echo " 0 Return to Upper Menu"
        read -p "Please enter the corresponding number > " num
        case "$num" in
        "" | 0)
            break
            ;;
        1)
            redir_mod='Redir Mode'
            set_redir_config
            ;;
        2)
            if [ -n "$sup_tun" ]; then
                redir_mod='Mixed Mode'
                set_redir_config
            else
                echo -e "\033[31mTun kernel module not detected, try another mode or install dependencies!\033[0m"
                sleep 1
            fi
            ;;
        3)
            if [ "$firewall_mod" = "iptables" ]; then
                if [ -f /etc/init.d/qca-nss-ecm -a "$systype" = "mi_snapshot" ]; then
                    read -p "Xiaomi QOS service conflicts with this mode, disable it? (1/0) > " res
                    [ "$res" = '1' ] && {
                        /data/shellcrash_init.sh tproxyfix
                        redir_mod='Tproxy Mode'
                        set_redir_config
                    }
                elif grep -qE '^TPROXY$' /proc/net/ip_tables_targets || modprobe xt_TPROXY >/dev/null 2>&1; then
                    redir_mod='Tproxy Mode'
                    set_redir_config
                else
                    echo -e "\033[31miptables-mod-tproxy not detected, try another mode or install dependencies!\033[0m"
                    sleep 1
                fi
            elif [ "$firewall_mod" = "nftables" ]; then
                if modprobe nft_tproxy >/dev/null 2>&1 || lsmod 2>/dev/null | grep -q nft_tproxy; then
                    redir_mod='Tproxy Mode'
                    set_redir_config
                else
                    echo -e "\033[31mnft_tproxy kernel module not detected, try another mode or install dependencies!\033[0m"
                    sleep 1
                fi
            fi
            ;;
        4)
            if [ -n "$sup_tun" ]; then
                redir_mod='Tun Mode'
                set_redir_config
            else
                echo -e "\033[31mTun kernel module not detected, try another mode or install dependencies!\033[0m"
                sleep 1
            fi
            ;;
        5)
            redir_mod='TCP Bypass'
            set_redir_config
            ;;
        6)
            redir_mod='T&U Bypass'
            set_redir_config
            ;;
        7)
            set_firewall_area
            ;;
        8)
            set_firewall_vm
            ;;
        9)
            if [ "$firewall_mod" = 'iptables' ]; then
                if nft add table inet shellcrash 2>/dev/null; then
                    firewall_mod=nftables
                    redir_mod='Redir Mode'
                    setconfig redir_mod $redir_mod
                else
                    echo -e "\033[31mnftables not installed or version too low (<1.0.2), cannot switch!\033[0m"
                fi
            elif [ "$firewall_mod" = 'nftables' ]; then
                if ckcmd iptables; then
                    firewall_mod=iptables
                    redir_mod='Redir Mode'
                    setconfig redir_mod $redir_mod
                else
                    echo -e "\033[31miptables not installed, cannot switch!\033[0m"
                fi
            else
                iptables -j REDIRECT -h >/dev/null 2>&1 && firewall_mod=iptables
                nft add table inet shellcrash 2>/dev/null && firewall_mod=nftables
                if [ -n "$firewall_mod" ]; then
                    redir_mod='Redir Mode'
                    setconfig redir_mod $redir_mod
                    setconfig firewall_mod $firewall_mod
                else
                    echo -e "\033[31mNo available firewall app (iptables/nftables) detected, cannot switch!\033[0m"
                fi
            fi
            sleep 1
            setconfig firewall_mod $firewall_mod
            ;;
        *)
            errornum
            sleep 1
            break
            ;;
        esac
    done
}

set_adv_config() { # Port Settings
    . "$CFG_PATH" >/dev/null
    [ -z "$secret" ] && secret=NotSet
    [ -z "$table" ] && table=100
    [ -z "$authentication" ] && auth=NotSet || auth=******
    inputport() {
        read -p "Please enter port number (1-65535) > " portx
		. "$CRASHDIR"/menus/check_port.sh # Load test function
        if check_port "$portx"; then
            setconfig "$xport" "$portx"
            echo -e "\033[32mSet successfully!!!\033[0m"
			set_adv_config
		else
			sleep 1
		fi	
    }
    echo "-----------------------------------------------"
    echo -e " 1 Modify Http/Socks5 Port:    \033[36m$mix_port\033[0m"
    echo -e " 2 Set Http/Socks5 Password:   \033[36m$auth\033[0m"
    echo -e " 3 Modify Redir/Tproxy Port:   \033[36m$redir_port,$((redir_port + 1))\033[0m"
    echo -e " 4 Modify DNS Listen Port:     \033[36m$dns_port\033[0m"
    echo -e " 5 Modify Dashboard Port:      \033[36m$db_port\033[0m"
    echo -e " 6 Set Dashboard Password:     \033[36m$secret\033[0m"
    echo -e " 8 Custom Host Address:        \033[36m$host\033[0m"
    echo -e " 9 Custom Routing Table:       \033[36m$table,$((table + 1))\033[0m"
    echo -e " 0 Return to Upper Menu"
    read -p "Please enter the corresponding number > " num
    case "$num" in
    0) ;;
    1)
        xport=mix_port
        inputport
	;;
    2)
        echo "-----------------------------------------------"
        echo -e "Format must be \033[32m username:password \033[0m, use a lowercase colon!"
        echo -e "Try not to use special symbols to avoid unknown errors!"
        echo "Enter 0 to delete password"
        echo "-----------------------------------------------"
        read -p "Enter Http/Socks5 username and password > " input
        if [ "$input" = "0" ]; then
            authentication=""
            setconfig authentication
            echo Password removed!
        else
            if [ "$local_proxy" = "ON" -a "$local_type" = "Environment" ]; then
                echo "-----------------------------------------------"
                echo -e "\033[33mPlease disable host hijack first or use enhanced mode!\033[0m"
                sleep 1
            else
                authentication=$(echo $input | grep :)
                if [ -n "$authentication" ]; then
                    setconfig authentication "'$authentication'"
                    echo -e "\033[32mSet successfully!!!\033[0m"
                else
                    echo -e "\033[31mInvalid input, please try again!\033[0m"
                fi
            fi
        fi
        set_adv_config
	;;
    3)
        xport=redir_port
        inputport
	;;
    4)
        xport=dns_port
        inputport
	;;
    5)
        xport=db_port
        inputport
	;;
    6)
        read -p "Enter dashboard password (enter 0 to delete) > " secret
        if [ -n "$secret" ]; then
            [ "$secret" = "0" ] && secret=""
            setconfig secret $secret
            echo -e "\033[32mSet successfully!!!\033[0m"
        fi
        set_adv_config
	;;
    8)
        echo "-----------------------------------------------"
        echo -e "\033[33mIf your LAN subnet is not 192.168.x, 172.16.x, or 10.x, please modify it!\033[0m"
        echo -e "\033[31mIf the host IP changes, be sure to update this setting!\033[0m"
        echo "-----------------------------------------------"
        read -p "Enter custom host address (enter 0 to remove) > " host
        if [ "$host" = "0" ]; then
            host=""
            setconfig host "$host"
            echo -e "\033[32mCustom host address removed, please rerun script to auto-detect host!!!\033[0m"
            exit 0
        elif [ -n "$(echo $host | grep -E -o '\<([1-9]|[1-9][0-9]|1[0-9]{2}|2[01][0-9]|22[0-3])\>(\.\<([0-9]|[0-9][0-9]|1[0-9]{2}|2[0-4][0-9]|25[0-5])\>){2}\.\<([1-9]|[0-9][0-9]|1[0-9]{2}|2[0-4][0-9]|25[0-4])\>')" ]; then
            setconfig host "$host"
            echo -e "\033[32mSet successfully!!!\033[0m"
        else
            host=""
            echo -e "\033[31mInput error, please check carefully!!!\033[0m"
        fi
        sleep 1
        set_adv_config
	;;
    9)
        echo "-----------------------------------------------"
        echo -e "\033[33mOnly set if routing table conflicts occur in Tproxy, Tun, or Mixed mode!\033[0m"
        read -p "Enter routing table address (Leave default if unsure! Suggest 102-125) > " table
        if [ -n "$table" ]; then
            [ "$table" = "0" ] && table="100"
            setconfig table "$table"
            echo -e "\033[32mSet successfully!!!\033[0m"
        fi
        set_adv_config
	;;
    *)
        errornum
	;;
    esac
}
set_firewall_area() { # Hijack Range Settings
    [ -z "$vm_redir" ] && vm_redir='OFF'
    echo "-----------------------------------------------"
    echo -e "\033[31mNote:\033[0m For bridged Docker/VM traffic, please enable separately!"
    echo -e "\033[33mIf using 3rd-party DNS (e.g. smartdns), do not hijack host traffic or run as shellcrash user!\033[0m"
    echo "-----------------------------------------------"
    echo -e " 1 \033[32mHijack LAN traffic only\033[0m"
    echo -e " 2 \033[36mHijack Host traffic only\033[0m"
    echo -e " 3 \033[32mHijack LAN + Host traffic\033[0m"
    echo -e " 4 No traffic hijacking (Pure Mode)\033[0m"
    #echo -e " 5 \033[33m转发局域网流量到旁路由设备\033[0m"
    echo -e " 0 Return to Upper Menu"
    echo "-----------------------------------------------"
    read -p "Please enter the corresponding number > " num
    case "$num" in
    0) ;;
    [1-4])
        [ $firewall_area -ge 4 ] && {
            redir_mod='Redir Mode'
            setconfig redir_mod $redir_mod
        }
        [ "$num" = 4 ] && {
            redir_mod='Pure Mode'
            setconfig redir_mod $redir_mod
        }
        firewall_area=$num
        setconfig firewall_area $firewall_area
	;;
    5)
        echo "-----------------------------------------------"
        echo -e "\033[31mNote:\033[0m This feature carries risks; do not attempt without network knowledge!"
        echo -e "\033[33mDescription:\033[0m Configures firewall forwarding only (no core startup); client setup not required."
        echo -e "\033[33mDescription:\033[0m Supports firewall split and filtering, some tasks, but no IPv6 support!"
        echo -e "\033[31mNote:\033[0m For UDP proxy, ensure the bypass gateway supports UDP proxying!"
        echo -e "\033[31mNote:\033[0m If using systemd, the core will still run idle; Conservative mode suggested!"
        echo "-----------------------------------------------"
        read -p "Enter Bypass Gateway IPv4 address > " bypass_host
        [ -n "$bypass_host" ] && {
            firewall_area=$num
            setconfig firewall_area $firewall_area
            setconfig bypass_host $bypass_host
            redir_mod='TCP Bypass'
            setconfig redir_mod $redir_mod
        }
	;;
    *) errornum ;;
    esac
    sleep 1
}
set_firewall_vm(){
	if [ -n "$vm_ipv4" ]; then
		vm_des='Currently hijacked'
	else
		vm_ipv4=$(ip a 2>&1 | grep -w 'inet' | grep 'global' | grep 'brd' | grep -E 'docker|podman|virbr|vnet|ovs|vmbr|veth|vmnic|vboxnet|lxcbr|xenbr|vEthernet' | sed 's/.*inet.//g' | sed 's/ br.*$//g' | sed 's/metric.*$//g' | tr '\n' ' ')
		vm_des='Currently detected'
	fi
	echo "-----------------------------------------------"
	echo -e "$vm_des container/VM subnet: \033[32m$vm_ipv4\033[0m"
	echo -e "If subnet is missing, start the container first or set manually."
	echo "-----------------------------------------------"
	echo -e " 1 \033[32mEnable hijack with default subnet\033[0m"
	echo -e " 2 \033[36mEnable hijack with custom subnet\033[0m"
	echo -e " 3 \033[31mDisable hijack\033[0m"
	echo -e " 0 Return to Upper Menu"
	echo "-----------------------------------------------"
	read -p "Please enter the corresponding number > " num
	case "$num" in
	1)
		if [ -n "$vm_ipv4" ]; then
			vm_redir=ON
		else
			echo -e "\033[33mStart container first or set subnet manually\033[0m"
		fi
	;;
	2)
		echo -e "Space-separated subnets; use [ip route] after starting container to check."
		echo -e "Example: \033[32m10.88.0.0/16 172.17.0.0/16\033[0m"
		read -p "Enter custom subnet > " text
		[ -n "$text" ] && vm_ipv4=$text && vm_redir=ON
	;;
	3)
		vm_redir=OFF
		unset vm_ipv4
	;;
	*) ;;
	esac
	setconfig vm_redir $vm_redir
	setconfig vm_ipv4 "'$vm_ipv4'"
}
set_ipv6() { # IPv6 Settings
    [ -z "$ipv6_redir" ] && ipv6_redir=OFF
    [ -z "$ipv6_dns" ] && ipv6_dns=ON
    echo "-----------------------------------------------"
    echo -e " 1 IPv6 Transparent Routing: \033[36m$ipv6_redir\033[0m  -- Hijack IPv6 traffic"
    [ "$disoverride" != "1" ] && echo -e " 2 IPv6-DNS Resolution:     \033[36m$ipv6_dns\033[0m  -- Built-in DNS returns IPv6 addresses"
    echo -e " 0 Return to Upper Menu"
    echo "-----------------------------------------------"
    read -p "Please enter the corresponding number > " num
    case "$num" in
    0) ;;
    1)
        if [ "$ipv6_redir" = "OFF" ]; then
            ipv6_support=ON
            ipv6_redir=ON
            sleep 2
        else
            ipv6_redir=OFF
        fi
        setconfig ipv6_redir $ipv6_redir
        setconfig ipv6_support $ipv6_support
        set_ipv6
	;;
    2)
        [ "$ipv6_dns" = "OFF" ] && ipv6_dns=ON || ipv6_dns=OFF
        setconfig ipv6_dns $ipv6_dns
        set_ipv6
	;;
    *)
        errornum
	;;
    esac
}
