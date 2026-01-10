#!/bin/sh

. "$CRASHDIR"/libs/web_get_lite.sh

private_bot() {
    echo "-----------------------------------------------"
    echo -e "Please first apply for a TG bot via \033[32;4mhttps://t.me/BotFather\033[0m and obtain its \033[36mAPI TOKEN\033[0m"
    echo "-----------------------------------------------"
    read -p "Please enter the API TOKEN you obtained > " TOKEN
    echo "-----------------------------------------------"
    echo -e "Please send it to \033[32mthe bot you applied for\033[33m and NOT BotFather!\033[0m"
    url_tg=https://api.telegram.org/bot${TOKEN}/getUpdates
}
public_bot() {
    echo -e "Please go to the bot: \033[32;4mhttps://t.me/ShellCrashtg_bot\033[0m"
    TOKEN=publictoken
    url_tg=https://tgbot.jwsc.eu.org/publictoken/getUpdates
}
tg_push_token(){
    push_TG="$TOKEN"
    setconfig push_TG "$TOKEN"
    setconfig chat_ID "$chat_ID"
    "$CRASHDIR"/start.sh logger "Telegram log push settings completed!" 32
}
get_chatid(){
    i=1
    chat_ID=''
    while [ $i -le 3 ] && [ -z "$chat_ID" ]; do
        sleep 1
        echo -e "\033[33mAttempt $i to obtain Chat ID failed, retrying...\033[0m"
        chat=$(web_get_lite "$url_tg" 2>/dev/null)
        if [ -n "$chat" ];then
            chat_ID=$(echo $chat | sed 's/"update_id":/{\n"update_id":/g' | grep "$public_key" | head -n1 | grep -oE '"id":.*,"is_bot' | sed s'/"id"://' | sed s'/,"is_bot//')
        fi
        i=$((i + 1))
    done
}
set_bot() {
    public_key=$(cat /proc/sys/kernel/random/boot_id | sed 's/.*-//')
    echo -e "Send this secret key:        \033[30;46m$public_key\033[0m"
    echo "-----------------------------------------------"
    read -p "I have finished sending (1/0) > " res
    if [ "$res" = 1 ]; then
        get_chatid
        [ -z "$chat_ID" ] && [ "$TOKEN" != 'publictoken' ] && {
            echo -e "\033[31mUnable to obtain Chat ID, please go back and reset or enter ChatID manually!\033[0m"
            echo -e "Usually by visiting \033[32;4m$url_tg\033[0m \n\033[36myou can see the ChatID\033[0m"
            read -p "Please enter ChatID manually > " chat_ID
        }
        if echo "$chat_ID" | grep -qE '^[0-9]{8,}$'; then
            return 0
        else
            echo -e "\033[31mUnable to obtain Chat ID, please reconfigure!\033[0m"
            sleep 1
            return 1
        fi
    fi
}
