#!/bin/sh

[ -z "$CRASHDIR" ] && CRASHDIR=$( cd $(dirname $0);cd ..;pwd)
. "$CRASHDIR"/libs/web_json.sh
. "$CRASHDIR"/libs/web_get_lite.sh
. "$CRASHDIR"/menus/running_status.sh
. "$CRASHDIR"/configs/gateway.cfg
. "$CRASHDIR"/configs/ShellCrash.cfg

TMPDIR='/tmp/ShellCrash'
API="https://api.telegram.org/bot$TG_TOKEN"
STATE_FILE="$TMPDIR/tgbot_state"
LOGFILE="$TMPDIR/tgbot.log"
OFFSET=0

### --- Basic Functions --- ###
web_download(){
	setproxy
	if curl --version >/dev/null 2>&1; then
		curl -kfsSl "$1" -o "$2"
	else
		wget -Y on -q --timeout=3 -O "$2" "$1"
	fi
}
web_upload(){
	curl -ksSfl -X POST --connect-timeout 20 "$API/sendDocument" -F "chat_id=$TG_CHATID" -F "document=@$1" >/dev/null
}
send_msg(){
    TEXT="$1"
	web_json_post "$API/sendMessage" "{\"chat_id\":\"$TG_CHATID\",\"text\":\"$TEXT\",\"parse_mode\":\"Markdown\"}"
}
send_help(){
    TEXT=$(cat <<EOF
Join Discussion:
https://t.me/+6AElkMDzwPxmMmM1
Project Address:
https://github.com/juewuy/ShellClash
Related Tutorials:
https://juewuy.github.io
Buy me a coffee:
https://juewuy.github.io/yOF4Yf06Q/
Affiliate Airport: 
https://dler.pro/auth/register?affid=89698
https://pub.bigmeok.me?code=2PuWY9I7
EOF
)
	send_msg "$TEXT"
}
send_menu(){
	# Get running status
	PID=$(pidof CrashCore | awk '{print $NF}')
	if [ -n "$PID" ]; then
		run='🟢 Running'
		running_status
	else
		run='🟡 Not Running'
	fi
	corename=$(echo $crashcore | sed 's/singboxr/SingBoxR/' | sed 's/singbox/SingBox/' | sed 's/clash/Clash/' | sed 's/meta/Mihomo/')
    TEXT=$(cat <<EOF
*Welcome to ShellCrash!*_${versionsh_l}_
$corename Service $run
【*$redir_mod*】Memory Usage: $VmRSS
Uptime: $day$time
Please select an operation:
EOF
)
    MENU=$(cat <<EOF
{
  "inline_keyboard":[
    [
      {"text":"✈️ Enable Hijack","callback_data":"start_redir"},
      {"text":"💧 Lite Mode","callback_data":"stop_redir"},
      {"text":"🕹 Restart Service","callback_data":"restart"}
    ],
    [
      {"text":"📄 View Log","callback_data":"readlog"},
	  {"text":"🔃 File Transfer","callback_data":"transport"}
    ]
  ]
}
EOF
)
web_json_post "$API/sendMessage" "{\"chat_id\":\"$TG_CHATID\",\"text\":\"$TEXT\",\"parse_mode\":\"Markdown\",\"reply_markup\":$MENU}"
}
### --- File Transfer --- ###
send_transport_menu(){ 
    TEXT='Please select the specific file to upload or download:'
	if echo "$crashcore" | grep -q 'singbox';then
		config_type=json
	else
		config_type=yaml
	fi

	if curl -h >/dev/null 2>&1;then
		CURL_KB=$(cat <<EOF
	[
      {"text":"📥 Download Log","callback_data":"ts_get_log"},
      {"text":"💾 Backup Settings","callback_data":"ts_get_bak"},
      {"text":"⬇️ Download Config","callback_data":"ts_get_ccf"}
    ],
EOF
)
	else
		CURL_KB='[{"text":"⚠️ Current device lacks curl, only upload supported!","callback_data":"noop"}],'
	fi
    MENU=$(cat <<EOF
{
  "inline_keyboard":[
	$CURL_KB
    [
      {"text":"🪐 Upload Kernel","callback_data":"ts_up_core"},
	  {"text":"🔄 Restore Settings","callback_data":"ts_up_bak"},
      {"text":"⬆️ Upload Config","callback_data":"ts_up_ccf"}
    ]
  ]
}
EOF
)

web_json_post "$API/sendMessage" "{\"chat_id\":\"$TG_CHATID\",\"text\":\"$TEXT\",\"parse_mode\":\"Markdown\",\"reply_markup\":$MENU}"

}
process_file(){
	case "$FILE_TYPE" in
		1)
			. "$CRASHDIR"/libs/core_tools.sh
			core_check "$TMPDIR/$FILE_NAME" && res='Success! Restarting service soon!' || res='Failed, please check the file or try again!'
			send_msg "Kernel Update $res"
			sleep 2
			"$CRASHDIR"/start.sh start
		;;
		2)
			tar -zxf "$TMPDIR/$FILE_NAME" -C "$CRASHDIR"/configs && res='Configuration restored, please restart the service manually!' || res='Decompression failed, please check the file or try again!'
			send_msg "$res"
		;;
		3)
			mv -f "$TMPDIR/$FILE_NAME" "$CRASHDIR/${config_type}s/" && res='Configuration file uploaded, please restart the service manually!' || res='Upload failed, please check the file or try again!'
			send_msg "$res"
		;;
	esac
	rm -f "$TMPDIR/$FILE_NAME"
	send_menu
}
download_file(){
	FILE_NAME=$(echo "$UPDATES" | sed 's/"callback_query".*//g' | grep -o '"file_name":"[^"]*"' | head -n1 | sed 's/.*:"//;s/"$//' | grep -E '\.(gz|upx|json|yaml)$')
	if [ -n "$FILE_NAME" ];then
		FILE_PATH=$(web_get_lite "$API/getFile?file_id=$FILE_ID" | grep -o '"file_path":"[^"]*"' | sed 's/.*:"//;s/"$//')
		API_FILE="https://api.telegram.org/file/bot$TG_TOKEN"
		web_download "$API_FILE/$FILE_PATH" "$TMPDIR/$FILE_NAME"
		if [ "$?" = 0 ];then
			process_file
		else
			send_msg "Network error, upload failed! Please try again!"
		fi
	else
		send_msg "File format mismatch, upload failed!"
	fi
	OFFSET=$((OFFSET + 1))
	continue
}
### --- Specific Operation Functions --- ###
do_start_fw(){
	[ -z "$redir_mod_bf" ] && redir_mod_bf='Redir Mode'
	redir_mod=$redir_mod_bf
	setconfig redir_mod $redir_mod
	"$CRASHDIR"/start.sh start_firewall
    echo "ShellCrash Transparent Routing *$redir_mod_bf* enabled!" > "$LOGFILE"
}
do_stop_fw(){
	redir_mod_bf=$redir_mod
	redir_mod='Lite Mode'
	setconfig redir_mod $redir_mod
	"$CRASHDIR"/start.sh stop_firewall
    echo "ShellCrash switched to Lite Mode!" > "$LOGFILE"
}
do_restart(){
    "$CRASHDIR"/start.sh restart
    echo "ShellCrash service restarted!" > "$LOGFILE"
}
do_set_sub(){
    #echo "$1" "$2" >> "$CRASHDIR"/configs/providers.cfg
    echo "Error, feature not yet completed!" > "$LOGFILE"

}
transport(){ # File Transfer
	case "$CALLBACK" in
		"ts_get_log")
			web_upload "$TMPDIR"/ShellCrash.log
			send_menu 
		;;
		"ts_get_bak")
			now=$(date +%Y%m%d_%H%M%S)
			FILE="$TMPDIR/configs_$now.tar.gz"
			tar -zcf "$FILE" -C "$CRASHDIR/configs/" .
			web_upload "$FILE"
			rm -rf "$FILE"
			send_menu 
		;;
		"ts_get_ccf")
			FILE="$TMPDIR/$config_type.tar.gz"
			tar -zcf "$FILE" -C "$CRASHDIR/${config_type}s/" .
			web_upload "$FILE"
			rm -rf "$FILE"
			send_menu 
		;;
		"ts_up_core")
			FILE_TYPE=1
			send_msg  "Please send the kernel to upload, must be a [${corename}] kernel ending in tar.gz, .gz or .upx!"
		;;
		"ts_up_bak")
			FILE_TYPE=2
			send_msg  "Please send the backup file to restore, must be in [.tar.gz] format!"
		;;
		"ts_up_ccf")
			FILE_TYPE=3
			send_msg  "Please send the configuration file to upload, must be in [.${config_type}] format, custom configs supported!"
		;;
	esac
}

### --- Polling Main Process --- ###
polling(){
	while true; do
		UPDATES=$(web_get_lite "$API/getUpdates?timeout=25&offset=$OFFSET")

		echo "$UPDATES" | grep -q '"update_id"' || {
			sleep 10 # Prevent aggressive requests during poor network
			continue
		}
		
		OFFSET=$(echo "$UPDATES" | grep -o '"update_id":[0-9]*' | tail -n1 | cut -d: -f2)
		OFFSET=$((OFFSET + 1))
		
		### --- Handle Button Events --- ###
		CALLBACK=$(echo "$UPDATES" | grep -o '"data":"[^"]*"' | head -n1 | sed 's/.*:"//;s/"$//')
		FILE_ID=$(echo "$UPDATES" | sed 's/"callback_query".*//g' | grep -o '"file_id":"[^"]*"' | head -n1 | sed 's/.*:"//;s/"$//')
		
		[ -n "$FILE_ID" ] && download_file
		[ -n "$CALLBACK" ] && case "$CALLBACK" in
			"start_redir")
				if [ "$redir_mod" = 'Lite Mode' ];then
					do_start_fw
					send_msg  "Switched to $redir_mod_bf!"
				else
					send_msg  "Currently already in $redir_mod!"
				fi
				send_menu 
				continue
			;;
			"stop_redir")
				if [ "$redir_mod" != 'Lite Mode' ];then
					do_stop_fw
					send_msg  "Switched to Lite Mode"
				else
					send_msg  "Currently already in Lite Mode!"
				fi
				send_menu 
				continue
			;;
			"restart")
				do_restart
				send_msg  "🔄 Service restarted"
				sleep 10
				send_menu 
				continue
			;;
			"readlog")
				send_msg  "📄 Log content as follows (filtered task logs):\n\`\`\`$(grep -v 'Task' $TMPDIR/ShellCrash.log | tail -n 20)\`\`\`"
				sleep 3
				send_menu 
				continue
			;;
			"transport")
				send_transport_menu
				continue
			;;
			"set_sub")
				echo "await_sub" > "$STATE_FILE"
				send_msg  "✏ Please enter the new subscription link:"
				continue
			;;
			ts_*)
				transport
				continue
			;;
		esac


		### --- Handle Subscription Input --- ###
		TEXT=$(echo "$UPDATES" | grep -o '"text":"[^"]*"' | tail -n1 | sed 's/.*"text":"//;s/"$//')

		if [ "$(cat "$STATE_FILE" 2>/dev/null)" = "await_sub" ]; then
			echo "" > "$STATE_FILE"
			do_set_sub "$TEXT"
			send_msg  "Subscription update complete:\n$(cat "$LOGFILE")"
			send_menu 
			continue
		fi


		### Handle Commands ###
		case "$TEXT" in
		/crash)
			send_menu
		;;
		/help)
			send_help
		;;
		esac

	done
}

#send_menu

polling

