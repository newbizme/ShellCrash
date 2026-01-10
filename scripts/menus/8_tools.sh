#!/bin/sh
# Copyright (C) Juewuy

[ -n "$__IS_MODULE_8_TOOLS_LOADED" ] && return
__IS_MODULE_8_TOOLS_LOADED=1

. "$CRASHDIR"/libs/logger.sh
. "$CRASHDIR"/libs/web_get_bin.sh

stop_iptables() {
        iptables -w -t nat -D PREROUTING -p tcp -m multiport --dports $ssh_port -j REDIRECT --to-ports 22 >/dev/null 2>&1
        ip6tables -w -t nat -A PREROUTING -p tcp -m multiport --dports $ssh_port -j REDIRECT --to-ports 22 >/dev/null 2>&1
}

ssh_tools() {
        while true; do
                [ -n "$(cat /etc/firewall.user 2>&1 | grep 'Enable WAN SSH access')" ] && ssh_ol=Disable || ssh_ol=Enable
                [ -z "$ssh_port" ] && ssh_port=10022
                echo "-----------------------------------------------"
                echo -e "\033[33mThis function only works for Openwrt devices and does not depend on the service\033[0m"
                echo -e "\033[31mThis function does not support mirrored systems like Redmi AX6S, do not try!\033[0m"
                echo "-----------------------------------------------"
                echo -e " 1 \033[32mModify\033[0m WAN access port: \033[36m$ssh_port\033[0m"
                echo -e " 2 \033[32mModify\033[0m SSH access password (Enter twice and press Enter)"
                echo -e " 3 \033[33m$ssh_ol\033[0m WAN SSH access"
                echo "-----------------------------------------------"
                echo -e " 0 Return to previous menu \033[0m"
                echo "-----------------------------------------------"
                read -p "Please enter the number > " num
                case "$num" in
                ""|0)
                        break
                        ;;
                1)
                        read -p "Please enter the port number (1000-65535) > " num
                        if [ -z "$num" ]; then
                                errornum
                        elif [ $num -gt 65535 -o $num -le 999 ]; then
                                echo -e "\033[31mInput error! Please enter a correct value (1000-65535)!\033[0m"
                        elif [ -n "$(netstat -ntul | grep :$num)" ]; then
                                echo -e "\033[31mThe current port is already occupied by another process, please try again!\033[0m"
                        else
                                ssh_port=$num
                                setconfig ssh_port $ssh_port
                                sed -i "/Enable WAN SSH access/d" /etc/firewall.user
                                stop_iptables
                                echo -e "\033[32mSetup successful, please re-enable the WAN SSH access function!!!\033[0m"
                        fi
                        sleep 1
                        ;;
                2)
                        passwd
                        sleep 1
                        ;;
                3)
                        if [ "$ssh_ol" = "Enable" ]; then
                                iptables -w -t nat -A PREROUTING -p tcp -m multiport --dports $ssh_port -j REDIRECT --to-ports 22
                                [ -n "$(ckcmd ip6tables)" ] && ip6tables -w -t nat -A PREROUTING -p tcp -m multiport --dports $ssh_port -j REDIRECT --to-ports 22
                                echo "iptables -w -t nat -A PREROUTING -p tcp -m multiport --dports $ssh_port -j REDIRECT --to-ports 22 #Enable WAN SSH access" >>/etc/firewall.user
                                [ -n "$(ckcmd ip6tables)" ] && echo "ip6tables -w -t nat -A PREROUTING -p tcp -m multiport --dports $ssh_port -j REDIRECT --to-ports 22 #Enable WAN SSH access" >>/etc/firewall.user
                                echo "-----------------------------------------------"
                                echo -e "WAN SSH access enabled!"
                        else
                                sed -i "/Enable WAN SSH access/d" /etc/firewall.user
                                stop_iptables
                                echo "-----------------------------------------------"
                                echo -e "WAN SSH access disabled!"
                        fi
                        break
                        ;;
                *)
                        errornum
                        sleep 1
                        break
                        ;;
                esac
        done
}

# Tools and Optimization
tools() {
        while true; do
            # Get default display settings
            grep -qE "^\s*[^#].*otapredownload" /etc/crontabs/root >/dev/null 2>&1 && mi_update=Disable || mi_update=Enable
            [ "$mi_mi_autoSSH" = "Configured" ] && mi_mi_autoSSH_type=32mConfigured || mi_mi_autoSSH_type=31mNot_Configured
            [ -f "$CRASHDIR"/tools/tun.ko ] && mi_tunfix=32mON || mi_tunfix=31mOFF

            echo "-----------------------------------------------"
            echo -e "\033[30;47mWelcome to the Other Tools menu:\033[0m"
            echo -e "\033[33mTools on this page may not be compatible with all Linux devices, use with caution!\033[0m"
            echo -e "Disk usage / Current directory:"
            du -sh "$CRASHDIR"
            echo "-----------------------------------------------"
            echo -e " 1 ShellCrash \033[33mTest Menu\033[0m"
            echo -e " 2 ShellCrash \033[32mBeginner Guide\033[0m"
            echo -e " 3 \033[36mLogs and Push Tools\033[0m"
            [ -f /etc/firewall.user ] && echo -e " 4 \033[32mConfigure\033[0m WAN SSH Access"
            [ -x /usr/sbin/otapredownload ] && echo -e " 5 \033[33m$mi_update\033[0m Xiaomi System Auto-Update"
            [ "$systype" = "mi_snapshot" ] && echo -e " 6 Xiaomi Device Soft-Hardening SSH ———— \033[$mi_mi_autoSSH_type \033[0m"
            [ "$systype" = "mi_snapshot" ] && echo -e " 8 Xiaomi Device Tun Module Fix ———— \033[$mi_tunfix \033[0m"
            echo "-----------------------------------------------"
            echo -e " 0 Return to previous menu"
            echo "-----------------------------------------------"
            read -p "Please enter the number > " num
                case "$num" in
            ""|0)
                        break
                ;;
            1)
                testcommand
                        break
                ;;
            2)
                userguide
                        break
                ;;
            3)
                log_pusher
                ;;
            4)
                        ssh_tools
                        sleep 1
                ;;
            5)
                if [ -x /usr/sbin/otapredownload ]; then
                    if [ "$mi_update" = "Disable" ]; then
                        grep -q "otapredownload" /etc/crontabs/root &&
                            sed -i "/^[^\#]*otapredownload/ s/^/#/" /etc/crontabs/root ||
                            echo "#15 3,4,5 * * * /usr/sbin/otapredownload >/dev/null 2>&1" >>/etc/crontabs/root
                    else
                        grep -q "otapredownload" /etc/crontabs/root &&
                            sed -i "/^\s*#.*otapredownload/ s/^\s*#//" /etc/crontabs/root ||
                            echo "15 3,4,5 * * * /usr/sbin/otapredownload >/dev/null 2>&1" >>/etc/crontabs/root
                    fi
                    echo "-----------------------------------------------"
                    echo -e "Xiaomi router auto-update has been \033[33m$mi_update\033[0m. If it doesn't take effect, sync settings in the official APP!"
                    sleep 1
                fi
                ;;
            6)
                if [ "$systype" = "mi_snapshot" ]; then
                    mi_autoSSH
                else
                    echo "Unsupported device!"
                fi
                ;;
            7)
                echo "-----------------------------------------------"
                if [ ! -f "$CRASHDIR"/tools/ShellDDNS.sh ]; then
                    echo -e "Getting online script..."
                    get_bin "$TMPDIR"/ShellDDNS.sh tools/ShellDDNS.sh
                    if [ "$?" = "0" ]; then
                        mv -f "$TMPDIR"/ShellDDNS.sh "$CRASHDIR"/tools/ShellDDNS.sh
                        . "$CRASHDIR"/tools/ShellDDNS.sh
                    else
                        echo -e "\033[31mFile download failed!\033[0m"
                    fi
                else
                    . "$CRASHDIR"/tools/ShellDDNS.sh
                fi
                sleep 1
                ;;
            8)
                if [ -f "$CRASHDIR"/tools/tun.ko ]; then
                    read -p "Disable this feature and remove related patches? (1/0) > " res
                    [ "$res" = 1 ] && {
                        rm -rf "$CRASHDIR"/tools/tun.ko
                        echo -e "\033[33mPatch file removed, please restart the device immediately to avoid errors!\033[0m"
                    }
                elif ckcmd modinfo && [ -z "$(modinfo tun)" ]; then
                    echo -e "\033[33mThis feature requires modifying system files; no risk-free guarantee is provided!\033[0m"
                    echo -e "\033[33mThe collected Tun module might not be compatible with your device!\033[0m"
                    sleep 1
                    read -p "I understand and will bear the responsibility for any issues! (1/0) > " res
                    if [ "$res" = 1 ]; then
                        echo "-----------------------------------------------"
                        echo "Connecting to server to get Tun module patch file..."
                        get_bin "$TMPDIR"/tun.ko bin/fix/tun.ko
                        if [ "$?" = "0" ]; then
                            mv -f "$TMPDIR"/tun.ko "$CRASHDIR"/tools/tun.ko &&
                                /data/shellcrash_init.sh tunfix &&
                                echo -e "\033[32mSetup successful! Please restart the service!\033[0m"
                        else
                            echo -e "\033[31mFile download failed, please try again!\033[0m"
                        fi
                    fi
                else
                    echo -e "\033[31mCurrent device does not need this setup, do not try!\033[0m"
                    sleep 1
                fi
                ;;
            *)
                errornum
                        sleep 1
                        break
                ;;
            esac
        done
}

mi_autoSSH() {
    echo "-----------------------------------------------"
    echo -e "\033[33mThis feature uses software commands for hardening; 100% success is not guaranteed!\033[0m"
    echo -e "\033[33mIf you have issues, please join the group for feedback: \033[36;4mhttps://t.me/ShellClash\033[0m"
    read -p "Enter the SSH password to restore (doesn't affect current password, press Enter to skip) > " mi_mi_autoSSH_pwd
    mi_mi_autoSSH=Configured
    cp -f /etc/dropbear/dropbear_rsa_host_key "$CRASHDIR"/configs/dropbear_rsa_host_key 2>/dev/null
    cp -f /etc/dropbear/authorized_keys "$CRASHDIR"/configs/authorized_keys 2>/dev/null
    ckcmd nvram && {
        nvram set ssh_en=1
        nvram set telnet_en=1
        nvram set uart_en=1
        nvram set boot_wait=on
        nvram commit
    }
    echo -e "\033[32mSetup successful!\033[0m"
    setconfig mi_mi_autoSSH $mi_mi_autoSSH
    setconfig mi_mi_autoSSH_pwd $mi_mi_autoSSH_pwd
    sleep 1
}

# Log Menu
log_pusher() {
        while true; do
            [ -n "$push_TG" ] && stat_TG=32mON || stat_TG=33mOFF
            [ -n "$push_Deer" ] && stat_Deer=32mON || stat_Deer=33mOFF
            [ -n "$push_bark" ] && stat_bark=32mON || stat_bark=33mOFF
            [ -n "$push_Po" ] && stat_Po=32mON || stat_Po=33mOFF
            [ -n "$push_PP" ] && stat_PP=32mON || stat_PP=33mOFF
            [ -n "$push_SynoChat" ] && stat_SynoChat=32mON || stat_SynoChat=33mOFF
            [ -n "$push_Gotify" ] && stat_Gotify=32mON || stat_Gotify=33mOFF
            [ "$task_push" = 1 ] && stat_task=32mON || stat_task=33mOFF
            [ -n "$device_name" ] && device_s=32m$device_name || device_s=33mNotSet
            echo "-----------------------------------------------"
            echo -e " 1 Telegram Push    ——\033[$stat_TG\033[0m"
            echo -e " 2 PushDeer Push    ——\033[$stat_Deer\033[0m"
            echo -e " 3 Bark Push-IOS    ——\033[$stat_bark\033[0m"
            echo -e " 4 Passover Push    ——\033[$stat_Po\033[0m"
            echo -e " 5 PushPlus Push    ——\033[$stat_PP\033[0m"
            echo -e " 6 SynoChat Push    ——\033[$stat_SynoChat\033[0m"
            echo -e " 7 Gotify Push      ——\033[$stat_Gotify\033[0m"
            echo "-----------------------------------------------"
            echo -e " a View \033[36mRunning Logs\033[0m"
            echo -e " b Push Task Logs    ——\033[$stat_task\033[0m"
            echo -e " c Set Device Name   ——\033[$device_s\033[0m"
            echo -e " d Clear Log Files"
            echo "-----------------------------------------------"
                echo -e " 0 Return to previous menu"
                echo "-----------------------------------------------"
            read -p "Please enter the number > " num
            case "$num" in
                ""|0)
                        break
                        ;;
            1)
                echo "-----------------------------------------------"
                if [ -n "$push_TG" ]; then
                    read -p "Confirm to disable TG log push? (1/0) > " res
                    [ "$res" = 1 ] && {
                        push_TG=
                        chat_ID=
                        setconfig push_TG
                        setconfig chat_ID
                    }
                else
                    #echo -e "\033[33mFor detailed setup guide, please refer to https://juewuy.github.io/ \033[0m"
                    . "$CRASHDIR"/menus/bot_tg_bind.sh
                    chose_bot() {
                        echo "-----------------------------------------------"
                        echo -e " 1 Use Public Bot      ——Doesn't depend on core service"
                        echo -e " 2 Use Private Bot     ——Requires additional application"
                        echo "-----------------------------------------------"
                        read -p "Please enter the number > " num
                        case $num in
                        1)
                            public_bot
                            set_bot && tg_push_token || chose_bot
                        ;;
                        2)
                            private_bot
                            set_bot && tg_push_token || chose_bot
                        ;;
                        *)
                            errornum
                        ;;
                        esac
                    }
                    chose_bot
                fi
                sleep 1
                        ;;
            2)
                echo "-----------------------------------------------"
                if [ -n "$push_Deer" ]; then
                    read -p "Confirm to disable PushDeer log push? (1/0) > " res
                    [ "$res" = 1 ] && {
                        push_Deer=
                        setconfig push_Deer
                    }
                else
                    #echo -e "\033[33mFor detailed setup guide, please refer to https://juewuy.github.io/ \033[0m"
                    echo -e "Please go to \033[32;4mhttp://www.pushdeer.com/official.html\033[0m to scan code for Quick App or download APP"
                    echo -e "Open Quick App/APP and complete login"
                    echo -e "\033[33mSwitch to the 'Device' tab, click the plus sign in the upper right, and register the current device\033[0m"
                    echo -e "\033[36mSwitch to the 'Key' tab, click the plus sign in the upper right, create a key, and copy it\033[0m"
                    echo "-----------------------------------------------"
                    read -p "Please enter your copied key > " url
                    if [ -n "$url" ]; then
                        push_Deer=$url
                        setconfig push_Deer $url
                        logger "PushDeer log push setup complete!" 32
                    else
                        echo -e "\033[31mInput error, please try again!\033[0m"
                    fi
                    sleep 1
                fi
                        ;;
            3)
                echo "-----------------------------------------------"
                if [ -n "$push_bark" ]; then
                    read -p "Confirm to disable Bark log push? (1/0) > " res
                    [ "$res" = 1 ] && {
                        push_bark=
                        bark_param=
                        setconfig push_bark
                        setconfig bark_param
                    }
                else
                    #echo -e "\033[33mFor detailed setup guide, please refer to https://juewuy.github.io/ \033[0m"
                    echo -e "\033[33mBark push only supports iOS; please use other methods for other platforms!\033[0m"
                    echo -e "\033[32mPlease install Bark-iOS client and find your exclusive push link in the client\033[0m"
                    echo "-----------------------------------------------"
                    read -p "Please enter your Bark push link > " url
                    if [ -n "$url" ]; then
                        push_bark=$url
                        setconfig push_bark $url
                        logger "Bark log push setup complete!" 32
                    else
                        echo -e "\033[31mInput error, please try again!\033[0m"
                    fi
                    sleep 1
                fi
                        ;;
            4)
                echo "-----------------------------------------------"
                if [ -n "$push_Po" ]; then
                    read -p "Confirm to disable Pushover log push? (1/0) > " res
                    [ "$res" = 1 ] && {
                        push_Po=
                        push_Po_key=
                        setconfig push_Po
                        setconfig push_Po_key
                    }
                else
                    #echo -e "\033[33mFor detailed setup guide, please refer to https://juewuy.github.io/ \033[0m"
                    echo -e "Please register an account via \033[32;4mhttps://pushover.net/\033[0m and get your \033[36mUser Key\033[0m"
                    echo "-----------------------------------------------"
                    read -p "Please enter your User Key > " key
                    if [ -n "$key" ]; then
                        echo "-----------------------------------------------"
                        echo -e "\033[33mPlease check your registration email to complete account verification\033[0m"
                        read -p "I have completed verification (1/0) > "
                        echo "-----------------------------------------------"
                        echo -e "Please generate an \033[36mAPI Token\033[0m via \033[32;4mhttps://pushover.net/apps/build\033[0m"
                        echo "-----------------------------------------------"
                        read -p "Please enter your API Token > " Token
                        if [ -n "$Token" ]; then
                            push_Po=$Token
                            push_Po_key=$key
                            setconfig push_Po $Token
                            setconfig push_Po_key $key
                            logger "Passover log push setup complete!" 32
                        else
                            echo -e "\033[31mInput error, please try again!\033[0m"
                        fi
                    else
                        echo -e "\033[31mInput error, please try again!\033[0m"
                    fi
                fi
                sleep 1
                        ;;
            5)
                echo "-----------------------------------------------"
                if [ -n "$push_PP" ]; then
                    read -p "Confirm to disable PushPlus log push? (1/0) > " res
                    [ "$res" = 1 ] && {
                        push_PP=
                        setconfig push_PP
                    }
                else
                    #echo -e "\033[33mFor detailed setup guide, please refer to https://juewuy.github.io/ \033[0m"
                    echo -e "Please register an account via \033[32;4mhttps://www.pushplus.plus/push1.html\033[0m and get your \033[36mtoken\033[0m"
                    echo "-----------------------------------------------"
                    read -p "Please enter your token > " Token
                    if [ -n "$Token" ]; then
                        push_PP=$Token
                        setconfig push_PP $Token
                        logger "PushPlus log push setup complete!" 32
                    else
                        echo -e "\033[31mInput error, please try again!\033[0m"
                    fi
                fi
                sleep 1
                        ;;
            6)
                echo "-----------------------------------------------"
                if [ -n "$push_SynoChat" ]; then
                    read -p "Confirm to disable SynoChat log push? (1/0) > " res
                    [ "$res" = 1 ] && {
                        push_SynoChat=
                        setconfig push_SynoChat
                    }
                else
                    echo "-----------------------------------------------"
                    read -p "Please enter your Synology DSM home address > " URL
                    echo "-----------------------------------------------"
                    read -p "Please enter your Synology Chat Token > " TOKEN
                    echo "-----------------------------------------------"
                    echo -e 'Please get user_id via "Your_Synology_Address/webapi/entry.cgi?api=SYNO.Chat.External&method=user_list&version=2&token=Your_TOKEN"'
                    echo "-----------------------------------------------"
                    read -p "Please enter your user_id > " USERID
                    if [ -n "$URL" ]; then
                        push_SynoChat=$USERID
                        setconfig push_SynoChat $USERID
                        setconfig push_ChatURL $URL
                        setconfig push_ChatTOKEN $TOKEN
                        setconfig push_ChatUSERID $USERID
                        logger "SynoChat log push setup complete!" 32
                    else
                        echo -e "\033[31mInput error, please try again!\033[0m"
                        setconfig push_ChatURL
                        setconfig push_ChatTOKEN
                        setconfig push_ChatUSERID
                        push_SynoChat=
                        setconfig push_SynoChat
                    fi
                fi
                sleep 1
                        ;;
            7)
                echo "-----------------------------------------------"
                if [ -n "$push_Gotify" ]; then
                    read -p "Confirm to disable Gotify log push? (1/0) > " res
                    [ "$res" = 1 ] && {
                        push_Gotify=
                        setconfig push_Gotify
                    }
                else
                    echo -e "Please obtain the push URL from your Gotify server first"
                    echo -e "Format example: https://gotify.example.com/message?token=your_app_token"
                    echo "-----------------------------------------------"
                    read -p "Please enter your Gotify push URL > " url
                    if [ -n "$url" ]; then
                        push_Gotify=$url
                        setconfig push_Gotify "$url"
                        logger "Gotify log push setup complete!" 32
                    else
                        echo -e "\033[31mInput error, please try again!\033[0m"
                    fi
                fi
                sleep 1
                        ;;
                a)
                        if [ -s "$TMPDIR"/ShellCrash.log ]; then
                                echo "-----------------------------------------------"
                                cat "$TMPDIR"/ShellCrash.log
                                exit 0
                        else
                                echo -e "\033[31mNo relevant logs found!\033[0m"
                        fi
                        sleep 1
                        break
                        ;;
            b)
                [ "$task_push" = 1 ] && task_push='' || task_push=1
                setconfig task_push $task_push
                sleep 1
                        ;;
            c)
                read -p "Please enter a custom push name for this device > " device_name
                setconfig device_name $device_name
                sleep 1
                        ;;
            d)
                echo -e "\033[33mRunning logs and task logs have been cleared!\033[0m"
                rm -rf "$TMPDIR"/ShellCrash.log
                sleep 1
                        ;;
            *)
                        errornum
                        sleep 1
                        break
                        ;;
            esac
        done
}

# Test Menu
testcommand(){
        echo "$crashcore" | grep -q 'singbox' && config_path=${JSONSDIR}/config.json || config_path=${YAMLSDIR}/config.yaml
        echo "-----------------------------------------------"
        echo -e "\033[30;47mThis is the Test Command Menu\033[0m"
        echo -e "\033[33mIf issues occur, run the command and provide a screenshot for issue submission or TG group discussion\033[0m"
        echo "-----------------------------------------------"
        echo " 1 Run core in Debug mode"
        echo " 2 Check system DNS port (:53) occupancy"
        echo " 3 Test SSL encryption (aes-128-gcm) benchmark"
        echo " 4 View ShellCrash related routing rules"
        echo " 5 View first 40 lines of core configuration file"
        echo " 6 Test proxy server connectivity (google.tw)"
        echo "-----------------------------------------------"
        echo " 0 Return to previous menu!"
        read -p "Please enter the number > " num
        case "$num" in
        0)
                main_menu
                ;;
        1)
                debug
                testcommand
            ;;
        2)
                echo "-----------------------------------------------"
                netstat -ntulp |grep 53
                echo "-----------------------------------------------"
                echo -e "You can use \033[44m netstat -ntulp |grep xxx \033[0m to query any (xxx) port"
                exit;
            ;;
        3)
                echo "-----------------------------------------------"
                openssl speed -multi 4 -evp aes-128-gcm
                echo "-----------------------------------------------"
                exit;
            ;;
        4)
                if [ "$firewall_mod" = "nftables" ];then
                        nft list table inet shellcrash | sed '/set cn_ip {/,/}/d;/set cn_ip6 {/,/}/d;/^[[:space:]]*}/d'
                else
                        [ "$firewall_area" = 1 -o "$firewall_area" = 3 -o "$firewall_area" = 5 -o "$vm_redir" = "ON" ] && {
                                echo "----------------Redir+DNS---------------------"
                                iptables -t nat -L PREROUTING --line-numbers
                                iptables -t nat -L shellcrash_dns --line-numbers
                                [ -n "$(echo $redir_mod | grep -E 'Redir_Mode|Mixed_Mode')" ] && iptables -t nat -L shellcrash --line-numbers
                                [ -n "$(echo $redir_mod | grep -E 'Tproxy_Mode|Mixed_Mode|Tun_Mode')" ] && {
                                        echo "----------------Tun/Tproxy-------------------"
                                        iptables -t mangle -L PREROUTING --line-numbers
                                        iptables -t mangle -L shellcrash_mark --line-numbers
                                }
                        }
                        [ "$firewall_area" = 2 -o "$firewall_area" = 3 ] && {
                                echo "-------------OUTPUT-Redir+DNS----------------"
                                iptables -t nat -L OUTPUT --line-numbers
                                iptables -t nat -L shellcrash_dns_out --line-numbers
                                [ -n "$(echo $redir_mod | grep -E 'Redir_Mode|Mixed_Mode')" ] && iptables -t nat -L shellcrash_out --line-numbers
                                [ -n "$(echo $redir_mod | grep -E 'Tproxy_Mode|Mixed_Mode|Tun_Mode')" ] && {
                                        echo "------------OUTPUT-Tun/Tproxy---------------"
                                        iptables -t mangle -L OUTPUT --line-numbers
                                        iptables -t mangle -L shellcrash_mark_out --line-numbers
                                }
                        }
                        [ "$ipv6_redir" = "ON" ] && {
                                [ "$firewall_area" = 1 -o "$firewall_area" = 3 ] && {
                                        ip6tables -t nat -L >/dev/null 2>&1 && {
                                                echo "-------------IPV6-Redir+DNS-------------------"
                                                ip6tables -t nat -L PREROUTING --line-numbers
                                                ip6tables -t nat -L shellcrashv6_dns --line-numbers
                                                [ -n "$(echo $redir_mod | grep -E 'Redir_Mode|Mixed_Mode')" ] && ip6tables -t nat -L shellcrashv6 --line-numbers
                                        }
                                        [ -n "$(echo $redir_mod | grep -E 'Tproxy_Mode|Mixed_Mode|Tun_Mode')" ] && {
                                                echo "-------------IPV6-Tun/Tproxy------------------"
                                                ip6tables -t mangle -L PREROUTING --line-numbers
                                                ip6tables -t mangle -L shellcrashv6_mark --line-numbers
                                        }
                                }
                        }
                        [ "$vm_redir" = "ON" ] && {
                                                echo "-------------vm-Redir-------------------"
                                                iptables -t nat -L shellcrash_vm --line-numbers
                                                iptables -t nat -L shellcrash_vm_dns --line-numbers
                        }
                        echo "----------------Local Firewall---------------------"
                        iptables -L INPUT --line-numbers
                fi
                exit;
            ;;
        5)
                echo "-----------------------------------------------"
                sed -n '1,40p' ${config_path}
                echo "-----------------------------------------------"
                exit;
                ;;
        6)
                echo "Note: Depends on curl (wget not supported), and results are not guaranteed to be 100% accurate!"
                delay=`curl -kx ${authentication}@127.0.0.1:$mix_port -o /dev/null -s -w '%{time_starttransfer}' 'https://google.tw' & { sleep 3 ; kill $! >/dev/null 2>&1 & }` > /dev/null 2>&1
                delay=`echo |awk "{print $delay*1000}"` > /dev/null 2>&1
                echo "-----------------------------------------------"
                if [ `echo ${#delay}` -gt 1 ];then
                        echo -e "\033[32mConnection successful! Response time: "$delay" ms\033[0m"
                else
                        echo -e "\033[31mConnection timed out! Please retry or check node configuration!\033[0m"
                fi
                main_menu
                ;;
        *)
                errornum
                main_menu
            ;;
        esac
}
debug(){
        echo "$crashcore" | grep -q 'singbox' && config_tmp="$TMPDIR"/jsons || config_tmp="$TMPDIR"/config.yaml
        echo "-----------------------------------------------"
        echo -e "\033[36mNote: Debug runs will stop the original core service\033[0m"
        echo -e "Background log path: \033[32m$TMPDIR/debug.log\033[0m"
        echo -e "If running background monitoring for a long time, 'error' log level is recommended to prevent large files!"
        echo -e "You can also use: \033[33mcrash -s debug 'warning'\033[0m command for other log levels"
        echo "-----------------------------------------------"
        echo -e " 1 Test \033[32m$config_tmp\033[0m configuration file validity only"
        echo -e " 2 Run \033[32m$config_tmp\033[0m in foreground, no firewall hijacking (\033[33mUse Ctrl+C to stop manually\033[0m)"
        echo -e " 3 Run full startup process in background with firewall hijacking, log level: \033[31merror\033[0m"
        echo -e " 4 Run full startup process in background with firewall hijacking, log level: \033[32minfo\033[0m"
        echo -e " 5 Run full startup process in background with firewall hijacking, log level: \033[33mdebug\033[0m"
        echo -e " 6 Run full startup process in background with firewall hijacking, and print error logs to flash: \033[32m$CRASHDIR/debug.log\033[0m"
        echo "-----------------------------------------------"
        echo -e " 8 Run full startup in background, output execution error and find context, then close process"
        [ -s "$TMPDIR"/jsons/inbounds.json ] && echo -e " 9 Merge json files under \033[32m$config_tmp\033[0m to $TMPDIR/debug.json"
        echo "-----------------------------------------------"
        echo " 0 Return to previous menu!"
        read -p "Please enter the number > " num
        case "$num" in
        0) ;;
        1)
                "$CRASHDIR"/start.sh stop
                "$CRASHDIR"/start.sh bfstart
                if echo "$crashcore" | grep -q 'singbox' ;then
                        "$TMPDIR"/CrashCore run -D "$BINDIR" -C "$TMPDIR"/jsons &
                        { sleep 4 ; kill $! >/dev/null 2>&1 & }
                        wait
                else
                        "$TMPDIR"/CrashCore -t -d "$BINDIR" -f "$TMPDIR"/config.yaml
                fi
                rm -rf "$TMPDIR"/CrashCore
                echo "-----------------------------------------------"
                exit
        ;;
        2)
                "$CRASHDIR"/start.sh stop
                "$CRASHDIR"/start.sh bfstart
                $COMMAND
                rm -rf "$TMPDIR"/CrashCore
                echo "-----------------------------------------------"
                exit
        ;;
        3)
                "$CRASHDIR"/start.sh debug error
                main_menu
        ;;
        4)
                "$CRASHDIR"/start.sh debug info
                main_menu
        ;;
        5)
                "$CRASHDIR"/start.sh debug debug
                main_menu
        ;;
        6)
                echo -e "Frequent writes to flash will reduce flash lifespan. Do not use this unless troubleshooting bugs causing crashes or reboots!"
                read -p "Continue? (1/0) > " res
                [ "$res" = 1 ] && "$CRASHDIR"/start.sh debug debug flash
                main_menu
        ;;
        8)
                $0 -d
                main_menu
        ;;
        9)
                . "$CRASHDIR"/libs/core_webget.sh && core_find && "$TMPDIR"/CrashCore merge "$TMPDIR"/debug.json -C "$TMPDIR"/jsons && echo -e "\033[32mMerge successful!\033[0m"
                [ "$TMPDIR" = "$BINDIR" ] && rm -rf "$TMPDIR"/CrashCore
                main_menu
        ;;
        *)
                errornum
        ;;
        esac
}

# Beginner Guide
userguide(){
        . "$CRASHDIR"/libs/check_dir_avail.sh
        forwhat(){
                echo "-----------------------------------------------"
                echo -e "\033[30;46m Welcome to the ShellCrash Beginner Guide! \033[0m"
                echo "-----------------------------------------------"
                echo -e "\033[33mPlease select your usage environment: \033[0m"
                echo -e "\033[0m(You can still change these configurations later in settings)\033[0m"
                echo "-----------------------------------------------"
                echo -e " 1 \033[32mRouter: Configure LAN Transparent Proxy\033[0m"
                echo -e " 2 \033[36mLinux Device: Configure Local Proxy Only\033[0m"
                [ -f "$CFG_PATH.bak" ] && echo -e " 3 \033[33mRestore previously backed up settings\033[0m"
                echo "-----------------------------------------------"
                read -p "Please enter the number > " num
                case "$num" in
                1)
                        # Set running mode
                        redir_mod="Mixed_Mode"
                        [ -n "$(echo $cputype | grep -E "linux.*mips.*")" ] && {
                                if grep -qE '^TPROXY$' /proc/net/ip_tables_targets || modprobe xt_TPROXY >/dev/null 2>&1; then
                                        redir_mod="Tproxy_Mode"
                                else
                                        redir_mod="Redir_Mode"
                                fi
                        }
                        [ -z "$crashcore" ] && crashcore=meta
                        setconfig crashcore "$crashcore"
                        setconfig redir_mod "$redir_mod"
                        setconfig dns_mod mix
                        setconfig firewall_area '1'
                        # Default bypass CN-IP
                        setconfig cn_ip_route ON
                        # Auto identify IPv6
                        [ -n "$(ip a 2>&1 | grep -w 'inet6' | grep -E 'global' | sed 's/.*inet6.//g' | sed 's/scope.*$//g')" ] && {
                                setconfig ipv6_redir ON
                                setconfig ipv6_support ON
                                setconfig ipv6_dns ON
                                setconfig cn_ipv6_route ON
                        }
                        # Set auto-start on boot
                        [ -f /etc/rc.common -a "$(cat /proc/1/comm)" = "procd" ] && /etc/init.d/shellcrash enable
                        ckcmd systemctl && [ "$(cat /proc/1/comm)" = "systemd" ] && systemctl enable shellcrash.service > /dev/null 2>&1
                        rm -rf "$CRASHDIR"/.dis_startup
                        autostart=enable
                        # Detect IP forwarding
                        if [ "$(cat /proc/sys/net/ipv4/ip_forward)" = "0" ];then
                                echo "-----------------------------------------------"
                                echo -e "\033[33mDetected that IP forwarding is not enabled. LAN devices will not be able to connect to the network. Enable now?\033[0m"
                                read -p "Enable? (1/0) > " res
                                [ "$res" = 1 ] && {
                                        echo 'net.ipv4.ip_forward = 1' >> /etc/sysctl.conf
                                        sysctl -w net.ipv4.ip_forward=1
                                } && echo "IPv4 forwarding successfully enabled. If it didn't work, please reboot manually!" || echo "Enable failed! Please search Google for your device's method!"
                        fi
                        # Disable net.bridge.bridge-nf-call-iptables enabled by docker
                        sysctl -w net.bridge.bridge-nf-call-iptables=0 > /dev/null 2>&1
                        sysctl -w net.bridge.bridge-nf-call-ip6tables=0 > /dev/null 2>&1
                        ;;
                2)
                        setconfig redir_mod "Redir_Mode"
                        [ -n "$(echo $cputype | grep -E "linux.*mips.*")" ] && setconfig crashcore "clash"
                        setconfig common_ports "OFF"
                        setconfig firewall_area '2'
                    ;;
                3)
                        mv -f $CFG_PATH.bak $CFG_PATH
                        echo -e "\033[32mScript settings restored!\033[0m"
                        echo -e "\033[33mPlease restart the script!\033[0m"
                        exit 0
                        ;;
                *)
                        errornum
                        forwhat
                        ;;
                esac
        }
        forwhat
        # Detect low memory mode
        dir_size=$(dir_avail "$CRASHDIR")
        if [ "$dir_size" -lt 10240 ];then
                echo "-----------------------------------------------"
                echo -e "\033[33mDetected that your installation directory has less than 10M space. Enable small flash mode?\033[0m"
                echo -e "\033[0mOnce enabled, core and database files will be downloaded to RAM, which takes up memory space\033[0m"
                echo -e "\033[0mFiles will be re-downloaded automatically on the first service run after each reboot\033[0m"
                echo "-----------------------------------------------"
                read -p "Enable? (1/0) > " res
                [ "$res" = 1 ] && {
                        BINDIR=/tmp/ShellCrash
                        setconfig BINDIR /tmp/ShellCrash "$CRASHDIR"/configs/command.env
                }
        fi
        # Enable recommended auto-tasks
        . "$CRASHDIR"/menus/5_task.sh && task_recom
        # Xiaomi device soft-hardening
        if [ "$systype" = "mi_snapshot" ];then
                echo "-----------------------------------------------"
                echo -e "\033[33mDetected as Xiaomi router. Soft-hardening prevents SSH loss after upgrade\033[0m"
                read -p "Enable soft-hardening? (1/0) > " res
                [ "$res" = 1 ] && mi_autoSSH
        fi
        # Prompt to import subscription or config
        [ ! -s "$CRASHDIR"/yamls/config.yaml -a ! -s "$CRASHDIR"/jsons/config.json ] && {
                echo "-----------------------------------------------"
                echo -e "\033[32mImport configuration file?\033[0m (Last step before running)"
                echo -e "\033[0mYou must have a config file to run the service!\033[0m"
                echo "-----------------------------------------------"
                read -p "Import now? (1/0) > " res
                [ "$res" = 1 ] && inuserguide=1 && {
                        . "$CRASHDIR"/menus/6_core_config.sh && set_core_config
                        inuserguide=""
                }
        }
        # Return to main interface
        echo "-----------------------------------------------"
        echo -e "\033[36mGreat! Now you just need to start the service to enjoy!\033[0m"
        echo "-----------------------------------------------"
        read -p "Start service immediately? (1/0) > " res
        [ "$res" = 1 ] && start_core && sleep 2
        main_menu
}
