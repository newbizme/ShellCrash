#!/bin/sh
# Copyright (C) Juewuy

[ -n "$__IS_MODULE_5_TASK_LOADED" ] && return
__IS_MODULE_5_TASK_LOADED=1

# Generic tools
. "$CRASHDIR"/libs/set_config.sh
. "$CRASHDIR"/libs/set_cron.sh
# Task tools
set_cron(){
	[ -z $week ] && week=*
	[ -z $hour ] && hour=*
	[ -z $min ] && min=0
	echo "-----------------------------------------------"
	echo -e "\033[33m$cron_time\033[0m execute task:\033[36m$task_name\033[0m"
	read -p  "Confirm adding scheduled task? (1/0) > " res
	if [ "$res" = '1' ]; then
		task_txt="$min $hour * * $week $CRASHDIR/task/task.sh $task_id $cron_time$task_name"
		cronset "$cron_time$task_name" "$task_txt"
		echo -e "Task【$cron_time$task_name】\033[32m Added!\033[0m"
	fi
	unset week hour min
	sleep 1
}
set_service(){
	# Param 1: task type, Param 2: task ID, Param 3: description, Param 4: cron time for running tasks
	task_file="$CRASHDIR"/task/$1
	[ -s $task_file ] && sed -i "/$3/d" $task_file
	 # Special handling for tasks running every minute
	if [ "$1" = "running" ];then
		task_txt="$4 $CRASHDIR/task/task.sh $2 $3"
		echo "$task_txt" >> $task_file
		[ -n "$(pidof CrashCore)" ] && cronset "$3" "$task_txt"
	else
		echo "$CRASHDIR/task/task.sh $2 $3" >> $task_file
	fi
	echo -e "Task【$3】\033[32m Added successfully!\033[0m"
	sleep 1
}
# Task Interface
task_user_add(){ # Add custom command
	echo "-----------------------------------------------"
	echo -e "\033[33mCommands can contain spaces; ensure the command is executable!\033[0m"
	echo -e "\033[36mDo not add execution conditions here; return after adding to set them!\033[0m"
	echo -e "Alternatively, manually edit \033[32m${CRASHDIR}/task/task.user\033[0m"
	read -p "Enter command statement > " script
	if [ -n "$script" ];then
		task_command=$script
		echo -e "Please check input: \033[32m$task_command\033[0m"
		# Get task ID
		task_max_id=$(awk -F '#' '{print $1}' "$CRASHDIR"/task/task.user 2>/dev/null | sort -n | tail -n 1)
		[ -z "$task_max_id" ] && task_max_id=200
		task_id=$((task_max_id + 1))
		read -p "Enter task description > " txt
		[ -n "$txt" ] && task_name=$txt || task_name=CustomTask$task_id
		echo "$task_id#$task_command#$task_name" >> "$CRASHDIR"/task/task.user
		echo -e "\033[32mCustom task added!\033[0m"
		sleep 1
	else
		echo -e "\033[31mInvalid input, try again!\033[0m"
		sleep 1
	fi
}
task_user_del(){ # Delete custom command
	echo "-----------------------------------------------"
	echo -e "Enter ID to remove specific custom task (built-in tasks unaffected)"
	echo -e "Alternatively, manually edit \033[32m${CRASHDIR}/task/task.user\033[0m"
	echo "-----------------------------------------------"
	cat "$CRASHDIR"/task/task.user 2>/dev/null | grep -Ev '^#' | awk -F '#' '{print $1" "$3}'
	echo "-----------------------------------------------"
	echo "0 Return to Upper Menu"
	echo "-----------------------------------------------"
	read -p "Enter corresponding number > " num
	if [ -n "$num" ];then
		sed -i "/^$num#/d" "$CRASHDIR"/task/task.user 2>/dev/null
		[ "$num" != 0 ] && task_user_del
	else
		echo -e "\033[31mInvalid input, try again!\033[0m"
		sleep 1
	fi
}
task_add(){ # Add task
	echo "-----------------------------------------------"
	echo -e "\033[36mSelect task to add\033[0m"
	echo "-----------------------------------------------"
	# Output task list
	cat "$CRASHDIR"/task/task.list "$CRASHDIR"/task/task.user 2>/dev/null | grep -Ev '^(#|$)' | awk -F '#' '{print " "NR" "$3}'
	echo "-----------------------------------------------"
	echo -e " 0 Return to Upper Menu"
	read -p "Enter corresponding number > " num
	case "$num" in
	0)
	;;
	[1-9]|[1-9][0-9])
		if [ "$num" -le "$(cat "$CRASHDIR"/task/task.list "$CRASHDIR"/task/task.user 2>/dev/null | wc -l)" ];then
			task_id=$(cat "$CRASHDIR"/task/task.list "$CRASHDIR"/task/task.user 2>/dev/null | grep -Ev '^(#|$)' | sed -n "$num p" | awk -F '#' '{print $1}')
			task_name=$(cat "$CRASHDIR"/task/task.list "$CRASHDIR"/task/task.user 2>/dev/null | grep -Ev '^(#|$)' | sed -n "$num p" | awk -F '#' '{print $3}')
			task_type
		else
			errornum
		fi
	;;
	*)
	errornum
	;;
	esac
}
task_del(){ # Delete task
	# Delete scheduled task
	croncmd -l > "$TMPDIR"/cron
	sed -i "/$1/d" "$TMPDIR"/cron && croncmd "$TMPDIR"/cron
	rm -f "$TMPDIR"/cron
	# Delete conditional task
	sed -i "/$1/d" "$CRASHDIR"/task/cron 2>/dev/null
	sed -i "/$1/d" "$CRASHDIR"/task/bfstart 2>/dev/null
	sed -i "/$1/d" "$CRASHDIR"/task/afstart 2>/dev/null
	sed -i "/$1/d" "$CRASHDIR"/task/running 2>/dev/null
	sed -i "/$1/d" "$CRASHDIR"/task/affirewall 2>/dev/null
}
task_type(){ # Task condition menu
	echo "-----------------------------------------------"
	echo  -e "Select execution condition for \033[36m【$task_name】\033[0m:"
	echo "-----------------------------------------------"
	echo -e " 1 Scheduled: \033[32mWeekly\033[0m"
	echo -e " 2 Scheduled: \033[32mDaily\033[0m"
	echo -e " 3 Scheduled: \033[32mHourly\033[0m"
	echo -e " 4 Scheduled: \033[32mEvery Minute\033[0m"
	echo "-----------------------------------------------"
	echo  -e "\033[31mNote:\033[0m If you don't understand logic, do not use trigger conditions below!"
	echo "-----------------------------------------------"
	echo -e " 5 Execute \033[33mBefore service starts\033[0m"
	echo -e " 6 Execute \033[33mAfter service starts\033[0m"
	echo -e " 7 Execute \033[33mEvery minute while running\033[0m"
	echo -e " 8 Execute \033[33mAfter firewall restarts\033[0m"
	echo "-----------------------------------------------"
	echo -e " 0 Return to Upper Menu"
	read -p "Enter corresponding number > " num
	case "$num" in
	0)
		return 1
	;;
	1)
		echo "-----------------------------------------------"
		echo -e " Enter 1-7 for \033[33mspecific day of week\033[0m (7=Sun)"
		echo -e " Enter 1,4,0 for \033[36mMon, Thu, Sun\033[0m"
		echo -e " Enter 1-5 for \033[36mMon to Fri\033[0m"
		read -p "Which day? > " week
		week=`echo ${week/7/0}` 
		echo "-----------------------------------------------"
		read -p "Which hour? (0-23) > " hour
		cron_time="Weekly $week at $hour:00"
		cron_time=`echo ${cron_time/Week 0/Sunday}` 
		[ -n "$week" ] && [ -n "$hour" ] && set_cron
	;;
	2)
		echo "-----------------------------------------------"
		echo -e " Enter 1,7,15 for \033[36m1:00, 7:00, 15:00\033[0m"
		echo -e " Enter 6-18 for \033[36mhourly from 6am to 6pm\033[0m"
		read -p "Which hour? (0-23) > " hour
		echo "-----------------------------------------------"
		read -p "Which minute? (0-59) > " min
		cron_time="Daily at $hour:$min"
		[ -n "$min" ] && [ -n "$hour" ] && set_cron
	;;
	3)
		echo "-----------------------------------------------"
		read -p "Interval in hours? (1-23) > " num
		hour="*/$num"
		cron_time="Every $num hours"
		[ -n "$hour" ] && set_cron
	;;
	4)
		echo "-----------------------------------------------"
		read -p "Interval in minutes? (1-59) > " num
		min="*/$num"
		cron_time="Every $num minutes"
		[ -n "$min" ] && set_cron
	;;
	5)
		set_service bfstart "$task_id" "BeforeStart_$task_name"
	;;
	6)
		set_service afstart "$task_id" "AfterStart_$task_name"
	;;
	7)
		echo "-----------------------------------------------"
		echo -e " Enter 10 for every 10 mins, 1440 for every 24 hours"
		echo -e " Values > 60 will be rounded to hours in current timezone"
		read -p "Interval in minutes? (1-1440) > " num
		if [ "$num" -lt 60 ];then
			min="$num"
			cron_time="*/$min * * * *"
			time_des="$min min"
		else
			hour="$((num / 60))"
			cron_time="0 */$hour * * *"
			time_des="$hour hour(s)"
		fi
		[ -n "$cron_time" ] && set_service running "$task_id" "RunningEvery$time_des$task_name" "$cron_time"
	;;
	8)
		echo -e "Injects code into /etc/init.d/firewall"
		read -p "Continue? (1/0) > " res
		[ "$res" = 1 ] && set_service affirewall "$task_id" "AfterFirewall_$task_name"
	;;
	*)
		errornum
		return 1
	;;
	esac
}

# Task Manager List
task_manager() {
    while true; do
        echo "-----------------------------------------------"
        # 抽取并生成临时列表
        croncmd -l >"$TMPDIR"/task_cronlist
        cat "$TMPDIR"/task_cronlist "$CRASHDIR"/task/running 2>/dev/null | sort -u | grep -oE "task/task.sh .*" | awk -F ' ' '{print $2" "$3}' >"$TMPDIR"/task_list
        cat "$CRASHDIR"/task/bfstart "$CRASHDIR"/task/afstart "$CRASHDIR"/task/affirewall 2>/dev/null | awk -F ' ' '{print $2" "$3}' >>"$TMPDIR"/task_list
        cat "$TMPDIR"/task_cronlist 2>/dev/null | sort -u | grep -oE " #.*" | grep -v "Guard" | awk -F '#' '{print "0 Legacy-"$2}' >>"$TMPDIR"/task_list
        sed -i '/^ *$/d' "$TMPDIR"/task_list
        rm -rf "$TMPDIR"/task_cronlist
        # 判断为空则返回
        if [ ! -s "$TMPDIR"/task_list ]; then
            echo -e "\033[31mNo tasks to manage!\033[36m"
            sleep 1
            break
        else
            echo -e "\033[33mAdded tasks:\033[0m"
            echo "-----------------------------------------------"
            cat "$TMPDIR"/task_list | awk '{print " " NR " " $2}'
            echo "-----------------------------------------------"
            echo -e " a Clear legacy tasks"
            echo -e " d Clear all tasks"
            echo -e " 0 Return to Upper Menu"
            read -p "Enter corresponding number > " num
            case "$num" in
            "" | 0)
                break
                ;;
            a)
                task_del "#"
                echo -e "\033[31mLegacy tasks cleared!\033[36m"
                sleep 1
                break
                ;;
            d)
                task_del "task.sh"
                echo -e "\033[31mAll tasks cleared!\033[36m"
                sleep 1
                break
                ;;
            [1-9] | [1-9][0-9])
                task_txt=$(sed -n "$num p" "$TMPDIR"/task_list)
                task_id=$(echo $task_txt | awk '{print $1}')
                if [ "$task_id" = 0 ]; then
                    read -p "Legacy tasks cannot be managed. Remove? (1/0) > " res
                    [ "$res" = 1 ] && {
                        cronname=$(echo $task_txt | awk -F '-' '{print $2}')
                        croncmd -l >$TMPDIR/conf && sed -i "/$cronname/d" $TMPDIR/conf && croncmd $TMPDIR/conf
                        sed -i "/$cronname/d" $clashdir/tools/cron 2>/dev/null
                        rm -f $TMPDIR/conf
                    }
                    break
                else
                    task_des=$(echo $task_txt | awk '{print $2}')
                    task_name=$(cat "$CRASHDIR"/task/task.list "$CRASHDIR"/task/task.user 2>/dev/null | grep "$task_id" | awk -F '#' '{print $3}')
                    echo "-----------------------------------------------"
                    echo -e "Current task: \033[36m $task_des\033[0m"
                    echo -e " 1 \033[33mModify\033[0m current task"
                    echo -e " 2 \033[31mDelete\033[0m current task"
                    echo -e " 3 \033[32mExecute now\033[0m"
                    echo -e " 4 View \033[33mlogs\033[0m"
                    echo "-----------------------------------------------"
                    echo -e " 0 Return to Upper Menu"
                    read -p "Select action > " num
                    case "$num" in
                    "" | 0)
                        return 0
                        ;;
                    1)
                        task_type && task_del $task_des
                        ;;
                    2)
                        task_del $task_des
                        ;;
                    3)
                        task_command=$(cat "$CRASHDIR"/task/task.list "$CRASHDIR"/task/task.user 2>/dev/null | grep "$task_id" | awk -F '#' '{print $2}')
                        eval $task_command && task_res='Executed successfully!' || task_res='Execution failed!'
                        echo -e "\033[33mTask【$task_des】$task_res\033[0m"
                        sleep 1
                        ;;
                    4)
                        echo "-----------------------------------------------"
                        if [ -n "$(cat "$TMPDIR"/ShellCrash.log | grep "$task_name")" ]; then
                            cat "$TMPDIR"/ShellCrash.log | grep "$task_name"
                        else
                            echo -e "\033[31mNo logs found!\033[0m"
                        fi
                        sleep 1
                        ;;
                    *)
                        errornum
                        sleep 1
                        ;;
                    esac
                fi
                ;;
            *)
                errornum
                sleep 1
                break
                ;;
            esac
        fi
    done
}

task_recom(){ # Recommended tasks
	echo "-----------------------------------------------"
	echo -e "\033[32mEnable recommended task configuration? Includes:\033[0m"
	echo "-----------------------------------------------"
	echo -e "Auto-save panel config every 10 mins"
	echo -e "Sync NTP time after service starts"
	echo -e "Restart service daily at 3:00 AM"
	echo "-----------------------------------------------"
	read -p "Enable? (1/0) > " res
	[ "$res" = 1 ] && {
		set_service running "106" "Auto-save panel config every 10 mins" "*/10 * * * *"
		set_service afstart "107" "Sync NTP time after service starts"
		cronset "Restart service daily at 3:00 AM" "0 3 * * * ${CRASHDIR}/task/task.sh 103 Restart service daily at 3:00 AM" && \
		echo -e "Task【Restart service daily at 3:00 AM】\033[32m Added successfully!\033[0m"
	}
}

# Task Menu
task_menu() {
    while true; do
        [ -f "$CRASHDIR"/task/task.user ] || echo '#TaskID(>200, sequential)#Command#Description(Separated by #, no # in command/desc)' >"$CRASHDIR"/task/task.user
        #检测并创建自定义任务文件
        echo "-----------------------------------------------"
        echo -e "\033[30;47mWelcome to the Automated Task Menu:\033[0m"
        echo "-----------------------------------------------"
        echo -e " 1 Add \033[32mAuto Task\033[0m"
        echo -e " 2 Manage \033[33mTask List\033[0m"
        echo -e " 3 View \033[36mTask Logs\033[0m"
        echo -e " 4 Configure \033[36mLog Push\033[0m"
        echo -e " 5 Add \033[33mCustom Task\033[0m"
        echo -e " 6 Delete \033[33mCustom Task\033[0m"
        echo -e " 7 Use \033[32mRecommended Settings\033[0m"
        echo "-----------------------------------------------"
        echo -e " 0 Return to Upper Menu"
        read -p "Please enter the corresponding number > " num
        case "$num" in
        "" | 0)
            break
            ;;
        1)
            task_add
            ;;
        2)
            task_manager
            rm -rf "$TMPDIR"/task_list
            ;;
        3)
            if [ -n "$(cat "$TMPDIR"/ShellCrash.log | grep 'Task【')" ]; then
                echo "-----------------------------------------------"
                cat "$TMPDIR"/ShellCrash.log | grep 'Task【'
            else
                echo -e "\033[31mNo task logs found!\033[0m"
            fi
            sleep 1
            ;;
        4)
            echo "-----------------------------------------------"
            echo -e "\033[36mConfigure push channel and toggle in log tools\033[0m"
            . "$CRASHDIR"/menus/8_tools.sh && log_pusher
            ;;
        5)
            task_user_add
            ;;
        6)
            task_user_del
            ;;
        7)
            task_recom
            ;;
        *)
            errornum
            sleep 1
            break
            ;;
        esac
    done
}
