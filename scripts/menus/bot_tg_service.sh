
. "$CRASHDIR"/libs/set_cron.sh

bot_tg_start(){
    bot_tg_stop
    . "$CRASHDIR"/starts/start_legacy.sh
    start_legacy "$CRASHDIR/menus/bot_tg.sh" 'bot_tg'
    bot_tg_cron
}
bot_tg_stop(){
    cronset 'TG_BOT_Daemon'
    [ -f "$TMPDIR/bot_tg.pid" ] && kill -TERM "$(cat "$TMPDIR/bot_tg.pid")"
    killall bot_tg.sh 2>/dev/null
    rm -f "$TMPDIR/bot_tg.pid"
}
bot_tg_cron(){
    cronset 'TG_BOT_Daemon'
    cronset 'TG_BOT_Daemon' "* * * * * /bin/sh $CRASHDIR/starts/start_legacy_wd.sh bot_tg #ShellCrash-TG_BOT_Daemon"
}
