#!/bin/sh
# Copyright (C) Juewuy

check_port(){
    if [ "$1" -gt 65535 -o "$1" -le 1 ]; then
        echo -e "\033[31mInput error! Please enter a valid value (1-65535)!\033[0m"
        return 1
    elif [ -n "$(echo "|$mix_port|$redir_port|$dns_port|$db_port|" | grep "|$1|")" ]; then
        echo -e "\033[31mInput error! Please do not enter duplicate ports!\033[0m"
        return 1
    elif [ -n "$(netstat -ntul | grep -E ":$1[[:space:]]")" ]; then
        echo -e "\033[31mCurrent port is already occupied by another process, please re-enter!\033[0m"
        return 1
    else
        return 0
    fi
}
