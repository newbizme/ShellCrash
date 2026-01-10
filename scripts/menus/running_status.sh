#!/bin/bash
# Copyright (C) Juewuy

running_status(){
    VmRSS=$(awk '/^VmRSS:/ {printf "%.2f MB\n", ($2 * 1024) / 1000000}' /proc/$PID/status)
    # Get running duration
    touch "$TMPDIR"/crash_start_time # Used for delayed start verification
    start_time=$(cat "$TMPDIR"/crash_start_time)
    if [ -n "$start_time" ]; then
        time=$(($(date +%s) - start_time))
        day=$((time / 86400))
        [ "$day" = "0" ] && day='' || day="${day}d "
        time=$(date -u -d @${time} +%Hh%Mm%Ss)
    fi
}
