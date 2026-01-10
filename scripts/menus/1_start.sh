#!/bin/sh
# Copyright (C) Juewuy

[ -n "$__IS_MODULE_1_START_LOADED" ] && return
__IS_MODULE_1_START_LOADED=1

# Startup related
startover() {
    echo -ne "                                   \r"
    echo -e "\033[32mService started successfully!\033[0m"
    echo -e "Please use \033[4;36mhttp://$host$hostdir\033[0m to manage built-in rules"
    if [ "$redir_mod" = "Pure Mode" ]; then
        echo "-----------------------------------------------"
        echo -e "Other devices can connect using PAC: \033[4;32mhttp://$host:$db_port/ui/pac\033[0m"
        echo -e "Or use HTTP/SOCKS5 connection: IP{\033[36m$host\033[0m}Port{\033[36m$mix_port\033[0m}"
    fi
    return 0
}
start_core() {
    if echo "$crashcore" | grep -q 'singbox'; then
        core_config="$CRASHDIR"/jsons/config.json
    else
        core_config="$CRASHDIR"/yamls/config.yaml
    fi
    echo "-----------------------------------------------"
    if [ ! -s $core_config -a -s "$CRASHDIR"/configs/providers.cfg ]; then
        echo -e "\033[33mNo ${crashcore} config file found, trying to generate providers config!\033[0m"
        [ "$crashcore" = singboxr ] && coretype=singbox
        [ "$crashcore" = meta -o "$crashcore" = clashpre ] && coretype=clash
        . "$CRASHDIR"/menus/6_core_config.sh && gen_${coretype}_providers
    elif [ -s $core_config -o -n "$Url" -o -n "$Https" ]; then
        "$CRASHDIR"/start.sh start
        # Set loop detection to determine if the service started successfully
                . "$CRASHDIR"/libs/start_wait.sh
        [ -n "$test" -o -n "$(pidof CrashCore)" ] && {
                        # Start TG Bot
                        [ "$bot_tg_service" = ON ] && . "$CRASHDIR"/menus/bot_tg_service.sh && bot_tg_start
                        startover
                }
    else
        echo -e "\033[31mNo ${crashcore} config file found, please import a config file first!\033[0m"
        . "$CRASHDIR"/menus/6_core_config.sh && set_core_config
    fi
}
start_service() {
    if [ "$firewall_area" = 5 ]; then
        "$CRASHDIR"/start.sh start
        echo -e "\033[32mFirewall settings completed!\033[0m"
    else
        start_core
    fi
}
