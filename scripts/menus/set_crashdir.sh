#!/bin/sh
# Copyright (C) Juewuy

. /tmp/SC_tmp/libs/check_dir_avail.sh
[ -n "$(echo -e | grep e)" ] && echo=echo || echo='echo -e'

set_crashdir() {
    set_usb_dir() {
        echo -e "Please select the installation directory"
        du -hL /mnt | awk '{print " "NR" "$2"  "$1}'
        read -p "Enter the corresponding number > " num
        dir=$(du -hL /mnt | awk '{print $2}' | sed -n "$num"p)
        if [ -z "$dir" ]; then
            echo -e "\033[31mInput error! Please reset!\033[0m"
            set_usb_dir
        fi
    }
    set_asus_dir() {
        echo -e "Please select the USB drive directory"
        du -hL /tmp/mnt | awk -F/ 'NF<=4' | awk '{print " "NR" "$2"  "$1}'
        read -p "Enter the corresponding number > " num
        dir=$(du -hL /tmp/mnt | awk -F/ 'NF<=4' | awk '{print $2}' | sed -n "$num"p)
        if [ ! -f "$dir/asusware.arm/etc/init.d/S50downloadmaster" ]; then
            echo -e "\033[31mDownload Master autostart file not found: $dir/asusware.arm/etc/init.d/S50downloadmaster, please check settings!\033[0m"
            set_asus_dir
        fi
    }
    set_cust_dir() {
        echo "-----------------------------------------------"
        echo "Available Path  Remaining Space:"
        df -h | awk '{print $6,$4}' | sed 1d
        echo "Paths must use the '/' format. Note that files written to virtual memory (/tmp, /opt, /sys...) will disappear after a reboot!!!"
        read -p "Please enter custom path > " dir
        if [ "$(dir_avail $dir)" = 0 ] || [ -n "$(echo $dir | grep -E 'tmp|opt|sys')" ]; then
            echo "\033[31mInvalid path! Please reset!\033[0m"
            set_cust_dir
        fi
    }
    echo "-----------------------------------------------"
    if [ -n "$systype" ]; then
        [ "$systype" = "Padavan" ] && dir=/etc/storage
        [ "$systype" = "mi_snapshot" ] && {
            echo -e "\033[33mXiaomi official system detected, please select installation location\033[0m"
            [ -d /data ] && $echo " 1 Install to /data, Free space: $(dir_avail /data -h) (Supports soft-hardening)"
            [ -d /userdisk ] && $echo " 2 Install to /userdisk, Free space: $(dir_avail /userdisk -h) (Supports soft-hardening)"
            [ -d /data/other_vol ] && $echo " 3 Install to /data/other_vol, Free space: $(dir_avail /data/other_vol -h) (Supports soft-hardening)"
            $echo " 4 Install to custom directory (Not recommended, use only if you know what you are doing!)"
            echo " 0 Exit installation"
            echo "-----------------------------------------------"
            read -p "Enter the corresponding number > " num
            case "$num" in
            1)
                dir=/data
                ;;
            2)
                dir=/userdisk
                ;;
            3)
                dir=/data/other_vol
                ;;
            4)
                set_cust_dir
                ;;
            *)
                exit 1
                ;;
            esac
        }
        [ "$systype" = "asusrouter" ] && {
            echo -e "\033[33mASUS firmware detected, please select installation method\033[0m"
            echo -e " 1 Install via USB device (Limited to pre-Sept 2023 firmware, requires \033[31many\033[0m USB device)"
            echo -e " 2 Install via autostart script (Supports Merlin and some non-koolshare official mod firmwares)"
            echo -e " 3 Install via USB + Download Master (Supports all firmwares, ARM devices only, requires USB drive or HDD)"
            echo -e " 0 Exit installation"
            echo "-----------------------------------------------"
            read -p "Enter the corresponding number > " num
            case "$num" in
            1)
                read -p "Install script to USB storage or System Flash? (1/0) > " res
                [ "$res" = "1" ] && set_usb_dir || dir=/jffs
                usb_status=1
                ;;
            2)
                echo -e "If the device fails to start normally, please reinstall using the USB method!"
                sleep 2
                dir=/jffs
                ;;
            3)
                echo -e "Please install and enable Download Master in the router web interface first, then select the external storage directory!"
                sleep 2
                set_asus_dir
                ;;
            *)
                exit 1
                ;;
            esac
        }
        [ "$systype" = "ng_snapshot" ] && dir=/tmp/mnt
    else
        echo -e "\033[33mShellCrash installation requires at least 1MB of reserved disk space\033[0m"
        echo -e " 1 Install in \033[32m/etc directory\033[0m (Suitable for root users)"
        echo -e " 2 Install in \033[32m/usr/share directory\033[0m (Suitable for Linux systems)"
        echo -e " 3 Install in \033[32mcurrent user directory\033[0m (Suitable for non-root users)"
        echo -e " 4 Install in \033[32mexternal storage\033[0m"
        echo -e " 5 Set installation directory manually"
        echo -e " 0 Exit installation"
        echo "-----------------------------------------------"
        read -p "Enter the corresponding number > " num
        # Set Directory
        case "$num" in
        1)
            dir=/etc
            ;;
        2)
            dir=/usr/share
            ;;
        3)
            dir=~/.local/share
            mkdir -p ~/.config/systemd/user
            ;;
        4)
            set_usb_dir
            ;;
        5)
            echo "-----------------------------------------------"
            echo "Available Path  Remaining Space:"
            df -h | awk '{print $6,$4}' | sed 1d
            echo "Paths must use the '/' format. Note that files written to virtual memory (/tmp, /opt, /sys...) will disappear after a reboot!!!"
            read -p "Please enter custom path > " dir
            if [ -z "$dir" ]; then
                echo -e "\033[31mInvalid path! Please reset!\033[0m"
                setdir
            fi
            ;;
        *)
            echo "Installation cancelled"
            exit 1
            ;;
        esac
    fi

    if [ ! -w $dir ]; then
        echo -e "\033[31mNo write permission for $dir! Please reset!\033[0m" && sleep 1 && setdir
    else
        echo -e "Target directory \033[32m$dir\033[0m space remaining: $(dir_avail $dir -h)"
        read -p "Confirm installation? (1/0) > " res
        [ "$res" = "1" ] && CRASHDIR=$dir/ShellCrash || setdir
    fi
}
