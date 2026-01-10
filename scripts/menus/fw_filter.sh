#!/bin/sh
# Copyright (C) Juewuy

[ -n "$__IS_MODULE_FW_FILTER_LOADED" ] && return
__IS_MODULE_FW_FILTER_LOADED=1

set_fw_filter(){ # Traffic Filtering
	[ -z "$common_ports" ] && common_ports=ON
	[ -z "$quic_rj" ] && quic_rj=OFF
    [ -z "$cn_ip_route" ] && cn_ip_route=OFF	
	touch "$CRASHDIR"/configs/mac "$CRASHDIR"/configs/ip_filter
	[ -z "$(cat "$CRASHDIR"/configs/mac "$CRASHDIR"/configs/ip_filter 2>/dev/null)" ] && mac_return=OFF || mac_return=ON
	echo "-----------------------------------------------"
    echo -e " 1 Filter Unused Ports: 	\033[36m$common_ports\033[0m	----Used to filter P2P traffic"
    echo -e " 2 Filter LAN Devices:	\033[36m$mac_return\033[0m	----Use Black/White list for filtering"
    echo -e " 3 Filter QUIC Protocol:	\033[36m$quic_rj\033[0m	----Optimize video performance"
    echo -e " 4 Filter CN_IP(6) List:	\033[36m$cn_ip_route\033[0m	----Optimize performance, incompatible with Fake-ip"
	echo -e " 5 Custom Transparent Route IPv4 Ranges:	Suitable for complex networks like VLAN"
	echo -e " 6 Custom Reserved IPv4 Ranges:	Environment requiring reserved addresses as access targets"
    echo "-----------------------------------------------"
    echo -e " 0 Return to Previous Menu \033[0m"
    echo "-----------------------------------------------"
    read -p "Please enter the corresponding number > " num
    case "$num" in
    0)
	;;
    1)
        echo "-----------------------------------------------"
        if [ -n "$(pidof CrashCore)" ] && [ "$firewall_mod" = 'iptables' ]; then
            read -p "Service will stop during switch. Continue? (1/0) > " res
            [ "$res" = 1 ] && "$CRASHDIR"/start.sh stop && set_common_ports
        else
            set_common_ports
        fi
        set_fw_filter
	;;
    2)
        checkcfg_mac=$(cat "$CRASHDIR"/configs/mac)
        fw_filter_lan
        if [ -n "$PID" ]; then
            checkcfg_mac_new=$(cat "$CRASHDIR"/configs/mac)
            [ "$checkcfg_mac" != "$checkcfg_mac_new" ] && checkrestart
        fi
        set_fw_filter
	;;
    3)
        echo "-----------------------------------------------"
        if [ -n "$(echo "$redir_mod" | grep -oE 'Mixed|Tproxy|Tun')" ]; then
            if [ "$quic_rj" = "OFF" ]; then
                echo -e "\033[33mQUIC traffic has been prohibited via ShellCrash kernel!!\033[0m"
                quic_rj=ON
            else
                echo -e "\033[33mQUIC protocol prohibition has been cancelled!!\033[0m"
                quic_rj=OFF
            fi
            setconfig quic_rj $quic_rj
        else
            echo -e "\033[33mCurrent mode does not proxy UDP traffic by default, no setup needed!!\033[0m"
        fi
        sleep 1
        set_fw_filter
	;;
    4)
        if [ -n "$(ipset -v 2>/dev/null)" ] || [ "$firewall_mod" = 'nftables' ]; then
            if [ "$cn_ip_route" = "OFF" ]; then
                echo -e "\033[32mCN_IP bypass kernel feature enabled!!\033[0m"
                echo -e "\033[31mAttention!!! This will cause Global Mode and all CN-related rules to fail!!!\033[0m"
                cn_ip_route=ON
                sleep 2
            else
                echo -e "\033[33mCN_IP bypass kernel feature disabled!!\033[0m"
                cn_ip_route=OFF
            fi
            setconfig cn_ip_route $cn_ip_route
        else
            echo -e "\033[31mCurrent device lacks ipset module or is not using nftables mode, cannot enable bypass!!\033[0m"
            sleep 1
        fi
        set_fw_filter
	;;
    5)
        set_cust_host_ipv4
        set_fw_filter
	;;
    6)
        [ -z "$reserve_ipv4" ] && reserve_ipv4="0.0.0.0/8 10.0.0.0/8 127.0.0.0/8 100.64.0.0/10 169.254.0.0/16 172.16.0.0/12 192.168.0.0/16 224.0.0.0/4 240.0.0.0/4"
        echo -e "Current ranges: \033[36m$reserve_ipv4\033[0m"
        echo -e "\033[33mAddresses must be space-separated. Incorrect settings may cause network loops or startup errors. Use caution!\033[0m"
        read -p "Please enter > " text
        if [ -n "$(
            echo $text | grep -E "(((25[0-5]|2[0-4][0-9]|1[0-9]{2}|[1-9]?[0-9])\.){3}(25[0-5]|2[0-4][0-9]|1[0-9]{2}|[1-9]?[0-9])/(3[0-2]|[1-2]?[0-9]))( +|$)+"
        )" ]; then
            reserve_ipv4="$text"
            echo -e "Reserved address ranges set to: \033[32m$reserve_ipv4\033[0m"
            setconfig reserve_ipv4 "'$reserve_ipv4'"
        else
            echo -e "\033[31mInvalid input, operation cancelled!\033[0m"
        fi
        sleep 1
        set_fw_filter
	;;
    *)
        errornum
	;;
    esac
}
set_common_ports() {
	[ -z "$multiport" ] && multiport='22,80,443,8080,8443'
	echo "-----------------------------------------------"
	echo -e "\033[31mNote:\033[0m In MIX mode, all traffic from unused ports sourced from fake-ip will not be filtered"
	[ -n "$common_ports" ] && 
	echo -e "Current allowed ports: \033[36m$multiport\033[0m"
	echo "-----------------------------------------------"
	echo -e " 1 Enable/Disable Port Filtering:	\033[36m$common_ports\033[0m"
	echo -e " 2 Add Allowed Port"
	echo -e " 3 Remove Specific Allowed Port"
	echo -e " 4 Reset to Default Allowed Ports"
	echo -e " 5 Reset to Legacy Allowed Ports"
	echo -e " 0 Return to Previous Menu"
	echo "-----------------------------------------------"
	read -p "Please enter the corresponding number > " num
	case $num in
	1)
		if [ "$common_ports" = ON ];then
			common_ports=OFF
		else
			common_ports=ON
		fi
		setconfig common_ports "$common_ports"
		set_common_ports
	;;
	2)
		port_count=$(echo "$multiport" | awk -F',' '{print NF}' )
		if [ "$port_count" -ge 15 ];then
			echo -e "\033[31mMaximum of 15 allowed ports supported. Please remove some first!\033[0m"
		else
			read -p "Enter port number to allow > " port
			if echo ",$multiport," | grep -q ",$port,";then	
				echo -e "\033[31mInput error! Port already added!\033[0m"
			elif [ "$port" -lt 1 ] || [ "$port" -gt 65535 ]; then
				echo -e "\033[31mInput error! Please enter a valid value (1-65535)!\033[0m"
			else
				multiport=$(echo "$multiport,$port" | sed "s/^,//")
				setconfig multiport "$multiport"
			fi
		fi
		sleep 1
		set_common_ports
	;;
	3)
		read -p "Enter port number to remove > " port
		if echo ",$multiport," | grep -q ",$port,";then	
			if [ "$port" -lt 1 ] || [ "$port" -gt 65535 ]; then
				echo -e "\033[31mInput error! Please enter a valid value (1-65535)!\033[0m"
			else
				multiport=$(echo ",$multiport," | sed "s/,$port//; s/^,//; s/,$//")
				setconfig multiport "$multiport"
			fi
		else
			echo -e "\033[31mInput error! Please enter an existing port!\033[0m"
		fi
		sleep 1
		set_common_ports
	;;
	4)
		multiport=''
		setconfig multiport
		sleep 1
		set_common_ports
	;;
	5)
		multiport='22,80,143,194,443,465,587,853,993,995,5222,8080,8443'
		setconfig multiport "$multiport"
		sleep 1
		set_common_ports
	;;
	*)
		errornum
	;;
	esac
}
set_cust_host_ipv4() { # Custom IPv4 Transparent Route Ranges
	[ -z "$replace_default_host_ipv4" ] && replace_default_host_ipv4="OFF"
	echo "-----------------------------------------------"
	echo -e "Current default transparent routing ranges: \033[32m$(ip a 2>&1 | grep -w 'inet' | grep 'global' | grep 'br' | grep -v 'iot' | grep -E ' 1(92|0|72)\.' | sed 's/.*inet.//g' | sed 's/br.*$//g' | sed 's/metric.*$//g' | tr '\n' ' ' && echo) \033[0m"
	echo -e "Current custom ranges added: \033[36m$cust_host_ipv4\033[0m"
	echo "-----------------------------------------------"
	echo -e " 1 Remove all custom ranges"
	echo -e " 2 Override default ranges with custom ones	\033[36m$replace_default_host_ipv4\033[0m"
	echo -e " 0 Return to Previous Menu"
	read -p "Enter the index or a new range to add > " text
	case "$text" in
	2)
		if [ "$replace_default_host_ipv4" == "OFF" ]; then
			replace_default_host_ipv4="ON"
		else
			replace_default_host_ipv4="OFF"
		fi
		setconfig replace_default_host_ipv4 "$replace_default_host_ipv4"
		set_cust_host_ipv4
		;;
	1)
		unset cust_host_ipv4
		setconfig cust_host_ipv4
		set_cust_host_ipv4
		;;
	0) ;;
	*)
		if [ -n "$(echo $text | grep -Eo '^([0-9]{1,3}\.){3}[0-9]{1,3}/[0-9]{1,2}'$)" -a -z "$(echo $cust_host_ipv4 | grep "$text")" ]; then
			cust_host_ipv4="$cust_host_ipv4 $text"
			setconfig cust_host_ipv4 "'$cust_host_ipv4'"
		else
			echo "-----------------------------------------------"
			echo -e "\033[31mPlease enter a valid network range address!\033[0m"
		fi
		sleep 1
		set_cust_host_ipv4
		;;
	esac
}
fw_filter_lan() { # LAN Device Filtering
    get_devinfo() {
        dev_ip=$(cat $dhcpdir | grep " $dev " | awk '{print $3}') && [ -z "$dev_ip" ] && dev_ip=$dev
        dev_mac=$(cat $dhcpdir | grep " $dev " | awk '{print $2}') && [ -z "$dev_mac" ] && dev_mac=$dev
        dev_name=$(cat $dhcpdir | grep " $dev " | awk '{print $4}') && [ -z "$dev_name" ] && dev_name='Unknown Device'
    }
    add_mac() {
        echo "-----------------------------------------------"
        echo Added MAC addresses:
        cat "$CRASHDIR"/configs/mac 2>/dev/null
        echo "-----------------------------------------------"
        echo -e "\033[33mIndex   Device IP       Device MAC       Device Name\033[32m"
        cat $dhcpdir | awk '{print " "NR" "$3,$2,$4}'
        echo -e "\033[0m-----------------------------------------------"
        echo -e "Manual MAC entry only supports \033[32mxx:xx:xx:xx:xx:xx\033[0m format"
        echo -e " 0 or Enter to Finish Adding"
        echo "-----------------------------------------------"
        read -p "Enter index or MAC address > " num
        if [ -z "$num" -o "$num" = 0 ]; then
            i=
        elif [ -n "$(echo $num | grep -aE '^([0-9A-Fa-f]{2}[:]){5}([0-9A-Fa-f]{2})$')" ]; then
            if [ -z "$(cat "$CRASHDIR"/configs/mac | grep -E "$num")" ]; then
                echo $num | grep -oE '^([0-9A-Fa-f]{2}[:]){5}([0-9A-Fa-f]{2})$' >>"$CRASHDIR"/configs/mac
            else
                echo "-----------------------------------------------"
                echo -e "\033[31mDevice already added, do not duplicate!\033[0m"
            fi
            add_mac
        elif [ $num -le $(cat $dhcpdir 2>/dev/null | awk 'END{print NR}') ]; then
            macadd=$(cat $dhcpdir | awk '{print $2}' | sed -n "$num"p)
            if [ -z "$(cat "$CRASHDIR"/configs/mac | grep -E "$macadd")" ]; then
                echo $macadd >>"$CRASHDIR"/configs/mac
            else
                echo "-----------------------------------------------"
                echo -e "\033[31mDevice already added, do not duplicate!\033[0m"
            fi
            add_mac
        else
            echo "-----------------------------------------------"
            echo -e "\033[31mInvalid input, please retry!\033[0m"
            add_mac
        fi
    }
    add_ip() {
        echo "-----------------------------------------------"
        echo "Added IP addresses/ranges:"
        cat "$CRASHDIR"/configs/ip_filter 2>/dev/null
        echo "-----------------------------------------------"
        echo -e "\033[33mIndex   Device IP     Device Name\033[32m"
        cat $dhcpdir | awk '{print " "NR" "$3,$4}'
        echo -e "\033[0m-----------------------------------------------"
        echo -e "Manual entry supports \033[32m 192.168.1.0/24\033[0m or \033[32m192.168.1.0\033[0m"
        echo -e "IPv6 filtering not supported; use MAC filtering instead"
        echo -e " 0 or Enter to Finish Adding"
        echo "-----------------------------------------------"
        read -p "Enter index or IP/Range > " num
        if [ -z "$num" -o "$num" = 0 ]; then
            i=
        elif [ -n "$(echo $num | grep -aE '^((25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\.){3}(25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)(/(3[0-2]|[12]?[0-9]))?$')" ]; then
            if [ -z "$(cat "$CRASHDIR"/configs/ip_filter | grep -E "$num")" ]; then
                echo $num | grep -oE '^((25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\.){3}(25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)(/(3[0-2]|[12]?[0-9]))?$' >>"$CRASHDIR"/configs/ip_filter
            else
                echo "-----------------------------------------------"
                echo -e "\033[31mAddress already added, do not duplicate!\033[0m"
            fi
            add_ip
        elif [ $num -le $(cat $dhcpdir 2>/dev/null | awk 'END{print NR}') ]; then
            ipadd=$(cat $dhcpdir | awk '{print $3}' | sed -n "$num"p)
            if [ -z "$(cat "$CRASHDIR"/configs/mac | grep -E "$ipadd")" ]; then
                echo $ipadd >>"$CRASHDIR"/configs/ip_filter
            else
                echo "-----------------------------------------------"
                echo -e "\033[31mAddress already added, do not duplicate!\033[0m"
            fi
            add_ip
        else
            echo "-----------------------------------------------"
            echo -e "\033[31mInvalid input, please retry!\033[0m"
            add_ip
        fi
    }
    del_all() {
        echo "-----------------------------------------------"
        if [ -z "$(cat "$CRASHDIR"/configs/mac "$CRASHDIR"/configs/ip_filter 2>/dev/null)" ]; then
            echo -e "\033[31mNo devices in the list to remove!\033[0m"
            sleep 1
        else
            echo -e "Select device to remove:\033[36m"
            echo -e "\033[33m      Device IP       Device MAC       Device Name\033[0m"
            i=1
            for dev in $(cat "$CRASHDIR"/configs/mac "$CRASHDIR"/configs/ip_filter 2>/dev/null); do
                get_devinfo
                echo -e " $i \033[32m$dev_ip \033[36m$dev_mac \033[32m$dev_name\033[0m"
                i=$((i + 1))
            done
            echo "-----------------------------------------------"
            echo -e "\033[0m 0 or Enter to Finish Deleting"
            read -p "Enter index of device to remove > " num
            mac_filter_rows=$(cat "$CRASHDIR"/configs/mac 2>/dev/null | wc -l)
            ip_filter_rows=$(cat "$CRASHDIR"/configs/ip_filter 2>/dev/null | wc -l)
            if [ -z "$num" ] || [ "$num" -le 0 ]; then
                n=
            elif [ $num -le $mac_filter_rows ]; then
                sed -i "${num}d" "$CRASHDIR"/configs/mac
                echo "-----------------------------------------------"
                echo -e "\033[32mDevice removed!\033[0m"
                del_all
            elif [ $num -le $((mac_filter_rows + ip_filter_rows)) ]; then
                num=$((num - mac_filter_rows))
                sed -i "${num}d" "$CRASHDIR"/configs/ip_filter
                echo "-----------------------------------------------"
                echo -e "\033[32mDevice removed!\033[0m"
                del_all
            else
                echo "-----------------------------------------------"
                echo -e "\033[31mInvalid input, please retry!\033[0m"
                del_all
            fi
        fi
    }
    echo "-----------------------------------------------"
    [ -z "$dhcpdir" ] && [ -f /var/lib/dhcp/dhcpd.leases ] && dhcpdir='/var/lib/dhcp/dhcpd.leases'
    [ -z "$dhcpdir" ] && [ -f /var/lib/dhcpd/dhcpd.leases ] && dhcpdir='/var/lib/dhcpd/dhcpd.leases'
    [ -z "$dhcpdir" ] && [ -f /tmp/dhcp.leases ] && dhcpdir='/tmp/dhcp.leases'
    [ -z "$dhcpdir" ] && [ -f /tmp/dnsmasq.leases ] && dhcpdir='/tmp/dnsmasq.leases'
    [ -z "$dhcpdir" ] && dhcpdir='/dev/null'
    [ -z "$macfilter_type" ] && macfilter_type='Blacklist'
    if [ "$macfilter_type" = "Blacklist" ]; then
        fw_filter_lan_over='Whitelist'
        fw_filter_lan_scrip='Not '
    else
        fw_filter_lan_over='Blacklist'
        fw_filter_lan_scrip=''
    fi
    ######
    echo -e "\033[30;47mAdd or Remove Devices Here\033[0m"
    echo -e "Current Filtering Mode: \033[33m$fw_filter_lan_type Mode\033[0m"
    echo -e "Only listed devices will \033[36m${fw_filter_lan_scrip}pass through\033[0m the kernel"
    if [ -n "$(cat "$CRASHDIR"/configs/mac)" ]; then
        echo "-----------------------------------------------"
        echo -e "Currently Filtered Devices:\033[36m"
        echo -e "\033[33m Device MAC/IP       Device Name\033[0m"
        for dev in $(cat "$CRASHDIR"/configs/mac 2>/dev/null); do
            get_devinfo
            echo -e "\033[36m$dev_mac \033[0m$dev_name"
        done
        for dev in $(cat "$CRASHDIR"/configs/ip_filter 2>/dev/null); do
            get_devinfo
            echo -e "\033[32m$dev_ip  \033[0m$dev_name"
        done
        echo "-----------------------------------------------"
    fi
    echo -e " 1 Switch to \033[33m$fw_filter_lan_over Mode\033[0m"
    echo -e " 2 \033[32mAdd Device (MAC Address)\033[0m"
    echo -e " 3 \033[32mAdd Device (IP/Network Range)\033[0m"
    echo -e " 4 \033[36mRemove Device\033[0m"
    echo -e " 9 \033[31mClear Entire List\033[0m"
    echo -e " 0 Return to Previous Menu"
    read -p "Enter corresponding number > " num
    case "$num" in
    0) ;;
    1)
        macfilter_type=$fw_filter_lan_over
        setconfig macfilter_type $macfilter_type
        echo "-----------------------------------------------"
        echo -e "\033[32mSwitched to $fw_filter_lan_type Mode!\033[0m"
        fw_filter_lan
	;;
    2)
        add_mac
        fw_filter_lan
	;;
    3)
        add_ip
        fw_filter_lan
	;;
    4)
        del_all
        fw_filter_lan
	;;
    9)
        : >"$CRASHDIR"/configs/mac
        : >"$CRASHDIR"/configs/ip_filter
        echo "-----------------------------------------------"
        echo -e "\033[31mDevice list cleared!\033[0m"
        fw_filter_lan
	;;
    *)
        errornum
	;;
    esac
}
