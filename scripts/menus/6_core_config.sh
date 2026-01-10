#!/bin/sh
# Copyright (C) Juewuy

[ -n "$__IS_MODULE_6_CORECONFIG_LOADED" ] && return
__IS_MODULE_6_CORECONFIG_LOADED=1

YAMLSDIR="$CRASHDIR"/yamls
JSONSDIR="$CRASHDIR"/jsons

# Import subscription and configuration related
setrules(){ # Custom rules
	set_rule_type(){
		echo "-----------------------------------------------"
		echo -e "\033[33mPlease select the rule type\033[0m"
		echo $rule_type | awk -F ' ' '{for(i=1;i<=NF;i++){print i" "$i}}'
		echo -e " 0 Back to previous menu"
		read -p "Please enter the corresponding number > " num
		case "$num" in
		0) ;;
		[0-9]*)
			if [ $num -gt $(echo $rule_type | awk -F " " '{print NF}') ];then
				errornum
			else
				rule_type_set=$(echo $rule_type|cut -d' ' -f$num)
				echo "-----------------------------------------------"
				echo -e "\033[33mPlease enter the rule statement, which can be a domain name, wildcard domain, IP range, or other matching rule types\033[0m"
				read -p "Please enter the rule > " rule_state_set
				[ -n "$rule_state_set" ] && set_group_type || errornum
			fi
		;;
		*)
			errornum
		;;
		esac
	}
	set_group_type(){
		echo "-----------------------------------------------"
		echo -e "\033[36mPlease select a specific rule\033[0m"
		echo -e "\033[33mThese rules are read from the existing configuration file. If errors occur after changing config files, try re-adding them\033[0m"
		echo $rule_group | awk -F '#' '{for(i=1;i<=NF;i++){print i" "$i}}'
		echo -e " 0 Back to previous menu"
		read -p "Please enter the corresponding number > " num
		case "$num" in
		0) ;;
		[0-9]*)
			if [ $num -gt $(echo $rule_group | awk -F "#" '{print NF}') ];then
				errornum
			else
				rule_group_set=$(echo $rule_group|cut -d'#' -f$num)
				rule_all="- ${rule_type_set},${rule_state_set},${rule_group_set}"
				[ -n "$(echo IP-CIDR SRC-IP-CIDR IP-CIDR6|grep "$rule_type_set")" ] && rule_all="${rule_all},no-resolve"
				echo "$rule_all" >> "$YAMLSDIR"/rules.yaml
				echo "-----------------------------------------------"
				echo -e "\033[32mAdded successfully!\033[0m"
			fi
		;;
		*)
			errornum
		;;
		esac
	}
	del_rule_type(){
		echo -e "Enter the corresponding number to remove the rule:"
		sed -i '/^ *$/d; /^#/d' "$YAMLSDIR"/rules.yaml
		cat "$YAMLSDIR"/rules.yaml | grep -Ev '^#' | awk -F "#" '{print " "NR" "$1$2$3}'
		echo "-----------------------------------------------"
		echo -e " 0 Back to previous menu"
		read -p "Please enter the corresponding number > " num
		case "$num" in
		0)	;;
		'')	;;
		*)
			if [ "$num" -le "$(wc -l < "$YAMLSDIR"/rules.yaml)" ];then
				sed -i "${num}d" "$YAMLSDIR"/rules.yaml
				sleep 1
				del_rule_type
			else
				errornum
			fi
		;;
		esac
	}
	get_rule_group(){
		. "$CRASHDIR"/libs/web_save.sh
		get_save http://127.0.0.1:${db_port}/proxies | sed 's/:{/!/g' | awk -F '!' '{for(i=1;i<=NF;i++) print $i}' | grep -aE '"Selector|URLTest|LoadBalance"' | grep -aoE '"name":.*"now":".*",' | awk -F '"' '{print "#"$4}' | tr -d '\n'
	}
	echo "-----------------------------------------------"
	echo -e "\033[33mYou can quickly manage custom rules here\033[0m"
	echo -e "For batch operations, please manually edit: \033[36m $YAMLSDIR/rules.yaml\033[0m"
	echo -e "\033[33mSingbox and Clash share these rules for seamless switching!\033[0m"
	echo -e "For a large number of rules, please use the rule-set feature. \033[31mExcessive additions here may cause startup lag!\033[0m"
	echo "-----------------------------------------------"
	echo -e " 1 Add custom rule"
	echo -e " 2 Remove custom rule"
	echo -e " 3 Clear rule list"
	echo "$crashcore" | grep -q 'singbox' || echo -e " 4 Configure node bypass:	\033[36m$proxies_bypass\033[0m"
	echo -e " 0 Back to previous menu"
	read -p "Please enter the corresponding number > " num
	case "$num" in
	0)
	;;
	1)
		rule_type="DOMAIN-SUFFIX DOMAIN-KEYWORD IP-CIDR SRC-IP-CIDR DST-PORT SRC-PORT GEOIP GEOSITE IP-CIDR6 DOMAIN PROCESS-NAME"
		rule_group="DIRECT#REJECT$(get_rule_group)"
		set_rule_type
		setrules
	;;
	2)
		echo "-----------------------------------------------"
		if [ -s "$YAMLSDIR"/rules.yaml ];then
			del_rule_type
		else
			echo -e "Please add custom rules first!"
			sleep 1
		fi
		setrules
	;;
	3)
		read -p "Confirm clearing all custom rules? (1/0) > " res
		[ "$res" = "1" ] && sed -i '/^\s*[^#]/d' "$YAMLSDIR"/rules.yaml
		setrules
	;;
	4)
		echo "-----------------------------------------------"
		if [ "$proxies_bypass" = "OFF" ];then
			echo -e "\033[33mThis feature automatically sets the node domain or IP in the current config to direct rules to prevent double traffic!\033[0m"
			echo -e "\033[33mEnsure downstream devices use the same nodes as ShellCrash, otherwise it won't work!\033[0m"
			read -p "Enable node bypass? (1/0) > " res
			[ "$res" = "1" ] && proxies_bypass=ON
		else
			proxies_bypass=OFF
		fi
		setconfig proxies_bypass $proxies_bypass
		sleep 1
		setrules
	;;
	*)
		errornum
	;;
	esac
}
setgroups(){ # Custom Clash proxy groups
	set_group_type(){
		echo "-----------------------------------------------"
		echo -e "\033[33mNote: Group name must match the policy group specified in [Custom Rules] or [Custom Nodes]!\033[0m"
		echo -e "\033[33mSuggestion: Create the policy group first, then intelligently specify it in custom rules/nodes.\033[0m"
		echo -e "\033[33mTo add nodes under the current group, manually edit $YAMLSDIR/proxy-groups.yaml\033[0m"
		read -p "Enter custom policy group name (no numbers only, no special characters!) > " new_group_name
		echo "-----------------------------------------------"
		echo -e "\033[32mPlease select the type for group [$new_group_name]!\033[0m"
		echo $group_type_cn | awk '{for(i=1;i<=NF;i++){print i" "$i}}'
		read -p "Please enter the corresponding number > " num
		new_group_type=$(echo $group_type | awk '{print $'"$num"'}')
		if [ "$num" = "1" ];then
			unset new_group_url interval
		else
			read -p "Enter speed test URL, press Enter for default https://www.gstatic.com/generate_204 > " new_group_url
			[ -z "$new_group_url" ] && new_group_url=https://www.gstatic.com/generate_204
			new_group_url="url: '$new_group_url'"
			interval="interval: 300"
		fi
		set_group_add
		# Add custom policy group
		cat >> "$YAMLSDIR"/proxy-groups.yaml <<EOF
  - name: $new_group_name
    type: $new_group_type
    $new_group_url
    $interval
    proxies:
     - DIRECT
EOF
		sed -i "/^ *$/d" "$YAMLSDIR"/proxy-groups.yaml
		echo "-----------------------------------------------"
		echo -e "\033[32mAdded successfully!\033[0m"

	}
	set_group_add(){
		echo "-----------------------------------------------"
		echo -e "\033[36mSelect the policy groups you want to add this policy to\033[0m"
		echo -e "\033[32mTo add to multiple groups, enter multiple numbers separated by spaces\033[0m"
		echo "-----------------------------------------------"
		echo $proxy_group | awk -F '#' '{for(i=1;i<=NF;i++){print i" "$i}}'
		echo "-----------------------------------------------"
		echo -e " 0 Skip adding"
		read -p "Enter numbers (multiple separated by space) > " char
		case "$char" in
		0) ;;
		*)
			for num in $char;do
				rule_group_set=$(echo $proxy_group|cut -d'#' -f$num)
				rule_group_add="${rule_group_add}#${rule_group_set}"
			done
			if [ -n "$rule_group_add" ];then
				new_group_name="$new_group_name$rule_group_add"
				unset rule_group_add
			else
				errornum
			fi
		;;
		esac
	}
	echo "-----------------------------------------------"
	echo -e "\033[33mYou can quickly manage custom policy groups here\033[0m"
	echo -e "\033[36mFor modifications or batch operations, manually edit: $YAMLSDIR/proxy-groups.yaml\033[0m"
	echo "-----------------------------------------------"
	echo -e " 1 Add custom policy group"
	echo -e " 2 View custom policy groups"
	echo -e " 3 Clear custom policy groups"
	echo -e " 0 Back to previous menu"
	read -p "Please enter the corresponding number > " num
	case "$num" in
	0)
	;;
	1)
		group_type="select url-test fallback load-balance"
		group_type_cn="Manual-Select Auto-Select Fault-Tolerance Load-Balance"
		proxy_group="$(cat "$YAMLSDIR"/proxy-groups.yaml "$YAMLSDIR"/config.yaml 2>/dev/null | sed "/#Custom Policy Group Start/,/#Custom Policy Group End/d" | grep -Ev '^#' | grep -o '\- name:.*' | sed 's/#.*//' | sed 's/- name: /#/g' | tr -d '\n' | sed 's/#//')"
		set_group_type
		setgroups
	;;
	2)
		echo "-----------------------------------------------"
		cat "$YAMLSDIR"/proxy-groups.yaml
		setgroups
	;;
	3)
		read -p "Confirm clearing all custom policy groups? (1/0) > " res
		[ "$res" = "1" ] && echo '#Used for adding custom policy groups' > "$YAMLSDIR"/proxy-groups.yaml
		setgroups
	;;
	*)
		errornum
	;;
	esac
}
setproxies(){ # Custom Clash nodes
	set_proxy_type(){
		echo "-----------------------------------------------"
		echo -e "\033[33mNote: Node format must be a single line, no brackets, name: must be at the beginning, e.g.:\033[0m"
		echo -e "\033[36m【name: \"test\", server: 192.168.1.1, port: 12345, type: socks5, udp: true】\033[0m"
		echo -e "For more examples, refer to: \033[32m https://juewuy.github.io/ \033[0m"
		read -p "Please enter node > " proxy_state_set
		if [ -n "$(echo $proxy_state_set | grep "#" )" ];then
			echo -e "\033[33mAbsolutely NO [#] characters allowed!!!\033[0m"
		elif [ -n "$(echo $proxy_state_set | grep -E "^name:" )" ];then
			set_group_add
		else
			errornum
		fi
	}
	set_group_add(){
		echo "-----------------------------------------------"
		echo -e "\033[36mSelect the policy groups you want to add the node to\033[0m"
		echo -e "\033[32mTo add to multiple groups, enter multiple numbers separated by spaces\033[0m"
		echo -e "\033[33mFor custom policy groups, add them using the [Manage Custom Policy Groups] feature first\033[0m"
		echo "-----------------------------------------------"
		echo $proxy_group | awk -F '#' '{for(i=1;i<=NF;i++){print i" "$i}}'
		echo "-----------------------------------------------"
		echo -e " 0 Back to previous menu"
		read -p "Enter numbers (multiple separated by space) > " char
		case "$char" in
		0) ;;
		*)
			for num in $char;do
				rule_group_set=$(echo $proxy_group|cut -d'#' -f$num)
				rule_group_add="${rule_group_add}#${rule_group_set}"
			done
			if [ -n "$rule_group_add" ];then
				echo "- {$proxy_state_set}$rule_group_add" >> "$YAMLSDIR"/proxies.yaml
				echo "-----------------------------------------------"
				echo -e "\033[32mAdded successfully!\033[0m"
				unset rule_group_add
			else
				errornum
			fi
		;;
		esac
	}
	echo "-----------------------------------------------"
	echo -e "\033[33mYou can quickly manage custom nodes here\033[0m"
	echo -e "\033[36mFor batch operations, manually edit: $YAMLSDIR/proxies.yaml\033[0m"
	echo "-----------------------------------------------"
	echo -e " 1 Add custom node"
	echo -e " 2 Manage custom nodes"
	echo -e " 3 Clear custom nodes"
	echo -e " 4 Configure node bypass:	\033[36m$proxies_bypass\033[0m"
	echo -e " 0 Back to previous menu"
	read -p "Please enter the corresponding number > " num
	case "$num" in
	0)
	;;
	1)
		proxy_type="DOMAIN-SUFFIX DOMAIN-KEYWORD IP-CIDR SRC-IP-CIDR DST-PORT SRC-PORT GEOIP GEOSITE IP-CIDR6 DOMAIN MATCH"
		proxy_group="$(cat "$YAMLSDIR"/proxy-groups.yaml "$YAMLSDIR"/config.yaml 2>/dev/null | sed "/#Custom Policy Group Start/,/#Custom Policy Group End/d" | grep -Ev '^#' | grep -o '\- name:.*' | sed 's/#.*//' | sed 's/- name: /#/g' | tr -d '\n' | sed 's/#//')"
		set_proxy_type
		setproxies
	;;
	2)
		echo "-----------------------------------------------"
		sed -i '/^ *$/d' "$YAMLSDIR"/proxies.yaml 2>/dev/null
		if [ -s "$YAMLSDIR"/proxies.yaml ];then
			echo -e "Current custom nodes added:"
			cat "$YAMLSDIR"/proxies.yaml | grep -Ev '^#' | awk -F '[,,}]' '{print NR, $1, $NF}' | sed 's/- {//g'
			echo "-----------------------------------------------"
			echo -e "\033[33mEnter the node number to remove it\033[0m"
			read -p "Please enter corresponding number > " num
			if [ $num -le $(cat "$YAMLSDIR"/proxies.yaml | grep -Ev '^#' | wc -l) ];then
				sed -i "$num{/^\s*[^#]/d}" "$YAMLSDIR"/proxies.yaml
			else
				errornum
			fi
		else
			echo -e "Please add custom nodes first!"
			sleep 1
		fi
		setproxies
	;;
	3)
		read -p "Confirm clearing all custom nodes? (1/0) > " res
		[ "$res" = "1" ] && sed -i '/^\s*[^#]/d' "$YAMLSDIR"/proxies.yaml 2>/dev/null
		setproxies
	;;
	4)
		echo "-----------------------------------------------"
		if [ "$proxies_bypass" = "OFF" ];then
			echo -e "\033[33mThis feature automatically sets the node domain or IP in current config to direct rules to prevent double traffic!\033[0m"
			echo -e "\033[33mEnsure downstream devices use the same nodes as ShellCrash, otherwise it won't work!\033[0m"
			read -p "Enable node bypass? (1/0) > " res
			[ "$res" = "1" ] && proxies_bypass=ON
		else
			proxies_bypass=OFF
		fi
		setconfig proxies_bypass $proxies_bypass
		sleep 1
		setrules
	;;
	*)
		errornum
	;;
	esac
}
gen_clash_providers(){ # Generate Clash providers config
	gen_clash_providers_txt(){
		if [ -n "$(echo $2|grep -E '^./')" ];then
			local type=file
			local path=$2
			local download_url=
		else
			local type=http
			local path="./providers/${1}.yaml"
			local download_url=$2
		fi
		cat >> $TMPDIR/providers/providers.yaml <<EOF
  ${1}:
    type: $type
    url: "$download_url"
    path: "$path"
    interval: 43200
    health-check:
      enable: true
      lazy: true
      url: "https://www.gstatic.com/generate_204"
      interval: 600
EOF
		[ "$crashcore" = 'meta' ] && {
		[ "$skip_cert" != "OFF" ] && skip_cert_verify='skip-cert-verify: true'
		cat >> $TMPDIR/providers/providers.yaml <<EOF
    override:
      udp: true
      $skip_cert_verify
EOF
		}
	}
	if [ -z "$(grep "provider_temp_${coretype}" "$CRASHDIR"/configs/ShellCrash.cfg)" ];then
		provider_temp_file="$TMPDIR/$(sed -n "1 p" "$CRASHDIR"/configs/${coretype}_providers.list | awk '{print $2}')"
	else
		provider_temp_file=$(grep "provider_temp_${coretype}" "$CRASHDIR"/configs/ShellCrash.cfg | awk -F '=' '{print $2}')
	fi
	echo "-----------------------------------------------"
	if [ -s "$provider_temp_file" ];then
		ln -sf "$provider_temp_file" "$TMPDIR"/provider_temp_file
	else
		echo -e "\033[33mFetching online template!\033[0m"
		get_bin "$TMPDIR"/provider_temp_file "rules/${coretype}_providers/$provider_temp_file"
		[ -z "$(grep -o 'rules' "$TMPDIR"/provider_temp_file)" ] && {
			echo -e "\033[31mDownload failed, please try changing the installation source!\033[0m"
			. "$CRASHDIR"/menus/9_upgrade.sh && setserver
			setproviders
		}
	fi
	# Generate proxy_providers module
	mkdir -p "$TMPDIR"/providers
	# Pre-create files and write headers
	echo 'proxy-providers:' > "$TMPDIR"/providers/providers.yaml
	# Cut template file
	sed -n '/^proxy-groups:/,/^[a-z]/ { /^rule/d; p; }' "$TMPDIR"/provider_temp_file > "$TMPDIR"/providers/proxy-groups.yaml
	sed -n '/^rule/,$p' "$TMPDIR"/provider_temp_file > "$TMPDIR"/providers/rules.yaml
	rm -rf "$TMPDIR"/provider_temp_file
	# Generate providers module
	if [ -n "$2" ];then
		gen_clash_providers_txt $1 $2
		providers_tags=$1
		echo '  - {name: '${1}', type: url-test, tolerance: 100, lazy: true, use: ['${1}']}' >> "$TMPDIR"/providers/proxy-groups.yaml
	else
		providers_tags=''
		while read line;do
			tag=$(echo $line | awk '{print $1}')
			url=$(echo $line | awk '{print $2}')
			providers_tags=$(echo "$providers_tags, $tag" | sed 's/^, //')
			gen_clash_providers_txt $tag $url
			echo '  - {name: '${tag}', type: url-test, tolerance: 100, lazy: true, use: ['${tag}']}' >> "$TMPDIR"/providers/proxy-groups.yaml
		done < "$CRASHDIR"/configs/providers.cfg
	fi
	# Decorate and merge template files
	sed -i "s/{providers_tags}/$providers_tags/g" "$TMPDIR"/providers/proxy-groups.yaml
	cut -c 1- "$TMPDIR"/providers/providers.yaml "$TMPDIR"/providers/proxy-groups.yaml "$TMPDIR"/providers/rules.yaml > "$TMPDIR"/config.yaml
	rm -rf "$TMPDIR"/providers
	# Call kernel test
	. "$CRASHDIR"/libs/core_tools.sh && core_find && "$TMPDIR"/CrashCore -t -d "$BINDIR" -f "$TMPDIR"/config.yaml
	if [ "$?" = 0 ];then
		echo -e "\033[32mConfig file generated successfully!\033[0m"
		mkdir -p "$CRASHDIR"/yamls
		mv -f "$TMPDIR"/config.yaml "$CRASHDIR"/yamls/config.yaml
		read -p "Start/Restart service now? (1/0) > " res
		[ "$res" = 1 ] && {
			start_core && cronset 'Update Subscription'
			exit
		}
	else
		rm -rf "$TMPDIR"/CrashCore
		rm -rf "$TMPDIR"/config.yaml
		echo -e "\033[31mError generating config file, please check your input!\033[0m"
	fi
}
gen_singbox_providers(){ # Generate Singbox providers config
	gen_singbox_providers_txt(){
		if [ -n "$(echo $2|grep -E '^./')" ];then
			cat >> "$TMPDIR"/providers/providers.json <<EOF
	{
      "tag": "${1}",
      "type": "local",
	  "path": "${2}",
EOF
		else
			cat >> "$TMPDIR"/providers/providers.json <<EOF
	{
      "tag": "${1}",
      "type": "remote",
      "url": "${2}",
      "path": "./providers/${1}.yaml",
      "user_agent": "clash.meta;mihomo",
      "update_interval": "12h",
EOF
		fi
		# Common part generation
		[ "$skip_cert" != "OFF" ] && override_tls='true' || override_tls='false'
		cat >> "$TMPDIR"/providers/providers.json <<EOF
      "health_check": {
        "enabled": true,
        "url": "https://www.gstatic.com/generate_204",
        "interval": "10m",
        "timeout": "3s"
      },
	  "override_tls": {
		"enabled": true,
		"insecure": $override_tls
	  }
	},
EOF
	}
	if [ -z "$(grep "provider_temp_${coretype}" "$CRASHDIR"/configs/ShellCrash.cfg)" ];then
		provider_temp_file="$TMPDIR/$(sed -n "1 p" "$CRASHDIR"/configs/${coretype}_providers.list | awk '{print $2}')"
	else
		provider_temp_file=$(grep "provider_temp_${coretype}" "$CRASHDIR"/configs/ShellCrash.cfg | awk -F '=' '{print $2}')
	fi
	echo "-----------------------------------------------"
	if [ -s "$provider_temp_file" ];then
		ln -sf "$provider_temp_file" "$TMPDIR"/provider_temp_file
	else
		echo -e "\033[33mFetching online template!\033[0m"
		get_bin "$TMPDIR"/provider_temp_file "rules/${coretype}_providers/$provider_temp_file"
		[ -z "$(grep -o 'route' "$TMPDIR"/provider_temp_file)" ] && {
			echo -e "\033[31mDownload failed, please try changing the installation source!\033[0m"
			. "$CRASHDIR"/menus/9_upgrade.sh && setserver
			setproviders
		}
	fi
	# Generate outbound_providers module
	mkdir -p "$TMPDIR"/providers
	# Pre-create files and write headers
	cat > "$TMPDIR"/providers/providers.json <<EOF
{
  "providers": [
EOF
	cat > "$TMPDIR"/providers/outbounds_add.json <<EOF
{
  "outbounds": [
EOF
	# Special handling when specifying single node
	if [ -n "$2" ];then
		gen_singbox_providers_txt $1 $2
		providers_tags=\"$1\"
		echo '{ "tag": "'${1}'", "type": "urltest", "tolerance": 100, "providers": ["'${1}'"], "include": ".*" },' >> "$TMPDIR"/providers/outbounds_add.json
	else
		providers_tags=''
		while read line;do
			tag=$(echo $line | awk '{print $1}')
			url=$(echo $line | awk '{print $2}')
			providers_tags=$(echo "$providers_tags, \"$tag\"" | sed 's/^, //')
			gen_singbox_providers_txt $tag $url
			echo '{ "tag": "'${tag}'", "type": "urltest", "tolerance": 100, "providers": ["'${tag}'"], "include": ".*" },' >> "$TMPDIR"/providers/outbounds_add.json
		done < "$CRASHDIR"/configs/providers.cfg
	fi
	# Fix file format
	sed -i '$s/},/}]}/' "$TMPDIR"/providers/outbounds_add.json
	sed -i '$s/},/}]}/' "$TMPDIR"/providers/providers.json
	# Use template to generate outbounds and rules modules
	cat "$TMPDIR"/provider_temp_file | sed "s/{providers_tags}/$providers_tags/g" > "$TMPDIR"/providers/outbounds.json
	rm -rf "$TMPDIR"/provider_temp_file
	# Call kernel test
	. "$CRASHDIR"/libs/core_tools.sh && core_find && "$TMPDIR"/CrashCore merge "$TMPDIR"/config.json -C "$TMPDIR"/providers
	if [ "$?" = 0 ];then
		echo -e "\033[32mConfig file generated successfully! If startup times out, manually install Singbox-srs common packages in updates!\033[0m"
		mkdir -p "$CRASHDIR"/jsons
		mv -f "$TMPDIR"/config.json "$CRASHDIR"/jsons/config.json
		rm -rf "$TMPDIR"/providers
		read -p "Start/Restart service now? (1/0) > " res
		[ "$res" = 1 ] && {
			start_core && cronset 'Update Subscription'
			exit
		}
	else
		echo -e "\033[31mError generating config file, please check your input!\033[0m"
		rm -rf "$TMPDIR"/CrashCore
		rm -rf "$TMPDIR"/providers
	fi
}
setproviders(){ # Manage custom providers
	. "$CRASHDIR"/libs/set_cron.sh
	. "$CRASHDIR"/libs/web_get_bin.sh 
	# Get template name
	if [ -z "$(grep "provider_temp_${coretype}" "$CRASHDIR"/configs/ShellCrash.cfg)" ];then
		provider_temp_des=$(sed -n "1 p" "$CRASHDIR"/configs/${coretype}_providers.list | awk '{print $1}')
	else
		provider_temp_file=$(grep "provider_temp_${coretype}" "$CRASHDIR"/configs/ShellCrash.cfg | awk -F '=' '{print $2}')
		provider_temp_des=$(grep "$provider_temp_file" "$CRASHDIR"/configs/${coretype}_providers.list | awk '{print $1}')
		[ -z "$provider_temp_des" ] && provider_temp_des=$provider_temp_file
	fi
	echo "-----------------------------------------------"
	echo -e "\033[33mYou can quickly manage and generate custom providers here\033[0m"
	echo -e "\033[33mSupports online and local Yaml format config imports\033[0m"
	[ -s "$CRASHDIR"/configs/providers.cfg ] && {
		echo "-----------------------------------------------"
		echo -e "\033[36mEnter number to manage providers\033[0m"
		cat "$CRASHDIR"/configs/providers.cfg | awk -F "#" '{print " "NR" "$1" "$2}'
	}
	echo -e " d \033[31mClear\033[0m providers list"
	echo -e " e \033[33mClean\033[0m providers directory files"
	echo "-----------------------------------------------"
	echo -e "\033[36mFollow sequence a-b-c to complete configuration generation\033[0m"
	echo -e " a \033[36mAdd\033[0m provider/node"
	echo -e " b Select \033[33mrule template\033[0m     \033[32m$provider_temp_des\033[0m"
	echo -e " c \033[32mGenerate\033[0m config file based on providers"
	echo "-----------------------------------------------"
	echo -e " 0 Back to previous menu"
	read -p "Enter letter or number > " num
	case "$num" in
	0)
	;;
	[1-9]|[1-9][0-9])
		provider_name=$(sed -n "$num p" "$CRASHDIR"/configs/providers.cfg | awk '{print $1}')
		provider_url=$(sed -n "$num p" "$CRASHDIR"/configs/providers.cfg | awk '{print $2}')
		if [ -z "$provider_name" ];then
			errornum
		else
			echo "-----------------------------------------------"
			echo -e " 1 Modify name: \033[36m$provider_name\033[0m"
			echo -e " 2 Modify link/path: \033[32m$provider_url\033[0m"
			echo -e " 3 Generate config file \033[33mcontaining ONLY this link\033[0m"
			echo -e " 4 \033[31mRemove this link\033[0m"
			echo "-----------------------------------------------"
			echo -e " 0 Back to previous menu"
			read -p "Select operation > " num
			case "$num" in
			0)
			;;
			1)
				read -p "Enter name or code (no duplicates, no pure numbers)  > " name
				if [ -n "$name" ] && [ -z "$(echo "$name" | grep -E '^[0-9]+$')" ] && ! grep -q "$name" "$CRASHDIR"/configs/providers.cfg;then
					sed -i "s|$provider_name $provider_url|$name $provider_url|" "$CRASHDIR"/configs/providers.cfg
				else
					echo -e "\033[31mInput error, please re-enter!\033[0m"
				fi
			;;
			2)
				read -p "Enter link address or local relative path > " link
				if [ -n "$(echo $link | grep -E '.*\..*|^\./')" ] && [ -z "$(grep "$link" "$CRASHDIR"/configs/providers.cfg)" ];then
					link=$(echo $link | sed 's/\&/\\\&/g') # Escape special characters
					sed -i "s|$provider_name $provider_url|$provider_name $link|" "$CRASHDIR"/configs/providers.cfg
				else
					echo -e "\033[31mInput error, please re-enter!\033[0m"
				fi
			;;
			3)
				gen_${coretype}_providers $provider_name $provider_url
			;;
			4)
				sed -i "/^$provider_name /d" "$CRASHDIR"/configs/providers.cfg
			;;
			*)
				errornum
			;;
			esac
			sleep 1
		fi
		setproviders
	;;
	a)
		echo "-----------------------------------------------"
		echo -e "Supports online \033[32mClash subscription URLs\033[0m or \033[32mlocal Clash config files\033[0m"
		echo -e "Place local files in \033[32m$CRASHDIR\033[0m and enter relative path like 【\033[32m./providers/test.yaml\033[0m】"
		echo "-----------------------------------------------"
		read -p "Enter link URL or local relative path > " link
		link=$(echo $link | sed 's/ //g') # Remove spaces
		[ -n "$(echo $link | grep -E '.*\..*|^\./')" ] && {
			read -p "Enter name or code (no duplicates, no pure numbers) > " name
			name=$(echo $name | sed 's/ //g')
			[ -n "$name" ] && [ -z "$(echo "$name" | grep -E '^[0-9]+$')" ] && ! grep -q "$name" "$CRASHDIR"/configs/providers.cfg && {
				echo "-----------------------------------------------"
				echo -e "Name: \033[36m$name\033[0m"
				echo -e "Link/Path: \033[32m$link\033[0m"
				read -p "Confirm add? (1/0) > " res
					[ "$res" = 1 ] && {
						echo "$name $link" >> "$CRASHDIR"/configs/providers.cfg
						echo -e "\033[32mProvider added!\033[0m"
					}
			}
		}
		[ "$?" != 0 ] && echo -e "\033[31mInput error, operation cancelled!\033[0m"
		sleep 1
		setproviders
	;;
	c)
		echo "-----------------------------------------------"
		if [ -s "$CRASHDIR"/configs/providers.cfg ];then
			echo -e "\033[33mProvider config files for Singbox and Mihomo cores are not interchangeable!\033[0m"
			echo "-----------------------------------------------"
			read -p "Confirm generating ${coretype} config file? (1/0) > " res
			[ "$res" = "1" ] && {
				gen_${coretype}_providers
			}
		else
			echo -e "\033[31mNo links or local files added yet, please add them first!\033[0m"
			sleep 1
		fi
		setproviders
	;;
	b)
		echo "-----------------------------------------------"
		echo -e "Current rule template: \033[32m$provider_temp_des\033[0m"
		echo -e "\033[33mPlease select an online template:\033[0m"
		echo "-----------------------------------------------"
		cat "$CRASHDIR"/configs/${coretype}_providers.list | awk '{print " "NR" "$1}'
		echo "-----------------------------------------------"
		echo -e " a Use \033[36mlocal template\033[0m"
		echo "-----------------------------------------------"
		read -p "Enter letter or number > " num
		case "$num" in
		0)
		;;
		a)
			read -p "Enter template absolute path > " dir
			if [ -s $dir ];then
				provider_temp_file=$dir
				setconfig provider_temp_${coretype} $provider_temp_file
				echo -e "\033[32mSetup successful!\033[0m"
			else
				echo -e "\033[31mInput error, template file not found!\033[0m"
			fi
			sleep 1
		;;
		*)
			provider_temp_file=$(sed -n "$num p" "$CRASHDIR"/configs/${coretype}_providers.list 2>/dev/null | awk '{print $2}')
			if [ -z "$provider_temp_file" ];then
				errornum
			else
				setconfig provider_temp_${coretype} $provider_temp_file
			fi
		;;
		esac
		setproviders
	;;
	d)
		read -p "Confirm clearing all links? (1/0) > " res
		[ "$res" = "1" ] && rm -rf "$CRASHDIR"/configs/providers.cfg
		setproviders
	;;
	e)
		echo -e "\033[33mThis will clear all content in the $CRASHDIR/providers directory\033[0m"
		read -p "Continue? (1/0) > " res
		[ "$res" = "1" ] && rm -rf "$CRASHDIR"/providers
		setproviders
	;;
	*)
		errornum
	;;
	esac
}

set_clash_adv(){ # Custom Clash advanced rules
		[ ! -f "$YAMLSDIR"/user.yaml ] && cat > "$YAMLSDIR"/user.yaml <<EOF
# Used for custom settings (Reference: https://lancellc.gitbook.io/clash/clash-config-file/general or https://docs.metacubex.one/function/general)
# Port settings should be modified in the script, otherwise they won't load
#port: 7890
EOF
		[ ! -f "$YAMLSDIR"/others.yaml ] && cat > "$YAMLSDIR"/others.yaml <<EOF
# Used for custom anchors, inbounds, proxy-providers, sub-rules, rule-set, script, etc.
# Reference: https://github.com/MetaCubeX/Clash.Meta/blob/Meta/docs/config.yaml
# Content here will be added between "proxy-group:" and "rules:" sections.
# Example:
#proxy-providers:
#rule-providers:
#sub-rules:
#tunnels:
#script:
#listeners:
EOF
		echo "-----------------------------------------------"
		echo -e "\033[32mCreated custom settings file: $YAMLSDIR/user.yaml !\033[0m"
		echo -e "\033[33mCan be used for custom DNS and other features\033[0m"
		echo "-----------------------------------------------"
		echo -e "\033[32mCreated custom function file: $YAMLSDIR/others.yaml !\033[0m"
		echo -e "\033[33mCan be used for custom anchors, inbounds, rule-sets, etc.\033[0m"
		echo "-----------------------------------------------"
		echo -e "On Windows, please\nuse \033[33mWinSCP software\033[0m to edit!\033[0m"
		echo -e "On MacOS, please\nuse \033[33mSecureFX software\033[0m to edit!\033[0m"
		echo -e "On Local Linux,\nuse \033[33mvim\033[0m to edit (avoid if router doesn't display Chinese)!\033[0m"
}
set_singbox_adv(){ # Custom Singbox config
		echo "-----------------------------------------------"
		echo -e "Modules that support overriding script settings:\033[0m"
		echo -e "\033[36mlog dns ntp certificate experimental\033[0m"
		echo -e "Modules that support merging with built-in functions (no conflicts):\033[0m"
		echo -e "\033[36mendpoints inbounds outbounds providers route services\033[0m"
		echo -e "Place corresponding JSON files in \033[33m$JSONSDIR\033[0m to auto-load on start"
		echo "-----------------------------------------------"
		echo -e "Refer to config tutorial before use: \033[32;4m https://juewuy.github.io/nWTjEpkSK \033[0m"
}

# Config override
override() {
    while true; do
        [ -z "$rule_link" ] && rule_link=1
        [ -z "$server_link" ] && server_link=1
        echo "-----------------------------------------------"
        echo -e "\033[30;47m Welcome to Config File Override! \033[0m"
        echo "-----------------------------------------------"
        echo -e " 1 Custom \033[32mPorts and Secret Key\033[0m"
        echo -e " 2 Manage \033[36mCustom Rules\033[0m"
        echo "$crashcore" | grep -q 'singbox' || {
            echo -e " 3 Manage \033[33mCustom Nodes\033[0m"
            echo -e " 4 Manage \033[36mCustom Policy Groups\033[0m"
        }
        echo -e " 5 \033[32mCustom\033[0m Advanced Features"
        [ "$disoverride" != 1 ] && echo -e " 9 \033[33mDisable\033[0m Config Override"
        echo "-----------------------------------------------"
        [ "$inuserguide" = 1 ] || echo -e " 0 Back to previous menu"
        read -p "Please enter the corresponding number > " num
        case "$num" in
        "" | 0)
            break
            ;;
        1)
            if [ -n "$(pidof CrashCore)" ]; then
                echo "-----------------------------------------------"
                echo -e "\033[33mService is running, must stop it first!\033[0m"
                read -p "Stop service? (1/0) > " res
                if [ "$res" = "1" ]; then
                    "$CRASHDIR"/start.sh stop
                    setport
                fi
            else
                setport
            fi
            ;;
        2)
            setrules
            ;;
        3)
            setproxies
            ;;
        4)
            setgroups
            ;;
        5)
            echo "$crashcore" | grep -q 'singbox' && set_singbox_adv || set_clash_adv
            sleep 3
            ;;
        9)
            echo "-----------------------------------------------"
            echo -e "\033[33mThis feature may cause serious issues! Most script features will be disabled!!!\033[0m"
            echo -e "Do NOT enable unless you fully understand $crashcore mechanism!\033[0m"
            echo -e "\033[33mProceeding means you handle any issues yourself; no support will be provided!\033[0m"
            echo "-----------------------------------------------"
            sleep 2
            read -p "I confirm I can solve issues myself [1/0] > " res
            [ "$res" = '1' ] && {
                disoverride=1
                setconfig disoverride $disoverride
                echo "-----------------------------------------------"
                echo -e "\033[32mSetup successful!\033[0m"
            }
            ;;
        *)
            errornum
            sleep 1
            break
            ;;
        esac
    done
}

gen_link_config(){ # Select online rules
	echo "-----------------------------------------------"
	echo Current rule used: $(grep -aE '^5' "$CRASHDIR"/configs/servers.list | sed -n ""$rule_link"p" | awk '{print $2}')
	grep -aE '^5' "$CRASHDIR"/configs/servers.list | awk '{print " "NR"	"$2$4}'
	echo "-----------------------------------------------"
	echo 0 Back to previous menu
	read -p "Enter corresponding number > " num
	totalnum=$(grep -acE '^5' "$CRASHDIR"/configs/servers.list )
	if [ -z "$num" ] || [ "$num" -gt "$totalnum" ];then
		errornum
	elif [ "$num" = 0 ];then
		echo
	elif [ "$num" -le "$totalnum" ];then
		# Write flag value to config
		rule_link=$num
		setconfig rule_link $rule_link
		echo "-----------------------------------------------"
		echo -e "\033[32mSetup successful! Returning to menu\033[0m"
	fi
}
gen_link_server(){ # Select online server
	echo "-----------------------------------------------"
	echo -e "\033[36mThe following are third-party servers; use at your own risk!\033[0m"
	echo -e "\033[32mThanks to the selfless contribution of these authors!!!\033[0m"
	echo Current backend used: $(grep -aE '^3|^4' "$CRASHDIR"/configs/servers.list | sed -n ""$server_link"p" | awk '{print $3}')
	grep -aE '^3|^4' "$CRASHDIR"/configs/servers.list | awk '{print " "NR"	"$3"	"$2}'
	echo "-----------------------------------------------"
	echo 0 Back to previous menu
	read -p "Enter corresponding number > " num
	totalnum=$(grep -acE '^3|^4' "$CRASHDIR"/configs/servers.list )
	if [ -z "$num" ] || [ "$num" -gt "$totalnum" ];then
		errornum
	elif [ "$num" = 0 ];then
		echo
	elif [ "$num" -le "$totalnum" ];then
		# Write flag value to config
		server_link=$num
		setconfig server_link $server_link
		echo "-----------------------------------------------"
		echo -e "\033[32mSetup successful! Returning to menu\033[0m"
	fi
}
gen_link_flt(){ # Online node filtering
	[ -z "$exclude" ] && exclude="Not Set"
	echo "-----------------------------------------------"
	echo -e "\033[33mCurrent filter keywords: \033[47;30m$exclude\033[0m"
	echo "-----------------------------------------------"
	echo -e "\033[33mNodes matching these keywords will be [Blocked] during import!!!\033[0m"
	echo -e "Multiple keywords can be separated by \033[30;47m | \033[0m"
	echo -e "\033[32mSupports Regex\033[0m, use \033[30;47m + \033[0m for spaces"
	echo "-----------------------------------------------"
	echo -e " 000   \033[31mDelete\033[0m keywords"
	echo -e " Enter  Cancel and return to menu"
	echo "-----------------------------------------------"
	read -p "Enter keywords > " exclude
	if [ "$exclude" = '000' ]; then
		echo "-----------------------------------------------"
		exclude=''
		echo -e "\033[31m Node filter keywords deleted!!!\033[0m"
	fi
	setconfig exclude "'$exclude'"
}
gen_link_ele(){ # Online node selection
	[ -z "$include" ] && include="Not Set"
	echo "-----------------------------------------------"
	echo -e "\033[33mCurrent selection keywords: \033[47;30m$include\033[0m"
	echo "-----------------------------------------------"
	echo -e "\033[33mONLY nodes matching these keywords will be [Imported]!!!\033[0m"
	echo -e "Multiple keywords can be separated by \033[30;47m | \033[0m"
	echo -e "\033[32mSupports Regex\033[0m, use \033[30;47m + \033[0m for spaces"
	echo "-----------------------------------------------"
	echo -e " 000   \033[31mDelete\033[0m keywords"
	echo -e " Enter  Cancel and return to menu"
	echo "-----------------------------------------------"
	read -p "Enter keywords > " include
	if [ "$include" = '000' ]; then
		echo "-----------------------------------------------"
		include=''
		echo -e "\033[31m Node matching keywords deleted!!!\033[0m"
	fi
	setconfig include "'$include'"
}
jump_core_config(){ # Call tool download
	. "$CRASHDIR"/starts/core_config.sh && get_core_config
	if [ "$?" = 0 ];then
		if [ "$inuserguide" != 1 ];then
			read -p "Start service to apply config? (1/0) > " res
			[ "$res" = 1 ] && start_core || main_menu
			exit;
		fi
	fi
}
gen_core_config_link(){ # Online generation tool
	echo "-----------------------------------------------"
	echo -e "\033[30;47m Welcome to Online Config Generation! \033[0m"
	echo "-----------------------------------------------"
	# Set input loop
	i=1
	while [ $i -le 99 ]
	do
		echo "-----------------------------------------------"
		echo -e "\033[33mThis feature relies on third-party subconverter services; the script itself provides no proxy services!\033[0m"
		echo -e "\033[31mUsing this script for illegal activities is strictly prohibited; consequences are your own!\033[0m"
		echo "-----------------------------------------------"
		echo -e "Supports batch (<=99) import of subscription/share links"
		echo "-----------------------------------------------"
		echo -e " 1 \033[36mStart generating config\033[0m (Original will be backed up)"
		echo -e " 2 Set \033[31mnode filter\033[0m keywords \033[47;30m$exclude\033[0m"
		echo -e " 3 Set \033[32mnode selection\033[0m keywords \033[47;30m$include\033[0m"
		echo -e " 4 Select online \033[33mconfig rule template\033[0m"
		echo -e " 5 Select online generation server\033[0m"
		echo -e " 0 \033[31mCancel input and return to menu\033[0m"
		echo "-----------------------------------------------"
		read -p "Enter link #${i} or select option > " link
		link=$(echo $link | sed 's/\&/%26/g')   # Handle delimiters
		test=$(echo $link | grep "://")
		link=`echo ${link/\#*/''}`   # Remove comments in link
		link=`echo ${link/\ \(*\)/''}`   # Remove hyperlink garbage
		link=`echo ${link/*\&url\=/""}`   # Restore single link from full URL
		link=`echo ${link/\&config\=*/""}`   # Restore single link from full URL

		if [ -n "$test" ];then
			if [ -z "$Url_link" ];then
				Url_link="$link"
			else
				Url_link="$Url_link"\|"$link"
			fi
			i=$((i+1))

		elif [ "$link" = '1' ]; then
			if [ -n "$Url_link" ];then
				i=100
				# Write links to config
				Url="$Url_link"
				Https=''
				setconfig Https
				setconfig Url "'$Url'"
				# Fetch online yaml
				jump_core_config
			else
				echo "-----------------------------------------------"
				echo -e "\033[31mPlease enter a subscription or share link first!\033[0m"
				sleep 1
			fi

		elif [ "$link" = '2' ]; then
			gen_link_flt

		elif [ "$link" = '3' ]; then
			gen_link_ele

		elif [ "$link" = '4' ]; then
			gen_link_config

		elif [ "$link" = '5' ]; then
			gen_link_server

		elif [ "$link" = 0 ];then
			Url_link=""
			i=100

		else
			echo "-----------------------------------------------"
			echo -e "\033[31mPlease enter a valid link or number!\033[0m"
			sleep 1
		fi
	done
}
set_core_config_link(){ # Direct import config
	echo "-----------------------------------------------"
	echo -e "\033[32mONLY for importing complete config links!!!\033[0m"
	echo "-----------------------------------------------"
	echo -e "Note: \033[31mIncompatible with 'Skip Cert Verification'. Old devices\nmay show x509 errors and fail to connect.\033[0m"
	echo -e "Can also be used with online conversion sites or self-built SubStore."
	echo "$crashcore" | grep -q 'singbox' && echo -e "Singbox recommended converter: \033[32;4mhttps://subv.jwsc.eu.org/\033[0m"
	echo "-----------------------------------------------"
	echo -e "\033[33m0 Back to previous menu\033[0m"
	echo "-----------------------------------------------"
	read -p "Please enter full link > " link
	test=$(echo $link | grep -iE "tp.*://" )
	link=`echo ${link/\ \(*\)/''}`   # Remove hyperlink garbage
	link=`echo ${link//\&/\\\&}`   # Handle delimiters
	if [ -n "$link" -a -n "$test" ];then
		echo "-----------------------------------------------"
		echo -e Please check if input link is correct:
		echo -e "\033[4;32m$link\033[0m"
		read -p "Confirm import? Original config will be backed up! [1/0] > " res
			if [ "$res" = '1' ]; then
				# Write links to config
				Url=''
				Https="$link"
				setconfig Https "'$Https'"
				setconfig Url
				# Fetch online yaml
				jump_core_config
			else
				set_core_config_link
			fi
	elif [ "$link" = 0 ];then
		i=
	else
		echo "-----------------------------------------------"
		echo -e "\033[31mPlease enter a correct config link address!!!\033[0m"
		echo -e "\033[33mSupports http, https, ftp, and ftps! \033[0m"
		sleep 1
		set_core_config_link
	fi
}

# Config Management Main Interface
set_core_config(){
	[ -z "$rule_link" ] && rule_link=1
	[ -z "$server_link" ] && server_link=1
	echo "$crashcore" | grep -q 'singbox' && config_path="$JSONSDIR"/config.json || config_path="$YAMLSDIR"/config.yaml
	echo "-----------------------------------------------"
	echo -e "\033[30;47m ShellCrash Config Management \033[0m"
	echo "-----------------------------------------------"
	echo -e " 1 Online \033[32mGenerate Config\033[0m (Subconverter)"
	if [ -f "$CRASHDIR"/v2b_api.sh ];then
		echo -e " 2 Login to \033[33mGet Subscription (Recommended!)\033[0m"
	else
		echo -e " 2 Online \033[33mGet Config File\033[0m (Subscription Provider)"
	fi
	echo -e " 3 Local \033[32mGenerate Config\033[0m (Kernel Providers, Recommended!)"
	echo -e " 4 Local \033[33mUpload Complete Config\033[0m"
	echo -e " 5 Set \033[36mAuto Update\033[0m"
	echo -e " 6 \033[32mCustomize\033[0m Config File"
	echo -e " 7 \033[33mUpdate\033[0m Config File"
	echo -e " 8 \033[36mRestore\033[0m Config File"
	echo -e " 9 Custom Browser UA  \033[32m$user_agent\033[0m"
	echo "-----------------------------------------------"
	[ "$inuserguide" = 1 ] || echo -e " 0 Back to previous menu"
	read -p "Please enter the corresponding number > " num
	case "$num" in
	0)
	;;
	1)
		if [ -n "$Url" ];then
			echo "-----------------------------------------------"
			echo -e "\033[33mRecorded link content detected: \033[0m"
			echo -e "\033[4;32m$Url\033[0m"
			echo "-----------------------------------------------"
			read -p "Clear links/Append import? [1/0] > " res
			if [ "$res" = '1' ]; then
				Url_link=""
				echo "-----------------------------------------------"
				echo -e "\033[31mLinks cleared!\033[0m"
			else
				Url_link=$Url
			fi
		fi
		gen_core_config_link
		set_core_config
	;;
	2)
		if [ -f "$CRASHDIR"/v2b_api.sh ];then
			. "$CRASHDIR"/v2b_api.sh
			set_core_config
		else
			set_core_config_link
		fi
		set_core_config
	;;
	3)
		if [ "$crashcore" = meta -o "$crashcore" = clashpre ];then
			coretype=clash
			setproviders
		elif [ "$crashcore" = singboxr ];then
			coretype=singbox
			setproviders
		else
			echo -e "\033[33mSingbox official and Clash basic cores do not support this; change core first!\033[0m"
			sleep 1
			checkupdate && setcore
		fi
		set_core_config
	;;
	4)
		echo "-----------------------------------------------"
		echo -e "\033[33mUpload local config to /tmp and rename to config.yaml or config.json\033[0m"
		echo -e "\033[32mThen run this script again to see the import prompt!\033[0m"
		exit
	;;
	5)
		. "$CRASHDIR"/menus/5_task.sh && task_menu
		set_core_config
	;;
	6)
		checkcfg=$(cat $CFG_PATH)
		override
		if [ -n "$PID" ];then
			checkcfg_new=$(cat $CFG_PATH)
			[ "$checkcfg" != "$checkcfg_new" ] && checkrestart
		fi
		set_core_config
	;;
	7)
		if [ -z "$Url" -a -z "$Https" ];then
			echo "-----------------------------------------------"
			echo -e "\033[31mNo config file/subscription link found! Enter link first!\033[0m"
			sleep 1
			set_core_config
		else
			echo "-----------------------------------------------"
			echo -e "\033[33mCurrent recorded link: \033[0m"
			echo -e "\033[4;32m$Url$Https\033[0m"
			echo "-----------------------------------------------"
			read -p "Confirm update config? [1/0] > " res
			if [ "$res" = '1' ]; then
				jump_core_config
			else
				set_core_config
			fi
		fi
	;;
	8)
		if [ ! -f ${config_path}.bak ];then
			echo "-----------------------------------------------"
			echo -e "\033[31mNo config backup found!\033[0m"
			set_core_config
		else
			echo "-----------------------------------------------"
			echo -e Backup has "\033[32m`wc -l < ${config_path}.bak`\033[0m" lines, current has "\033[32m`wc -l < ${config_path}`\033[0m" lines
			read -p "Confirm restore? Action is irreversible! [1/0] > " res
			if [ "$res" = '1' ]; then
				mv ${config_path}.bak ${config_path}
				echo "----------------------------------------------"
				echo -e "\033[32mConfig restored! Please restart service manually!\033[0m"
				sleep 1
			else
				echo "-----------------------------------------------"
				echo -e "\033[31mOperation cancelled! Returning to menu!\033[0m"
				set_core_config
			fi
		fi
	;;
	9)
		echo "-----------------------------------------------"
		echo -e "\033[36mTry this if 6-1 or 6-2 fails to get the config correctly\033[0m"
		echo -e " 1 Use Auto UA"
		echo -e " 2 No UA"
		echo -e " 3 Use Custom UA: \033[32m$user_agent\033[0m"
		echo "-----------------------------------------------"
		read -p "Enter corresponding number > " num
		case "$num" in
		0)
			user_agent=''
		;;
		1)
			user_agent='auto'
		;;
		2)
			user_agent='none'
		;;
		3)
			read -p "Enter custom UA (No spaces or special symbols!) > " text
			[ -n "$text" ] && user_agent="$text"
		;;
		*)
			errornum
		;;
		esac
		[ "$num" -le 3 ] && setconfig user_agent "$user_agent"
		set_core_config
	;;
	*)
		errornum
	;;
	esac
}
