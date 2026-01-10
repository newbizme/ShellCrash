#!/bin/sh
# Copyright (C) Juewuy

[ -n "$__IS_MODULE_DNS_LOADED" ] && return
__IS_MODULE_DNS_LOADED=1

set_dns_mod() { # DNS Mode Settings
    [ -z "$hosts_opt" ] && hosts_opt=ON
    [ -z "$dns_protect" ] && dns_protect=ON
    [ -z "$ecs_subnet" ] && ecs_subnet=OFF
    echo "-----------------------------------------------"
    echo -e "Current DNS Running Mode: \033[47;30m $dns_mod \033[0m"
    echo -e "\033[33mService must be restarted manually after switching modes to take effect!\033[0m"
    echo "-----------------------------------------------"
    echo -e " 1 MIX Mode:    \033[32mCN domains real-ip, others fake-ip split\033[0m"
    echo -e " 2 Route Mode:  \033[32mCN domains real-ip, others dns2proxy split\033[0m"
    echo -e " 3 Redir Mode:  \033[33mInsecure, requires third-party DNS service\033[0m"
    echo "-----------------------------------------------"
    echo -e " 4 DNS Anti-Leak: \033[36m$dns_protect\033[0m  — Some websites may experience lag when enabled"
    echo -e " 5 Hosts Opt:     \033[36m$hosts_opt\033[0m    — Uses local hosts and hijacks NTP service"
    echo -e " 6 ECS Opt:       \033[36m$ecs_subnet\033[0m   — Resolves CDN download traffic waste issues"
    echo -e " 7 DNS Hijack Port:\033[36m$dns_redir_port\033[0m  — Used for third-party DNS compatibility"
    [ "$dns_mod" = "mix" ] &&
    echo -e " 8 Manage MIX Mode \033[33mFake-ip Filter List\033[0m"
    echo -e " 9 Modify \033[36mDNS Servers\033[0m"
    echo "-----------------------------------------------"
    echo " 0 Return to previous menu"
    read -p "Please enter the corresponding number > " num
    case "$num" in
    0) ;;
    1)
        if echo "$crashcore" | grep -q 'singbox' || [ "$crashcore" = meta ]; then
            dns_mod=mix
            setconfig dns_mod $dns_mod
            echo "-----------------------------------------------"
            echo -e "\033[36mSet to $dns_mod mode!!\033[0m"
        else
            echo -e "\033[31mFeature not supported by current kernel!!!\033[0m"
            sleep 1
        fi
        set_dns_mod
    ;;
    2)
        if echo "$crashcore" | grep -q 'singbox' || [ "$crashcore" = meta ]; then
            dns_mod=route
            setconfig dns_mod $dns_mod
            echo "-----------------------------------------------"
            echo -e "\033[36mSet to $dns_mod mode!!\033[0m"
        else
            echo -e "\033[31mFeature not supported by current kernel!!!\033[0m"
            sleep 1
        fi
        set_dns_mod
    ;;
    3)
        dns_mod=redir_host
        setconfig dns_mod $dns_mod
        echo "-----------------------------------------------"
        echo -e "\033[36mSet to $dns_mod mode!!\033[0m"
        set_dns_mod
    ;;
    4)
        [ "$dns_protect" = "ON" ] && dns_protect=OFF || dns_protect=ON
        setconfig dns_protect $dns_protect
        set_dns_mod
    ;;
    5)
        [ "$hosts_opt" = "ON" ] && hosts_opt=OFF || hosts_opt=ON
        setconfig hosts_opt $hosts_opt
        set_dns_mod
    ;;
    6)
        [ "$ecs_subnet" = "ON" ] && ecs_subnet=OFF || ecs_subnet=ON
        setconfig ecs_subnet "$ecs_subnet"
        set_dns_mod
    ;;
    7)
        echo "-----------------------------------------------"
        echo -e "\033[31mOnly for use with third-party DNS services (AdGuard, SmartDNS, etc.)!\033[0m"
        echo -e "\033[33mSet to the listening port of your third-party DNS service to modify firewall hijacking!\nRecommendation: Point upstream DNS in third-party service to [localhost:$dns_port]\033[0m"
        echo "-----------------------------------------------"
        read -p "Enter third-party DNS listening port (0 to reset) > " num
        if [ "$num" = 0 ];then
            dns_redir_port="$dns_port"
            setconfig dns_redir_port
        elif [ "$num" -lt 65535 -a "$num" -ge 1 ];then
            if ckcmd netstat;then
                port_test=$(netstat -ntul | grep -E ":$num[[:space:]]")
            else
                port_test=0
            fi
            if [ -n "$port_test" ];then
                dns_redir_port="$num"
                setconfig dns_redir_port "$dns_redir_port"
            else
                echo -e "\033[33mNo running DNS service detected on this port!\033[0m"
            fi
        else
            errornum
        fi
        sleep 1
        set_dns_mod
    ;;
    8)
        echo "-----------------------------------------------"
        fake_ip_filter
        set_dns_mod
    ;;
    9)
        set_dns_adv
        set_dns_mod
    ;;
    *)
        errornum
    ;;
    esac
}
fake_ip_filter() {
    echo -e "\033[32mUsed to fix connection issues for specific addresses/apps in Fake-ip mode\033[0m"
    echo -e "\033[31mMany addresses are built-in; only add addresses experiencing issues!\033[0m"
    echo -e "\033[36mExample: a.b.com"
    echo -e "Example: *.b.com"
    echo -e "Example: *.*.b.com\033[0m"
    echo "-----------------------------------------------"
    if [ -s ${CRASHDIR}/configs/fake_ip_filter ]; then
        echo -e "\033[33mAdded Fake-ip filter addresses:\033[0m"
        cat ${CRASHDIR}/configs/fake_ip_filter | awk '{print NR" "$1}'
    else
        echo -e "\033[33mNo Fake-ip filter addresses added yet\033[0m"
    fi
    echo "-----------------------------------------------"
    echo -e "\033[32mEnter a number to remove an address, or enter a new address to add it!\033[0m"
    read -p "Please enter a number or address > " input
    case "$input" in
    0) ;;
    '') ;;
    *)
        if [ $input -ge 1 ] 2>/dev/null; then
            sed -i "${input}d" ${CRASHDIR}/configs/fake_ip_filter 2>/dev/null
            echo -e "\033[32mRemoved successfully!\033[0m"
        else
            echo -e "Entered address: \033[32m$input\033[0m"
            read -p "Confirm add? (1/0) > " res
            [ "$res" = 1 ] && echo $input >>${CRASHDIR}/configs/fake_ip_filter
        fi
        sleep 1
        fake_ip_filter
    ;;
    esac
}
set_dns_adv() { # Advanced DNS Settings
    echo "-----------------------------------------------"
    echo -e "Current Basic DNS: \033[32m$dns_nameserver\033[0m"
    echo -e "PROXY-DNS:        \033[36m$dns_fallback\033[0m"
    echo -e "Resolver DNS:     \033[33m$dns_resolver\033[0m"
    echo -e "Separate multiple addresses with \033[30;47m“|”\033[0m or \033[30;47m“, ”\033[0m"
    echo -e "\033[33mLocal root certificate file is required for DOT/DOH encrypted DNS\033[0m"
    echo -e "\033[31mNote: Singbox kernel only loads the first DNS entry!\033[0m"
    echo "-----------------------------------------------"
    echo -e " 1 Modify \033[32mBasic DNS\033[0m"
    echo -e " 2 Modify \033[36mPROXY-DNS\033[0m (Traffic goes through proxy nodes)"
    echo -e " 3 Modify \033[33mResolver DNS\033[0m (Must be IP, used to resolve other DNS)"
    echo -e " 4 One-click \033[32mEncrypted DNS\033[0m config"
    echo -e " 9 \033[33mReset\033[0m to default DNS config"
    echo -e " 0 Return to previous menu"
    echo "-----------------------------------------------"
    read -p "Please enter the corresponding number > " num
    case "$num" in
    0) ;;
    1)
        read -p "Enter new DNS > " dns_nameserver
        dns_nameserver=$(echo $dns_nameserver | sed 's#|#\,\ #g')
        if [ -n "$dns_nameserver" ]; then
            setconfig dns_nameserver "'$dns_nameserver'"
            echo -e "\033[32mSet successfully!!!\033[0m"
        fi
        sleep 1
        set_dns_adv
    ;;
    2)
        read -p "Enter new DNS > " dns_fallback
        dns_fallback=$(echo $dns_fallback | sed 's/|/\,\ /g')
        if [ -n "$dns_fallback" ]; then
            setconfig dns_fallback "'$dns_fallback'"
            echo -e "\033[32mSet successfully!!!\033[0m"
        fi
        sleep 1
        set_dns_adv
    ;;
    3)
        read -p "Enter new DNS > " text
        if echo "$text" | grep -qE '://.*::'; then
            echo -e "\033[31mIPv6 Encrypted DNS is not yet supported for this option!!!\033[0m"
        elif [ -n "$text" ]; then
            dns_resolver=$(echo $text | sed 's/|/\,\ /g')
            setconfig dns_resolver "'$dns_resolver'"
            echo -e "\033[32mSet successfully!!!\033[0m"
        fi
        sleep 1
        set_dns_adv
    ;;
    4)
        echo "-----------------------------------------------"
        openssldir="$(openssl version -d 2>&1 | awk -F '"' '{print $2}')"
        if [ -s "$openssldir/certs/ca-certificates.crt" ] || [ -s "/etc/ssl/certs/ca-certificates.crt" ] ||
            echo "$crashcore" | grep -qE 'meta|singbox'; then
            dns_nameserver='https://dns.alidns.com/dns-query, https://doh.pub/dns-query'
            dns_fallback='https://cloudflare-dns.com/dns-query, https://dns.google/dns-query, https://doh.opendns.com/dns-query'
            dns_resolver='https://223.5.5.5/dns-query, 2400:3200::1'
            setconfig dns_nameserver "'$dns_nameserver'"
            setconfig dns_fallback "'$dns_fallback'"
            setconfig dns_resolver "'$dns_resolver'"
            echo -e "\033[32mEncrypted DNS set. If resolution issues occur, try resetting DNS config!\033[0m"
        else
            echo -e "\033[31mRoot certificate file not found. Encrypted DNS disabled. Please install OpenSSL for your Linux system!\033[0m"
        fi
        sleep 1
        set_dns_adv
    ;;
    9)
        setconfig dns_nameserver
        setconfig dns_fallback
        setconfig dns_resolver
        . "$CRASHDIR"/libs/get_config.sh
        echo -e "\033[33mDNS configuration reset!!!\033[0m"
        sleep 1
        set_dns_adv
    ;;
    *)
        errornum
        sleep 1
    ;;
    esac
}
