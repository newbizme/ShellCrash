#!/bin/sh
# Copyright (C) Juewuy

[ -n "$__IS_MODULE_7_GATEWAY_LOADED" ] && return
__IS_MODULE_7_GATEWAY_LOADED=1

. "$GT_CFG_PATH"
. "$CRASHDIR"/menus/check_port.sh
. "$CRASHDIR"/libs/gen_base64.sh

# Access and Control Main Menu
gateway(){
	echo "-----------------------------------------------"
	echo -e "\033[30;47mWelcome to Access & Control Menu:\033[0m"
	echo "-----------------------------------------------"
	echo -e " 1 Configure \033[33mPublic Network Firewall\033[0m			\033[32m$fw_wan\033[0m"
	echo -e " 2 Configure \033[36mTelegram Control Bot\033[0m		\033[32m$bot_tg_service\033[0m"
	echo -e " 3 Configure \033[36mDDNS Dynamic DNS\033[0m"
	[ "$disoverride" != "1" ] && {
		echo -e " 4 Customize \033[33mPublic Vmess Inbound\033[0m Node		\033[32m$vms_service\033[0m"
		echo -e " 5 Customize \033[33mPublic SS Inbound\033[0m Node	\033[32m$sss_service\033[0m"
		echo -e " 6 Configure \033[36mTailscale Intranet\033[0m (Singbox only)	\033[32m$ts_service\033[0m"
		echo -e " 7 Configure \033[36mWireguard Client\033[0m (Singbox only)	\033[32m$wg_service\033[0m"
	}
	echo -e " 0 Return to Previous Menu"
	echo "-----------------------------------------------"
	read -p "Please enter the corresponding number > " num
	case "$num" in
	0) ;;
	1)
        echo "-----------------------------------------------"
        if [ -n "$(pidof CrashCore)" ] && [ "$firewall_mod" = 'iptables' ]; then
            read -p "Service needs to stop first, continue? (1/0) > " res
            [ "$res" = 1 ] && "$CRASHDIR"/start.sh stop && set_fw_wan
        else
            set_fw_wan
        fi
		gateway
	;;
	2)
		set_bot_tg
		gateway
	;;
	3)
		. "$CRASHDIR"/menus/ddns.sh && ddns_menu
		gateway
	;;
	4)
		set_vmess
		gateway
	;;
	5)
		set_shadowsocks
		gateway
	;;
	6)
		if echo "$crashcore" | grep -q 'sing';then
			set_tailscale
		else
			echo -e "\033[33m$crashcore core does not support this feature, please change core first!\033[0m"
			sleep 1
		fi
		gateway
	;;
	7)
		if echo "$crashcore" | grep -q 'sing';then
			set_wireguard
		else
			echo -e "\033[33m$crashcore core does not support this feature, please change core first!\033[0m"
			sleep 1
		fi
		gateway
	;;
	*) errornum ;;
	esac
}
# Public Network Firewall
set_fw_wan() {
	[ -z "$fw_wan" ] && fw_wan=ON
	echo "-----------------------------------------------"
	echo -e "\033[31mNote:\033[0m If running on VPS, you must also allow corresponding ports in VPS security groups"
	[ -n "$fw_wan_ports" ] && 
	echo -e "Currently allowed manual ports: \033[36m$fw_wan_ports\033[0m"
	[ -n "$vms_port$sss_port" ] && 
	echo -e "Currently allowed auto ports: \033[36m$vms_port $sss_port\033[0m"
	echo -e "Default intercepted ports: \033[33m$dns_port,$mix_port,$db_port\033[0m"
	echo "-----------------------------------------------"
	echo -e " 1 Enable/Disable Public Firewall:	\033[36m$fw_wan\033[0m"
	echo -e " 2 Add allowed port (includes default intercepted ports)"
	echo -e " 3 Remove specific manual allowed port"
	echo -e " 4 Clear all manual allowed ports"
	echo -e " 0 Return to Previous Menu"
	echo "-----------------------------------------------"
	read -p "Please enter the corresponding number > " num
	case $num in
	1)
		if [ "$fw_wan" = ON ];then
			read -p "Confirm disable firewall? This poses a significant security risk! (1/0) > " res
			[ "$res" = 1 ] && fw_wan=OFF || fw_wan=ON
		else
			fw_wan=ON
		fi
		setconfig fw_wan "$fw_wan"
		set_fw_wan
	;;
	2)
		port_count=$(echo "$fw_wan_ports" | awk -F',' '{print NF}' )
		if [ "$port_count" -ge 10 ];then
			echo -e "\033[31mMaximum 10 allowed ports supported, please remove some first!\033[0m"
		else
			read -p "Please enter the port number to allow > " port
			if echo ",$fw_wan_ports," | grep -q ",$port,";then	
				echo -e "\033[31mInput error! Do not add duplicate ports!\033[0m"
			elif [ "$port" -lt 1 ] || [ "$port" -gt 65535 ]; then
				echo -e "\033[31mInput error! Please enter a valid value (1-65535)!\033[0m"
			else
				fw_wan_ports=$(echo "$fw_wan_ports,$port" | sed "s/^,//")
				setconfig fw_wan_ports "$fw_wan_ports"
			fi
		fi
		sleep 1
		set_fw_wan
	;;
	3)
		read -p "Please enter the port number to remove > " port
		if echo ",$fw_wan_ports," | grep -q ",$port,";then	
			if [ "$port" -lt 1 ] || [ "$port" -gt 65535 ]; then
				echo -e "\033[31mInput error! Please enter a valid value (1-65535)!\033[0m"
			else
				fw_wan_ports=$(echo ",$fw_wan_ports," | sed "s/,$port//; s/^,//; s/,$//")
				setconfig fw_wan_ports "$fw_wan_ports"
			fi
		else
			echo -e "\033[31mInput error! Please enter a port that has been added!\033[0m"
		fi
		sleep 1
		set_fw_wan
	;;
	4)
		fw_wan_ports=''
		setconfig fw_wan_ports
		sleep 1
		set_fw_wan
	;;
	*)
		errornum
	;;
	esac
}
# TG Bot Related
set_bot_tg_config(){
	setconfig TG_TOKEN "$TOKEN" "$GT_CFG_PATH"
	setconfig TG_CHATID "$chat_ID" "$GT_CFG_PATH"
	# Set bot shortcut commands
	JSON=$(cat <<EOF
{
  "commands": [
    {"command": "crash", "description": "Call ShellCrash Menu"},
    {"command": "help",  "description": "View Help"}
  ]
}
EOF
)
	TEXT='Telegram Bot setup complete!'
	. "$CRASHDIR"/libs/web_json.sh
	bot_api="https://api.telegram.org/bot$TOKEN"
	web_json_post "$bot_api/setMyCommands" "$JSON"
	web_json_post "$bot_api/sendMessage" '{"chat_id":"'"$chat_ID"'","text":"'"$TEXT"'","parse_mode":"Markdown"}'
	echo -e "\033[32m$TEXT\033[0m"
}
set_bot_tg_init(){
	. "$CRASHDIR"/menus/bot_tg_bind.sh && private_bot && set_bot
	if [ "$?" = 0 ]; then
		set_bot_tg_config
		return 0
	else
		return 1
	fi
}
set_bot_tg_service(){
	if [ "$bot_tg_service" = ON ];then
		bot_tg_service=OFF
		. "$CRASHDIR"/menus/bot_tg_service.sh && bot_tg_stop
	else
		bot_tg_service=ON
		[ -n "$(pidof CrashCore)" ] && . "$CRASHDIR"/menus/bot_tg_service.sh && bot_tg_start
	fi
	setconfig bot_tg_service "$bot_tg_service"
}
set_bot_tg(){
	[ -n "$ts_auth_key" ] && ts_auth_key_info='Set'
	[ -n "$TG_CHATID" ] && TG_CHATID_info='Bound'
	echo "-----------------------------------------------"
	echo -e "\033[31mNote:\033[0m Due to network environment, this bot only runs when service starts!"
	echo "-----------------------------------------------"
	echo -e " 1 Enable/Disable TG-BOT Service	\033[32m$bot_tg_service\033[0m"
	echo -e " 2 TG-BOT Binding Settings	\033[32m$TG_CHATID_info\033[0m"
	echo -e " 0 Return to Previous Menu \033[0m"
	echo "-----------------------------------------------"
	read -p "Please enter the corresponding number > " num
	case "$num" in
	0) ;;
	1)
		. "$GT_CFG_PATH"
		if [ -n "$TG_CHATID" ];then
			set_bot_tg_service
		else
			echo -e "\033[31mPlease bind TG-BOT first!\033[0m"
		fi
		sleep 1
		set_bot_tg
	;;
	2)
		if [ -n "$chat_ID" ] && [ -n "$push_TG" ] && [ "$push_TG" != 'publictoken' ]; then
			read -p "Detected existing TG Push BOT, use it directly? (1/0) > " res
			if [ "$res" = 1 ]; then
				TOKEN="$push_TG"
				set_bot_tg_config
				set_bot_tg
				return
			fi
		fi
		set_bot_tg_init
		set_bot_tg
	;;
	*)
		errornum
	;;
	esac		
}

# Custom Inbound
set_vmess() {
    while true; do
        echo "-----------------------------------------------"
        echo -e "\033[31mNote:\033[0m Set ports will be added to Public Firewall and auto-allowed!\n      Script only provides basic functions; use custom config for more needs!"
        echo -e "      \033[31mDo not use to build illegal nodes; you are responsible for consequences!\033[0m"
        echo "-----------------------------------------------"
        echo -e " 1 \033[32mEnable/Disable\033[0m Vmess Inbound	\033[32m$vms_service\033[0m"
        echo "-----------------------------------------------"
        echo -e " 2 Set \033[36mListening Port\033[0m:	\033[36m$vms_port\033[0m"
        echo -e " 3 Set \033[33mWS-path (Optional)\033[0m:	\033[33m$vms_ws_path\033[0m"
        echo -e " 4 Set \033[36mKey-uuid\033[0m:	\033[36m$vms_uuid\033[0m"
        echo -e " 5 One-click generate \033[32mRandom Key\033[0m"
        echo -e " 6 Set \033[36mObfuscation Host (Optional)\033[0m:	\033[33m$vms_host\033[0m"
        gen_base64 1 >/dev/null 2>&1 &&
            echo -e " 7 One-click generate \033[32mSharing Link\033[0m"
        echo -e " 0 Return to Previous Menu \033[0m"
        echo "-----------------------------------------------"
        read -p "Please enter the corresponding number > " num
        case "$num" in
        "" | 0)
            break
            ;;
        1)
            if [ "$vms_service" = ON ]; then
                vms_service=OFF
                setconfig vms_service "$vms_service"
            else
                if [ -n "$vms_port" ] && [ -n "$vms_uuid" ]; then
                    vms_service=ON
                    setconfig vms_service "$vms_service"
                else
                    echo -e "\033[31mPlease complete mandatory settings first!\033[0m"
                    sleep 1
                fi
            fi
            ;;
        2)
            read -p "Enter port number (Enter 0 to delete) > " text
            if [ "$text" = 0 ]; then
                vms_port=''
                setconfig vms_port "" "$GT_CFG_PATH"
            elif check_port "$text"; then
                vms_port="$text"
                setconfig vms_port "$text" "$GT_CFG_PATH"
            else
                sleep 1
            fi
            ;;
        3)
            read -p "Enter ws-path (Enter 0 to delete) > " text
            if [ "$text" = 0 ]; then
                vms_ws_path=''
                setconfig vms_ws_path "" "$GT_CFG_PATH"
            elif echo "$text" | grep -qE '^/'; then
                vms_ws_path="$text"
                setconfig vms_ws_path "$text" "$GT_CFG_PATH"
            else
                echo -e "\033[31mInvalid path, must start with [/]!\033[0m"
                sleep 1
            fi
            ;;
        4)
            read -p "Enter UUID (Enter 0 to delete) > " text
            if [ "$text" = 0 ]; then
                vms_uuid=''
                setconfig vms_uuid "" "$GT_CFG_PATH"
            elif echo "$text" | grep -qiE '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'; then
                vms_uuid="$text"
                setconfig vms_uuid "$text" "$GT_CFG_PATH"
            else
                echo -e "\033[31mInvalid UUID format, please re-enter or use random generator!\033[0m"
                sleep 1
            fi
            ;;
        5)
            vms_uuid=$(cat /proc/sys/kernel/random/uuid)
            setconfig vms_uuid "$vms_uuid" "$GT_CFG_PATH"
            sleep 1
            ;;
        6)
            read -p "Enter obfuscation host (Enter 0 to delete) > " text
            if [ "$text" = 0 ]; then
                vms_host=''
                setconfig vms_host "" "$GT_CFG_PATH"
            else
                vms_host="$text"
                setconfig vms_host "$text" "$GT_CFG_PATH"
            fi
            ;;
        7)
            read -p "Enter local public IP (4/6) or Domain > " host_wan
            if [ -n "$host_wan" ] && [ -n "$vms_port" ] && [ -n "$vms_uuid" ]; then
                [ -n "$vms_ws_path" ] && vms_net=ws
                vms_json=$(
                    cat <<EOF
{
  "v": "2",
  "ps": "ShellCrash_vms_in",
  "add": "$host_wan",
  "port": "$vms_port",
  "id": "$vms_uuid",
  "aid": "0",
  "type": "auto",
  "net": "$vms_net",
  "path": "$vms_ws_path",
  "host": "$vms_host"
}
EOF
                )
                vms_link="vmess://$(gen_base64 "$vms_json")"
                echo "-----------------------------------------------"
                echo -e "Your sharing link is (Do not share with others):\n\033[32m$vms_link\033[0m"
            else
                echo -e "\033[31mPlease complete mandatory settings first!\033[0m"
            fi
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

set_shadowsocks(){
	echo "-----------------------------------------------"
	echo -e "\033[31mNote:\033[0m Set ports will be added to Public Firewall and auto-allowed!\n      Script only provides basic functions; use custom config for more needs!"
	echo -e "      \033[31mDo not use to build illegal nodes; you are responsible for consequences!\033[0m"
	echo "-----------------------------------------------"
	echo -e " 1 \033[32mEnable/Disable\033[0m ShadowSocks Inbound	\033[32m$sss_service\033[0m"
	echo "-----------------------------------------------"
	echo -e " 2 Set \033[36mListening Port\033[0m:	\033[36m$sss_port\033[0m"
	echo -e " 3 Select \033[33mEncryption Protocol\033[0m:	\033[33m$sss_cipher\033[0m"
	echo -e " 4 Set \033[36mpassword\033[0m:	\033[36m$sss_pwd\033[0m"
	gen_base64 1 >/dev/null 2>&1 &&
	echo -e " 5 One-click generate Sharing Link"
	echo -e " 0 Return to Previous Menu \033[0m"
	echo "-----------------------------------------------"
	read -p "Please enter the corresponding number > " num
	case "$num" in
	0) ;;
	1)
		if [ "$sss_service" = ON ];then
			sss_service=OFF
			setconfig sss_service "$sss_service"
		else
			if [ -n "$sss_port" ] && [ -n "$sss_cipher" ] && [ -n "$sss_pwd" ];then
				sss_service=ON
				setconfig sss_service "$sss_service"
			else
				echo -e "\033[31mPlease complete mandatory settings first!\033[0m"
				sleep 1
			fi
		fi
		set_shadowsocks
	;;
	2)
		read -p "Enter port number (Enter 0 to delete) > " text
		if [ "$text" = 0 ];then
			sss_port=''
			setconfig sss_port "" "$GT_CFG_PATH"
		elif check_port "$text"; then
			sss_port="$text"
			setconfig sss_port "$text" "$GT_CFG_PATH"
		else
			sleep 1
		fi
		set_shadowsocks
	;;
	3)
		echo "-----------------------------------------------"
		echo -e " 1 \033[32mxchacha20-ietf-poly1305\033[0m"
		echo -e " 2 \033[32mchacha20-ietf-poly1305\033[0m"
		echo -e " 3 \033[32maes-128-gcm\033[0m"
		echo -e " 4 \033[32maes-256-gcm\033[0m"
		gen_random 1 >/dev/null && {
			echo "-----------------------------------------------"
			echo -e "\033[31mNote:\033[0m 2022 series encryption must use randomly generated passwords!"
			echo -e " 5 \033[32m2022-blake3-chacha20-poly1305\033[0m"
			echo -e " 6 \033[32m2022-blake3-aes-128-gcm\033[0m"
			echo -e " 7 \033[32m2022-blake3-aes-256-gcm\033[0m"
		}
		echo "-----------------------------------------------"
		echo -e " 0 Return to Previous Menu"
		read -p "Select the encryption protocol to use > " num
		case "$num" in
		1)
			sss_cipher=xchacha20-ietf-poly1305
			sss_pwd=$(gen_random 16)
		;;
		2)
			sss_cipher=chacha20-ietf-poly1305
			sss_pwd=$(gen_random 16)
		;;
		3)
			sss_cipher=aes-128-gcm
			sss_pwd=$(gen_random 16)
		;;
		4)
			sss_cipher=aes-256-gcm
			sss_pwd=$(gen_random 16)
		;;
		5)
			sss_cipher=2022-blake3-chacha20-poly1305
			sss_pwd=$(gen_random 32)
		;;
		6)
			sss_cipher=2022-blake3-aes-128-gcm
			sss_pwd=$(gen_random 16)
		;;
		7)
			sss_cipher=2022-blake3-aes-256-gcm
			sss_pwd=$(gen_random 32)
		;;
		*)
		;;
		esac
		setconfig sss_cipher "$sss_cipher" "$GT_CFG_PATH"
		setconfig sss_pwd "$sss_pwd" "$GT_CFG_PATH"
		set_shadowsocks
	;;
	4)
		if echo "$sss_cipher" |grep -q '2022-blake3';then
			echo -e "\033[31mNote:\033[0m 2022 series encryption must use script-generated random passwords!"
			sleep 1
		else
			read -p "Enter key (Enter 0 to delete) > " text
			[ "$text" = 0 ] && sss_pwd='' || sss_pwd="$text"
			setconfig sss_pwd "$text" "$GT_CFG_PATH"
		fi
		set_shadowsocks
	;;
	5)
		read -p "Enter local public IP (4/6) or Domain > " text
		if [ -n "$text" ] && [ -n "$sss_port" ] && [ -n "$sss_cipher" ] && [ -n "$sss_pwd" ];then
			ss_link="ss://$(gen_base64 "$sss_cipher":"$sss_pwd")@${text}:${sss_port}#ShellCrash_ss_in"
			echo "-----------------------------------------------"
			echo -e "Your sharing link is (Do not share with others):\n\033[32m$ss_link\033[0m"
		else
			echo -e "\033[31mPlease complete mandatory settings first!\033[0m"
		fi
		sleep 1
		set_shadowsocks
	;;
	*) errornum ;;
	esac		
}
# Custom Endpoint
set_tailscale(){
	[ -n "$ts_auth_key" ] && ts_auth_key_info='*********'
	echo "-----------------------------------------------"
	echo -e "\033[31mNote:\033[0m Default core does not compile Tailscale module to save memory\nPlease update to full version core first!"
	echo -e "Create Key: \033[32;4mhttps://login.tailscale.com/admin/settings/keys\033[0m"
	echo -e "Access non-local targets needs Announcement: \033[32;4mhttps://login.tailscale.com\033[0m"
	echo -e "Access non-local targets requires Subnet or EXIT-NODE mode in terminal"
	echo "-----------------------------------------------"
	echo -e " 1 \033[32mEnable/Disable\033[0m Tailscale Service	\033[32m$ts_service\033[0m"
	echo -e " 2 Set \033[36mKey\033[0m (Auth Key)		$ts_auth_key_info"
	echo -e " 3 Announce \033[33mIntranet Subnet\033[0m (Subnet)	\033[36m$ts_subnet\033[0m"
	echo -e " 4 Announce \033[31mAll Traffic\033[0m (EXIT-NODE)	\033[36m$ts_exit_node\033[0m"
	echo -e " 5 Set \033[36mDevice Name\033[0m (Optional)		$ts_hostname"
	echo -e " 0 Return to Previous Menu \033[0m"
	echo "-----------------------------------------------"
	read -p "Please enter the corresponding number > " num
	case "$num" in
	0) ;;
	1)
		if [ -n "$ts_auth_key" ];then
			[ "$ts_service" = ON ] && ts_service=OFF || ts_service=ON
			setconfig ts_service "$ts_service"
		else
			echo -e "\033[31mPlease set Key first!\033[0m"
			sleep 1
		fi
		set_tailscale
	;;
	2)
		read -p "Enter Key (Enter 0 to delete) > " text
		[ "$text" = 0 ] && unset ts_auth_key ts_auth_key_info || ts_auth_key="$text"
		setconfig ts_auth_key "$ts_auth_key" "$GT_CFG_PATH"
		set_tailscale
	;;
	3)
		[ "$ts_subnet" = true ] && ts_subnet=false || ts_subnet=true
		setconfig ts_subnet "$ts_subnet" "$GT_CFG_PATH"
		set_tailscale
	;;
	4)
		[ "$ts_exit_node" = true ] && ts_exit_node=false || {
			ts_exit_node=true
			echo -e "\033[31mNote:\033[0m Exitnode official DNS has bugs; either enable sniffing and disable Tailscale DNS,\nor set Global nameservers to device subnet IP and enable override."
			sleep 3
		}
		setconfig ts_exit_node "$ts_exit_node" "$GT_CFG_PATH"
		set_tailscale
	;;
	5)
		read -p "Enter device name to show in Tailscale > " ts_hostname
		setconfig ts_hostname "$ts_hostname" "$GT_CFG_PATH"
		set_tailscale
	;;
	*) errornum ;;
	esac		
}
set_wireguard(){
	[ -n "$wg_public_key" ] && wgp_key_info='*********' || unset wgp_key_info
	[ -n "$wg_private_key" ] && wgv_key_info='*********' || unset wgv_key_info
	[ -n "$wg_pre_shared_key" ] && wgpsk_key_info='*********' || unset wgpsk_key_info
	echo "-----------------------------------------------"
	echo -e "\033[31mNote:\033[0m Default core does not compile WireGuard module to save memory\nPlease update to full version core first!"
	echo "-----------------------------------------------"
	echo -e " 1 \033[32mEnable/Disable\033[0m Wireguard Service	\033[32m$wg_service\033[0m"
	echo "-----------------------------------------------"
	echo -e " 2 Set \033[36mEndpoint Address\033[0m:		\033[36m$wg_server\033[0m"
	echo -e " 3 Set \033[36mEndpoint Port\033[0m:		\033[36m$wg_port\033[0m"
	echo -e " 4 Set \033[36mPublicKey\033[0m:		\033[36m$wgp_key_info\033[0m"
	echo -e " 5 Set \033[36mPresharedKey\033[0m:	\033[36m$wgpsk_key_info\033[0m"
	echo "-----------------------------------------------"
	echo -e " 6 Set \033[33mPrivateKey\033[0m:	\033[33m$wgv_key_info\033[0m"
	echo -e " 7 Set \033[33mNetworking IPv4\033[0m:		\033[33m$wg_ipv4\033[0m"
	echo -e " 8 Optional \033[33mNetworking IPv6\033[0m:	\033[33m$wg_ipv6\033[0m"
	echo -e " 0 Return to Previous Menu \033[0m"
	echo "-----------------------------------------------"
	read -p "Please enter the corresponding number > " num
	case "$num" in
	0) ;;
	1)
		if [ -n "$wg_server" ] && [ -n "$wg_port" ] && [ -n "$wg_public_key" ] && [ -n "$wg_pre_shared_key" ] && [ -n "$wg_private_key" ] && [ -n "$wg_ipv4" ];then
			[ "$wg_service" = ON ] && wg_service=OFF || wg_service=ON
			setconfig wg_service "$wg_service"
		else
			echo -e "\033[31mPlease complete mandatory settings first!\033[0m"
			sleep 1
		fi
		set_wireguard
	;;
	[1-8])
		read -p "Enter content (Enter or 0 to delete) > " text
		[ "$text" = 0 ] && text=''
		case "$num" in
		2)
			wg_server="$text"
			setconfig wg_server "$text" "$GT_CFG_PATH"
		;;
		3)
			wg_port="$text"
			setconfig wg_port "$text" "$GT_CFG_PATH"
		;;
		4)
			wg_public_key="$text"
			setconfig wg_public_key "$text" "$GT_CFG_PATH"
		;;
		5)
			wg_pre_shared_key="$text"
			setconfig wg_pre_shared_key "$text" "$GT_CFG_PATH"
		;;
		6)
			wg_private_key="$text"
			setconfig wg_private_key "$text" "$GT_CFG_PATH"
		;;
		7)
			wg_ipv4="$text"
			setconfig wg_ipv4 "$text" "$GT_CFG_PATH"
		;;
		8)
			wg_ipv6="$text"
			setconfig wg_ipv6 "$text" "$GT_CFG_PATH"
		;;

		esac
		set_wireguard
	;;
	*) errornum ;;
	esac		
}
