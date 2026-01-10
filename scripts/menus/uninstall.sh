#!/bin/sh
# Copyright (C) Juewuy

# Uninstall
uninstall() {
    read -p "Confirm uninstall ShellCrash? (Warning: This operation is irreversible!)[1/0] > " res
    if [ "$res" = '1' ]; then
        # Stop services
        "$CRASHDIR"/start.sh stop 2>/dev/null
        "$CRASHDIR"/start.sh cronset "clash service" 2>/dev/null
        "$CRASHDIR"/start.sh cronset "subscription link" 2>/dev/null
        "$CRASHDIR"/start.sh cronset "ShellCrash initialization" 2>/dev/null
        "$CRASHDIR"/start.sh cronset "task.sh" 2>/dev/null
        # Remove installation directory
        if [ -n "$CRASHDIR" ] && [ "$CRASHDIR" != '/' ]; then
            read -p "Keep script configuration and subscription files? [1/0] > " res
            if [ "$res" = '1' ]; then
                mv -f "$CRASHDIR"/configs /tmp/ShellCrash/configs_bak
                mv -f "$CRASHDIR"/yamls /tmp/ShellCrash/yamls_bak
                mv -f "$CRASHDIR"/jsons /tmp/ShellCrash/jsons_bak
                rm -rf "$CRASHDIR"/*
                mv -f /tmp/ShellCrash/configs_bak "$CRASHDIR"/configs
                mv -f /tmp/ShellCrash/yamls_bak "$CRASHDIR"/yamls
                mv -f /tmp/ShellCrash/jsons_bak "$CRASHDIR"/jsons
            else
                rm -rf "$CRASHDIR"
            fi
        else
            echo -e "\033[31mEnvironment variable configuration error, please try to manually remove the installation directory!\033[0m"
            sleep 1
        fi
        # Remove other content      
        sed -i "/alias $my_alias=*/"d /etc/profile 2>/dev/null
        sed -i '/alias crash=*/'d /etc/profile 2>/dev/null
        sed -i '/export CRASHDIR=*/'d /etc/profile 2>/dev/null
        sed -i '/export crashdir=*/'d /etc/profile 2>/dev/null
        [ -w ~/.zshrc ] && {
            sed -i "/alias $my_alias=*/"d ~/.zshrc 2>/dev/null
            sed -i '/export CRASHDIR=*/'d ~/.zshrc 2>/dev/null
        }
        sed -i '/all_proxy/'d /etc/profile 2>/dev/null
        sed -i '/ALL_PROXY/'d /etc/profile 2>/dev/null
        sed -i "/Enable external SSH access/d" /etc/firewall.user 2>/dev/null
        sed -i '/ShellCrash initialization/'d /etc/storage/started_script.sh 2>/dev/null
        sed -i '/ShellCrash initialization/'d /jffs/.asusrouter 2>/dev/null
        [ "$BINDIR" != "$CRASHDIR" ] && rm -rf "$BINDIR"
        rm -rf /etc/init.d/shellcrash
        rm -rf /etc/systemd/system/shellcrash.service
        rm -rf /usr/lib/systemd/system/shellcrash.service
        rm -rf /www/clash
        rm -rf /tmp/ShellCrash
        rm -rf /usr/bin/crash
        sed -i '/0:7890/d' /etc/passwd 2>/dev/null
        userdel -r shellcrash 2>/dev/null
        nvram set script_usbmount="" 2>/dev/null
        nvram commit 2>/dev/null
        echo "-----------------------------------------------"
        echo -e "\033[36mShellCrash related files have been uninstalled! See you again!\033[0m"
        echo -e "\033[33mPlease manually close the current window to reset environment variables!\033[0m"
        echo "-----------------------------------------------"
        exit
    else
        echo -e "\033[31mOperation cancelled!\033[0m"
    fi
}
