#!/bin/sh
# Copyright (C) Juewuy

[ -n "$__IS_MODULE_4_SETBOOT_LOADED" ] && return
__IS_MODULE_4_SETBOOT_LOADED=1

allow_autostart() {
    [ -f /etc/rc.common -a "$(cat /proc/1/comm)" = "procd" ] && /etc/init.d/shellcrash enable
    ckcmd systemctl && systemctl enable shellcrash.service >/dev/null 2>&1
    grep -q 's6' /proc/1/comm && touch /etc/s6-overlay/s6-rc.d/user/contents.d/afstart
    rc-status -r >/dev/null 2>&1 && rc-update add shellcrash default >/dev/null 2>&1
    rm -rf "$CRASHDIR"/.dis_startup
}

disable_autostart() {
    [ -d /etc/rc.d ] && cd /etc/rc.d && rm -rf *shellcrash >/dev/null 2>&1 && cd - >/dev/null
    ckcmd systemctl && systemctl disable shellcrash.service >/dev/null 2>&1
    grep -q 's6' /proc/1/comm && rm -rf /etc/s6-overlay/s6-rc.d/user/contents.d/afstart
    rc-status -r >/dev/null 2>&1 && rc-update del shellcrash default >/dev/null 2>&1
    touch "$CRASHDIR"/.dis_startup
}

# Startup Settings Menu
setboot() {
    while true; do
        [ -z "$start_old" ] && start_old=OFF
        [ -z "$start_delay" -o "$start_delay" = 0 ] && delay=NotSet || delay="${start_delay}s"
        check_autostart && auto_set="\033[33mDisable" || auto_set="\033[32mEnable"
        [ "${BINDIR}" = "$CRASHDIR" ] && mini_clash=OFF || mini_clash=ON
        [ -z "$network_check" ] && network_check=ON
        echo "-----------------------------------------------"
        echo -e "\033[30;47mWelcome to the Startup Settings Menu:\033[0m"
        echo "-----------------------------------------------"
        echo -e " 1 ${auto_set}\033[0m ShellCrash on Boot"
        echo -e " 2 Conservative Mode:  \033[36m$start_old\033[0m   ----Based on Cron (checks every min)"
        echo -e " 3 Startup Delay:  \033[36m$delay\033[0m   ----Used to fix service restrictions after boot"
        echo -e " 4 Small Flash Mode:   \033[36m$mini_clash\033[0m  ----For devices with limited flash space"
        [ "${BINDIR}" != "$CRASHDIR" ] && echo -e " 5 Small Flash Dir:  \033[36m${BINDIR}\033[0m"
        echo -e " 6 Boot Network Check: \033[36m$network_check\033[0m   ----Disable to skip network check during boot"
        echo "-----------------------------------------------"
        echo -e " 0 \033[0mReturn to Upper Menu\033[0m"
        read -p "Please enter the corresponding number > " num
        echo "-----------------------------------------------"
        case "$num" in
        "" | 0)
            break
            ;;
        1)
            if check_autostart; then
                # Disable autostart: remove startup items for various systems
                disable_autostart
                echo -e "\033[33mShellCrash autostart disabled!\033[0m"
            else
                # Enable autostart: configure startup items for various systems
                allow_autostart
                echo -e "\033[32mShellCrash autostart enabled!\033[0m"
            fi
            ;;
        2)
            if [ "$start_old" = "OFF" ] >/dev/null 2>&1; then
                echo -e "\033[33mSwitching to Conservative Mode startup!!\033[0m"
                disable_autostart
                start_old=ON
                setconfig start_old "$start_old"
                "$CRASHDIR"/start.sh stop
            else
                if grep -qE 'procd|systemd|s6' /proc/1/comm || rc-status -r >/dev/null 2>&1; then
                    echo -e "\033[32mSwitching to System Daemon startup!!\033[0m"
                    "$CRASHDIR"/start.sh cronset "ShellCrash Init"
                    start_old=OFF
                    setconfig start_old "$start_old"
                    "$CRASHDIR"/start.sh stop

                else
                    echo -e "\033[31mCurrent device does not support other startup modes!!\033[0m"
                fi
            fi
            sleep 1
            ;;
        3)
            echo -e "\033[33mIf your device works normally after boot, no setting is needed!!\033[0m"
            echo -e "\033[36mRecommended setting is between 30~120 seconds, please test based on your device\033[0m"
            read -p "Please enter startup delay (0~300s) > " sec
            case "$sec" in
            [0-9] | [0-9][0-9] | [0-2][0-9][0-9] | 300)
                start_delay=$sec
                setconfig start_delay $sec
                echo -e "\033[32mSet successfully!\033[0m"
                ;;
            *)
                echo -e "\033[31mInvalid input or exceeds 300s, please try again!\033[0m"
                ;;
            esac
            sleep 1
            ;;
        4)
            dir_size=$(df "$CRASHDIR" | awk '{ for(i=1;i<=NF;i++){ if(NR==1){ arr[i]=$i; }else{ arr[i]=arr[i]" "$i; } } } END{ for(i=1;i<=NF;i++){ print arr[i]; } }' | grep Ava | awk '{print $2}')
            if [ "$mini_clash" = "OFF" ]; then
                if [ "$dir_size" -gt 20480 ]; then
                    echo -e "\033[33mDevice space is sufficient (>20M), no need to enable!\033[0m"
                elif [ "$start_old" != 'ON' -a "$(cat /proc/1/comm)" = "systemd" ]; then
                    echo -e "\033[33mSystemd mode not supported, please enable Conservative Mode first!\033[0m"
                else
                    [ "$BINDIR" = "$CRASHDIR" ] && BINDIR="$TMPDIR"
                    echo -e "\033[32mSmall Flash Mode enabled!\033[0m"
                    echo -e "To change directory, use the [Set Small Flash Dir] function\033[0m"
                fi
            else
                if [ "$dir_size" -lt 8192 ]; then
                    echo -e "\033[31mAvailable space is less than 8M, disabling may cause errors!\033[0m"
                    read -p "Confirm disabling this feature? (1/0) > " res
                    [ "$res" = 1 ] && BINDIR="$CRASHDIR" && echo -e "\033[33mSmall Flash Mode disabled!\033[0m"
                else
                    rm -rf /tmp/ShellCrash
                    BINDIR="$CRASHDIR"
                    echo -e "\033[33mSmall Flash Mode disabled!\033[0m"
                fi
            fi
            setconfig BINDIR "$BINDIR" "$CRASHDIR"/configs/command.env
            sleep 1
            ;;
        5)
            echo -e "\033[33mIf set to memory, files will be redownloaded on every boot\033[0m"
            echo -e "\033[33mEnsure the install source is accessible without proxy, or startup will fail\033[0m"
            echo " 1 Use RAM (/tmp)"
            echo " 2 Select USB directory"
            echo " 3 Custom directory"
            read -p "Please enter the corresponding number > " num
            case "$num" in
            1)
                BINDIR="$TMPDIR"
                ;;
            2)
                set_usb_dir() {
                    echo "Please select installation directory"
                    du -hL /mnt | awk '{print " "NR" "$2"  "$1}'
                    read -p "Please enter the corresponding number > " num
                    BINDIR=$(du -hL /mnt | awk '{print $2}' | sed -n "$num"p)
                    if [ -z "$BINDIR" ]; then
                        echo "\033[31mInvalid input! Please try again!\033[0m"
                        set_usb_dir
                    fi
                }
                set_usb_dir
                ;;
            3)
                input_dir() {
                    read -p "Please enter custom directory > " BINDIR
                    if [ ! -d "$BINDIR" ]; then
                        echo "\033[31mInvalid input! Please try again!\033[0m"
                        input_dir
                    fi
                }
                input_dir
                ;;
            *)
                errornum
                ;;
            esac
            setconfig BINDIR "$BINDIR" "$CRASHDIR"/configs/command.env
            ;;
        6)
            echo -e "\033[33mIf your device works normally after boot, no change is needed!!\033[0m"
            echo -e "\033[36mWhen disabled, using Small Flash or online rules (rule-set) may cause startup failure without network!\033[0m"
            echo -e "\033[32mWhen enabled, devices with poor performance or slow dial-up might fail startup due to timeout!\033[0m"
            read -p "Switch? (1/0) > " res
            [ "$res" = '1' ] && {
                if [ "$network_check" = "OFF" ]; then
                    network_check=ON
                else
                    network_check=OFF
                fi
                setconfig network_check "$network_check"
            }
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
