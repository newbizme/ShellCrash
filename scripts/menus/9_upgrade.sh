#!/bin/sh
# Copyright (C) Juewuy

[ -n "$__IS_MODULE_9_UPGRADE_LOADED" ] && return
__IS_MODULE_9_UPGRADE_LOADED=1

. "$CRASHDIR"/libs/check_dir_avail.sh
. "$CRASHDIR"/libs/check_cpucore.sh
. "$CRASHDIR"/libs/web_get_bin.sh

error_down(){
	echo -e "\033[33mPlease try switching to another installation source and download again!\033[0m"
	echo -e "Or refer to \033[32;4mhttps://juewuy.github.io/bdaz\033[0m for local installation!"
	sleep 1
}

# Update/Uninstall function menu
upgrade() {
    while true; do
        echo "-----------------------------------------------"
        [ -z "$version_new" ] && checkupdate
        [ -z "$core_v" ] && core_v=$crashcore
        core_v_new=$(eval echo \$"$crashcore"_v)
        echo -e "\033[30;47mWelcome to the Update Function:\033[0m"
        echo "-----------------------------------------------"
        echo -e "Current Dir(\033[32m$CRASHDIR\033[0m) Free Space: \033[36m$(dir_avail "$CRASHDIR" -h)\033[0m"
        [ "$(dir_avail "$CRASHDIR")" -le 5120 ] && [ "$CRASHDIR" = "$BINDIR" ] && {
            echo -e "\033[33mLow free space in current directory, small flash mode recommended!\033[0m"
            sleep 1
        }
        echo "-----------------------------------------------"
        echo -e " 1 Update \033[36mScripts       \033[33m$versionsh_l\033[0m > \033[32m$version_new \033[36m$release_type\033[0m"
        echo -e " 2 Switch \033[33mCore File     \033[33m$core_v\033[0m > \033[32m$core_v_new\033[0m"
        echo -e " 3 Update \033[32mDatabase Files\033[0m	> \033[32m$GeoIP_v\033[0m"
        echo -e " 4 Install Local \033[35mDashboard\033[0m"
        echo -e " 5 Install/Update Local \033[33mRoot Certificates\033[0m"
        echo -e " 6 View \033[32mPAC\033[0m Auto Proxy Config"
        echo "-----------------------------------------------"
        echo -e " 7 Switch \033[36mInstall Source\033[0m and \033[36mVersion\033[0m"
        echo -e " 8 \033[32mConfigure Auto Update\033[0m"
        echo -e " 9 \033[31mUninstall ShellCrash\033[0m"
        echo "-----------------------------------------------"
        echo -e " 99 \033[36mCredits!\033[0m"
        echo "-----------------------------------------------"
        echo -e " 0 Back to Main Menu"
        echo "-----------------------------------------------"
        read -p "Please enter the corresponding number > " num
        case "$num" in
        ""|0)
            break
            ;;
        1)
            setscripts
            ;;
        2)
            setcore
            ;;
        3)
            setgeo
            ;;
        4)
            setdb
            ;;
        5)
            setcrt
            ;;
        6)
            echo "-----------------------------------------------"
            echo -e "PAC Config Link: \033[30;47m http://$host:$db_port/ui/pac \033[0m"
            echo -e "PAC Tutorial: \033[4;32mhttps://juewuy.github.io/ehRUeewcv\033[0m"
            sleep 2
            ;;
        7)
            setserver
            ;;
        8)
            . "$CRASHDIR"/menus/5_task.sh && task_add
            ;;
        9)
            . "$CRASHDIR"/menus/uninstall.sh && uninstall
            ;;
        99)
            echo "-----------------------------------------------"
            echo -e "Thanks: \033[32mClash Project \033[0mAuthor \033[36m Dreamacro\033[0m"
            echo -e "Thanks: \033[32msing-box Project \033[0mAuthor \033[36m SagerNet\033[0m Address: \033[32mhttps://github.com/SagerNet/sing-box\033[0m"
            echo -e "Thanks: \033[32mMetaCubeX Project \033[0mAuthor \033[36m MetaCubeX\033[0m Address: \033[32mhttps://github.com/MetaCubeX\033[0m"
            echo -e "Thanks: \033[32mYACD Panel Project \033[0mAuthor \033[36m haishanh\033[0m Address: \033[32mhttps://github.com/haishanh/yacd\033[0m"
            echo -e "Thanks: \033[32mzashboard Project \033[0mAuthor \033[36m Zephyruso\033[0m Address: \033[32mhttps://github.com/Zephyruso/zashboard\033[0m"
            echo -e "Thanks: \033[32mSubconverter \033[0mAuthor \033[36m tindy2013\033[0m Address: \033[32mhttps://github.com/tindy2013/subconverter\033[0m"
            echo -e "Thanks: \033[32msing-box fork \033[0mAuthor \033[36m PuerNya\033[0m Address: \033[32mhttps://github.com/PuerNya/sing-box\033[0m"
            echo -e "Thanks: \033[32msing-box fork \033[0mAuthor \033[36m reF1nd\033[0m Address: \033[32mhttps://github.com/reF1nd/sing-box\033[0m"
            echo -e "Thanks: \033[32mDustinWin Projects \033[0mAuthor \033[36m DustinWin\033[0m Address: \033[32mhttps://github.com/DustinWin\033[0m"
            echo "-----------------------------------------------"
            echo -e "Special thanks to all colleagues who helped and sponsored this project!"
            echo "-----------------------------------------------"
            sleep 2
            ;;
        *)
            errornum
			sleep 1
			break
            ;;
        esac
    done
}

# Check for updates
checkupdate(){
	echo -ne "\033[32mChecking for updates!\033[0m\r"
	get_bin "$TMPDIR"/version_new version echooff
	[ "$?" = "0" ] && {
		version_new=$(cat "$TMPDIR"/version_new)
		get_bin "$TMPDIR"/version_new bin/version echooff
	}
	if [ "$?" = "0" ];then
		. "$TMPDIR"/version_new 2>/dev/null
	else
		echo -e "\033[31mUpdate check failed! Please try switching installation sources!\033[0m"
		setserver
		[ "$checkupdate" = false ] || checkupdate
	fi
	rm -rf "$TMPDIR"/version_new
}

# Update script
getscripts(){ 
	get_bin "$TMPDIR"/ShellCrash.tar.gz ShellCrash.tar.gz
	if [ "$?" != "0" ];then
		echo -e "\033[33mFile download failed!\033[0m"
		error_down
	else
		"$CRASHDIR"/start.sh stop 2>/dev/null
		# Decompress
		echo "-----------------------------------------------"
		echo "Starting file decompression!"
		mkdir -p "$CRASHDIR" > /dev/null
		tar -zxf "$TMPDIR/ShellCrash.tar.gz" ${tar_para} -C "$CRASHDIR"/
		if [ $? -ne 0 ];then
			echo -e "\033[33mFile decompression failed!\033[0m"
			error_down
		else
			. "$CRASHDIR"/init.sh >/dev/null
			echo -e "\033[32mScript updated successfully!\033[0m"
		fi
	fi
	rm -rf "$TMPDIR"/ShellCrash.tar.gz
	exit
}
setscripts(){
	echo "-----------------------------------------------"
	echo -e "Current script version: \033[33m $versionsh_l \033[0m"
	echo -e "Latest script version: \033[32m $version_new \033[0m"
	echo -e "Note: Service will stop during update!"
	echo "-----------------------------------------------"
	read -p "Update script? [1/0] > " res
	if [ "$res" = '1' ]; then
		# Download update
		getscripts
		# Prompt
		echo "-----------------------------------------------"
		echo -e "\033[32mManagement script updated successfully!\033[0m"
		echo "-----------------------------------------------"
		exit;
	fi
}

# Update Core
setcpucore(){ # Manual CPU architecture setting
	cpucore_list="armv5 armv7 arm64 386 amd64 mipsle-softfloat mipsle-hardfloat mips-softfloat"
	echo "-----------------------------------------------"
	echo -e "\033[31mOnly use if script misidentifies CPU or core fails to run!\033[0m"
	echo -e "Available online processor architectures:"
	echo $cpucore_list | awk -F " " '{for(i=1;i<=NF;i++) {print i" "$i }}'
	echo -e "Don't know how to choose? Refer to: \033[36;4mhttps://juewuy.github.io/bdaz\033[0m"
	echo "-----------------------------------------------"
	read -p "Enter corresponding number > " num
	[ -n "$num" ] && setcpucore=$(echo $cpucore_list | awk '{print $"'"$num"'"}' )
	if [ -z "$setcpucore" ];then
		echo -e "\033[31mPlease enter a correct processor architecture!\033[0m"
		sleep 1
		cpucore=""
	else
		cpucore=$setcpucore
		setconfig cpucore $cpucore
	fi
}
setcoretype(){ # Manual core type specification
	echo "$crashcore" | grep -q 'singbox' && core_old=singbox || core_old=clash
	echo -e "\033[33mPlease confirm the custom core type:\033[0m"
	echo -e " 1 Clash Base Core"
	echo -e " 2 Clash-Premium Core"
	echo -e " 3 Mihomo(Meta) Core"
	echo -e " 4 Sing-Box Core"
	echo -e " 5 Sing-Box-reF1nd Core"
	read -p "Enter corresponding number > " num
	case "$num" in
		2) crashcore=clashpre ;;
		3) crashcore=meta ;;
		4) crashcore=singbox ;;
		5) crashcore=singboxr ;;
		*) crashcore=clash ;;
	esac
	echo "$crashcore" | grep -q 'singbox' && core_new=singbox || core_new=clash
}
switch_core(){ # Switch between clash and singbox
	# Prompt for keeping files when switching cores
	[ "$core_new" != "$core_old" ] && {
		[ "$dns_mod" = "redir_host" ] && [ "$core_old" = "clash" ] && setconfig dns_mod mix # singbox auto switch dns
		[ "$dns_mod" = "mix" ] && [ "$crashcore" = 'clash' -o "$crashcore" = 'clashpre' ] && setconfig dns_mod redir_host # singbox auto switch dns
		echo -e "\033[33mSwitched from $core_old to $core_new core\033[0m"
		echo -e "\033[33mGeo databases and yaml/json configs are not compatible\033[0m"
		read -p "Keep relevant database files? (1/0) > " res
		[ "$res" = '0' ] && {
			[ "$core_old" = "clash" ] && {
				geodate='Country.mmdb GeoSite.dat ruleset/*.mrs ruleset/*.yaml ruleset/*.yml'
				geodate_v='Country_v cn_mini_v geosite_v mrs_geosite_cn_v'
			}
			[ "$core_old" = "singbox" ] && {
				geodate='geoip.db geosite.db ruleset/*.srs ruleset/*.json'
				geodate_v='geoip_cn_v geosite_cn_v srs_geoip_cn_v srs_geosite_cn_v'
			}
			for text in ${geodate} ;do
				rm -rf "$CRASHDIR"/${text}
			done
			for text in ${geodate_v} ;do
				setconfig "$text"
			done
		}
	}
}

# Download core files
getcore() {
    # Call download tools
    . "$CRASHDIR"/libs/core_tools.sh

    [ -z "$crashcore" ] && crashcore=meta
    [ -z "$cpucore" ] && check_cpucore
    [ "$crashcore" = unknow ] && setcoretype
    echo "$crashcore" | grep -q 'singbox' && core_new=singbox || core_new=clash
    # Get core file online
    echo "-----------------------------------------------"
    echo "Getting $crashcore core file online......"
    core_webget
    case "$?" in
    0)
        echo -e "\033[32m$crashcore core download successful!\033[0m"
        sleep 1
        switch_core
        ;;
    1)
        echo -e "\033[31mCore file download failed!\033[0m"
        [ -z "$custcorelink" ] && error_down
        ;;
    *)
        echo -e "\033[31mCore download successful but checksum failed! Try manually specifying CPU version\033[0m"
        rm -rf ${TMPDIR}/core_new
        rm -rf ${TMPDIR}/core_new.tar.gz
        setcpucore
        ;;
    esac
}

checkcustcore() {
    [ "$api_tag" = "latest" ] && api_url=latest || api_url="tags/$api_tag"
    # Get core info via github api
    echo -e "\033[32mFetching core file link!\033[0m"
    webget "$TMPDIR"/github_api https://api.github.com/repos/${project}/releases/${api_url}
    if [ "$?" = 0 ]; then
        release_tag=$(cat "$TMPDIR"/github_api | grep '"tag_name":' | awk -F '"' '{print $4}')
        release_date=$(cat "$TMPDIR"/github_api | grep '"published_at":' | awk -F '"' '{print $4}')
        update_date=$(cat "$TMPDIR"/github_api | grep '"updated_at":' | head -n 1 | awk -F '"' '{print $4}')
        [ -n "$(echo $cpucore | grep mips)" ] && cpu_type=mips || cpu_type=$cpucore
        cat "$TMPDIR"/github_api | grep "browser_download_url" | grep -oE "https://github.com/${project}/releases/download.*linux.*${cpu_type}.*\.gz\"$" | sed 's/"//' >"$TMPDIR"/core.list
        rm -rf "$TMPDIR"/github_api

        if [ -s "$TMPDIR"/core.list ]; then
            echo "-----------------------------------------------"
            echo -e "Core Version: \033[36m$release_tag\033[0m"
            echo -e "Release Date: \033[33m$release_date\033[0m"
            echo -e "Update Date:  \033[32m$update_date\033[0m"
            echo "-----------------------------------------------"
            echo -e "\033[33mPlease confirm core info and select:\033[0m"
            cat "$TMPDIR"/core.list | grep -oE "$release_tag.*" | sed 's|.*/||' | awk '{print " "NR" "$1}'
            echo -e " 0 Back to upper menu"
            echo "-----------------------------------------------"
            read -p "Enter number > " num
            case "$num" in
            0)
                return 0
                ;;
            [1-9] | [1-9][0-9])
                if [ "$num" -le "$(wc -l <"$TMPDIR"/core.list)" ]; then
                    custcorelink=$(sed -n "$num"p "$TMPDIR"/core.list)
                    getcore
                else
                    errornum
                    sleep 1
                fi
                ;;
            *)
                errornum
                sleep 1
                ;;
            esac
        else
            echo -e "\033[31mNo available core found, maybe no compiled version for this CPU architecture!\033[0m"
            sleep 1
        fi
    else
        echo -e "\033[31mSearch failed, please try using this function after starting service!\033[0m"
        sleep 1
    fi
    rm -rf "$TMPDIR"/core.list
}

# Custom core
setcustcore() {
    while true; do
        [ -z "$cpucore" ] && check_cpucore
        echo "-----------------------------------------------"
        echo -e "\033[36mCores here are collected from the internet, thanks to all developers!\033[0m"
        echo -e "\033[33mCustom cores are not fully adapted, solve any issues yourself!\033[0m"
        echo -e "\033[31mCustom cores support scheduled tasks but not small flash mode!\033[0m"
        echo -e "\033[32mIf encountering network errors, start ShellCrash service first!\033[0m"
        [ -n "$custcore" ] && {
            echo "-----------------------------------------------"
            echo -e "Current Core: \033[36m$custcore\033[0m"
        }
        echo "-----------------------------------------------"
        echo -e "\033[33mPlease select core to use!\033[0m"
        echo -e "1 \033[36mMetaCubeX/mihomo\033[32m@release\033[0m Official Version"
        echo -e "2 \033[36mvernesong/mihomo\033[32m@alpha\033[0m Alpha Version (Smart strategy support)"
        echo -e "3 \033[36mSagerNet/sing-box\033[32m@release\033[0m Official Version"
        echo -e "4 Premium-2023.08.17 Core (Maintenance stopped)"
        echo -e "9 \033[33mCustom Core Link \033[0m"
        echo "-----------------------------------------------"
        echo -e " 0 Back to upper menu"
        read -p "Enter number > " num
        case "$num" in
        "" | 0)
            break
            ;;
        1)
            project=MetaCubeX/mihomo
            api_tag=latest
            crashcore=meta
            checkcustcore
            ;;
        2)
            project=vernesong/mihomo
            api_tag=Prerelease-Alpha
            crashcore=meta
            checkcustcore
            ;;
        3)
            project=SagerNet/sing-box
            api_tag=latest
            crashcore=singbox
            checkcustcore
            ;;
        4)
            project=juewuy/ShellCrash
            api_tag=clash.premium.latest
            crashcore=clashpre
            checkcustcore
            ;;
        9)
            read -p "Enter custom core link (must end in .tar.gz or .gz) > " link
            [ -n "$link" ] && custcorelink="$link"
            setcoretype
            getcore
            ;;
        *)
            errornum
            sleep 1
            break
            ;;
        esac
    done
}

setziptype(){
	echo "-----------------------------------------------"
	echo -e "Select core branch and compression method:\033[0m"
	echo "-----------------------------------------------"
	echo -e " 1 \033[36mMinimal release, upx compressed\033[0m - No Gvisor/Tailscale/Wireguard/NaiveProxy"
	echo -e " 2 \033[32mStandard release, tar.gz\033[0m - Full support for all built-in features"
	echo -e " 3 \033[33mFull alpha, gz\033[0m - Higher usage, test stability yourself"
	echo "-----------------------------------------------"
	echo " 0 Back to upper menu"
	read -p "Enter number > " num
	case "$num" in
	0) ;;
	1) 
		zip_type='upx'
	;;
	2) 
		zip_type='tar.gz'
	;;
	3) 
		zip_type='gz'
	;;
	*) 
		errornum
	;;
	esac
	setconfig zip_type "$zip_type"
}

# Core selection menu
setcore() {
    while true; do
        # Get core and version info
        [ -z "$crashcore" ] && crashcore="unknow"
        [ -z "$zip_type" ] && zip_type="tar.gz"
        echo "$crashcore" | grep -q 'singbox' && core_old=singbox || core_old=clash
        [ -n "$custcorelink" ] && custcore="$(echo $custcorelink | sed 's#.*github.com##; s#/releases/download/#@#; s#-linux.*$##')"
        ###
        echo "-----------------------------------------------"
        [ -z "$cpucore" ] && check_cpucore
        echo -e "Current Core: \033[42;30m $crashcore \033[47;30m$core_v\033[0m"
        echo -e "CPU Arch:     \033[32m $cpucore \033[0m"
        echo -e "\033[33mSelect core version to use!\033[0m"
        echo -e "\033[36mTo upload locally, place .upx .gz .tar.gz in /tmp then run crash command\033[0m"
        echo "-----------------------------------------------"
        echo -e "1 \033[43;30m Mihomo  \033[0m:	\033[32m(Original meta) Full feature support\033[0m"
        echo -e " >>\033[32m$meta_v   		\033[33mSlightly higher usage\033[0m"
        echo -e "  Docs:	\033[36;4mhttps://wiki.metacubex.one\033[0m"
        echo -e "2 \033[43;30m SingBoxR \033[0m:	\033[32mFull feature support\033[0m"
        echo -e " >>\033[32m$singboxr_v  	\033[33mUses reF1nd enhanced branch\033[0m"
        echo -e "  Docs:	\033[36;4mhttps://sing-boxr.dustinwin.us.kg\033[0m"
        [ "$zip_type" = 'upx' ] && {
            echo -e "3 \033[43;30m SingBox \033[0m:	\033[32mLow usage\033[0m"
            echo -e " >>\033[32m$singbox_v  		\033[33mNo providers support\033[0m"
            echo -e "  Docs:	\033[36;4mhttps://sing-box.sagernet.org\033[0m"
        }
        [ "$zip_type" = 'upx' ] && {
            echo -e "4 \033[43;30m Clash \033[0m:	\033[32mLow usage\033[0m"
            echo -e " >>\033[32m$clash_v  		\033[33mUnsafe, maintenance stopped\033[0m"
            echo -e "  Docs:	\033[36;4mhttps://lancellc.gitbook.io\033[0m"
        }
        echo "-----------------------------------------------"
        echo -e "5 Switch branch/compression:	\033[32m$zip_type\033[0m"
        echo -e "6 \033[36mUse Custom Core\033[0m	$custcore"
        echo -e "7 \033[32mUpdate Current Core\033[0m"
        echo "-----------------------------------------------"
        echo "9 Manually specify CPU architecture"
        echo "-----------------------------------------------"
        echo "0 Back to upper menu"
        read -p "Enter number > " num
        case "$num" in
        "" | 0)
            break
            ;;
        1)
            [ -d "/jffs" ] && {
                echo -e "\033[31mMeta core's GeoSite.dat might be deleted by system on Asus devices, usage might fail!\033[0m"
                sleep 3
            }
            crashcore=meta
            custcorelink=''
            getcore
            break
            ;;
        2)
            crashcore=singboxr
            custcorelink=''
            getcore
            break
            ;;
        3)
            crashcore=singbox
            custcorelink=''
            getcore
            break
            ;;
        4)
            crashcore=clash
            custcorelink=''
            getcore
            break
            ;;
        5)
            setziptype
            ;;
        6)
            setcustcore
            ;;
        7)
            getcore
            break
            ;;
        9)
            setcpucore
            break
            ;;
        *)
            errornum
            sleep 1
            break
            ;;
        esac
    done
}

# Database
getgeo(){ # Download Geo files
	# Generate link
	echo "-----------------------------------------------"
	echo "Getting database files from server..."
	get_bin "$TMPDIR"/${geoname} bin/geodata/$geotype
	if [ "$?" = "1" ];then
		echo "-----------------------------------------------"
		echo -e "\033[31mFile download failed!\033[0m"
		error_down
	else
		echo "$geoname" | grep -Eq '.mrs|.srs|.tar.gz' && {
			geofile='ruleset/'
			[ ! -d "$BINDIR"/ruleset ] && mkdir -p "$BINDIR"/ruleset
		}
		if echo "$geoname" | grep -Eq '.tar.gz';then
			tar -zxf "$TMPDIR"/${geoname} ${tar_para} -C "$BINDIR"/${geofile} > /dev/null
			[ $? -ne 0 ] && echo "File decompression failed!" && rm -rf "$TMPDIR"/${geoname} && exit 1
			rm -rf "$TMPDIR"/${geoname}
		else
			mv -f "$TMPDIR"/${geoname} "$BINDIR"/${geofile}${geoname}
		fi
		echo "-----------------------------------------------"
		echo -e "\033[32m$geotype database downloaded successfully!\033[0m"
		geo_v="$(echo $geotype | awk -F "." '{print $1}')_v"
		setconfig $geo_v $GeoIP_v
	fi
	sleep 1
}

getcustgeo(){
	echo "-----------------------------------------------"
	echo "Getting database file..."
	webget "$TMPDIR"/$geoname $custgeolink
	if [ "$?" = "1" ];then
		echo "-----------------------------------------------"
		echo -e "\033[31mFile download failed!\033[0m"
		error_down
	else
		echo "$geoname" | grep -Eq '.mrs|.srs' && {
			geofile='ruleset/'
			[ ! -d "$BINDIR"/ruleset ] && mkdir -p "$BINDIR"/ruleset
		}
		mv -f "$TMPDIR"/${geoname} "$BINDIR"/${geofile}${geoname}
		echo "-----------------------------------------------"
		echo -e "\033[32m$geotype database downloaded successfully!\033[0m"
	fi
	sleep 1
}

checkcustgeo() {
    while true; do
        [ "$api_tag" = "latest" ] && api_url=latest || api_url="tags/$api_tag"
        [ ! -s "$TMPDIR"/geo.list ] && {
            echo -e "\033[32mSearching for updatable database files!\033[0m"
            webget "$TMPDIR"/github_api https://api.github.com/repos/${project}/releases/${api_url}
            release_tag=$(cat "$TMPDIR"/github_api | grep '"tag_name":' | awk -F '"' '{print $4}')
            cat "$TMPDIR"/github_api | grep "browser_download_url" | grep -oE 'releases/download.*' | grep -oiE 'geosite.*\.dat"$|country.*\.mmdb"$|.*.mrs|.*.srs' | sed 's|.*/||' | sed 's/"//' >"$TMPDIR"/geo.list
            rm -rf "$TMPDIR"/github_api
        }
        if [ -s "$TMPDIR"/geo.list ]; then
            echo -e "Select database file to update:"
            echo "-----------------------------------------------"
            cat "$TMPDIR"/geo.list | awk '{print " "NR" "$1}'
            echo -e " 0 Back to upper menu"
            echo "-----------------------------------------------"
            read -p "Enter number > " num
            case "$num" in
            "" | 0)
                break
                ;;
            [1-99])
                if [ "$num" -le "$(wc -l <"$TMPDIR"/geo.list)" ]; then
                    geotype=$(sed -n "$num"p "$TMPDIR"/geo.list)
                    [ -n "$(echo $geotype | grep -oiE 'GeoSite.*dat')" ] && geoname=GeoSite.dat
                    [ -n "$(echo $geotype | grep -oiE 'Country.*mmdb')" ] && geoname=Country.mmdb
                    [ -n "$(echo $geotype | grep -oiE '.*(.srs|.mrs)')" ] && geoname=$geotype
                    custgeolink=https://github.com/${project}/releases/download/${release_tag}/${geotype}
                    getcustgeo
                else
                    errornum
                    sleep 1
                    break
                fi
                ;;
            *)
                errornum
                sleep 1
                beak
                ;;
            esac
        else
            echo -e "\033[31mSearch failed, try after starting service!\033[0m"
            sleep 1
        fi
    done
}

# Download custom database files
setcustgeo() {
	while true; do
		rm -rf "$TMPDIR"/geo.list
		echo "-----------------------------------------------"
		echo -e "\033[36mDatabases here are from web collections, thanks to developers!\033[0m"
		echo -e "\033[32mClick or copy links to visit project pages for details!\033[0m"
		echo -e "\033[31mCustom DB does not support tasks or small flash mode!\033[0m"
		echo -e "\033[33mIf network error occurs, start ShellCrash first!\033[0m"
		echo -e "\033[0mSelect database project source:\033[0m"
		echo "-----------------------------------------------"
		echo -e " 1 \033[36;4mhttps://github.com/MetaCubeX/meta-rules-dat\033[0m (Clash/Mihomo Only)"
		echo -e " 2 \033[36;4mhttps://github.com/DustinWin/ruleset_geodata\033[0m (Clash/Mihomo Only)"
		echo -e " 3 \033[36;4mhttps://github.com/DustinWin/ruleset_geodata\033[0m (SingBox-srs Only)"
		echo -e " 4 \033[36;4mhttps://github.com/DustinWin/ruleset_geodata\033[0m (Mihomo-mrs Only)"
		echo -e " 5 \033[36;4mhttps://github.com/Loyalsoldier/geoip\033[0m (Clash-GeoIP Only)"
		echo "-----------------------------------------------"
		echo -e " 9 \033[33mCustom Database Link \033[0m"
		echo -e " 0 Back to upper menu"
		read -p "Enter number > " num
		case "$num" in
		""|0)
			break
		;;
		1)
			project=MetaCubeX/meta-rules-dat
			api_tag=latest
			checkcustgeo
		;;
		2)
			project=DustinWin/ruleset_geodata
			api_tag=mihomo-geodata
			checkcustgeo
		;;
		3)
			project=DustinWin/ruleset_geodata
			api_tag=sing-box-ruleset
			checkcustgeo
		;;
		4)
			project=DustinWin/ruleset_geodata
			api_tag=mihomo-ruleset
			checkcustgeo
		;;
		5)
			project=Loyalsoldier/geoip
			api_tag=latest
			checkcustgeo
		;;
		9)
			read -p "Enter custom DB link > " link
			[ -n "$link" ] && custgeolink="$link"
			getgeo
		;;
		*)
			errornum
			sleep 1
			break
		;;
		esac
	done
}
setgeo() {
	while true; do
		. $CFG_PATH > /dev/null
		[ -n "$cn_mini_v" ] && geo_type_des=Lite || geo_type_des=Global
		echo "-----------------------------------------------"
		echo -e "\033[36mSelect Geo database to update:\033[0m"
		echo -e "\033[36mMihomo and SingBox DB files are not compatible\033[0m"
		echo -e "Latest online version (Daily Sync): \033[32m$GeoIP_v\033[0m"
		echo "-----------------------------------------------"
		echo -e " 1 CN-IP Bypass list (~0.1mb)	\033[33m$china_ip_list_v\033[0m"
		echo -e " 2 CN-IPV6 Bypass list (~30kb)	\033[33m$china_ipv6_list_v\033[0m"
		echo "-----------------------------------------------"
		echo -e " 3 Mihomo Lite GeoIP_cn (~0.1mb)	\033[33m$cn_mini_v\033[0m"
		echo -e " 4 Mihomo Full GeoSite (~5mb)	\033[33m$geosite_v\033[0m"
		echo "-----------------------------------------------"
		echo -e " 5 Mihomo-mrs Common Pack (~1mb, only if needed)"
		echo -e " 6 Singbox-srs Common Pack (~0.8mb, only if needed)"
		echo "-----------------------------------------------"
		echo -e " 8 \033[32mCustom Database Files\033[0m"
		echo -e " 9 \033[31mCleanup Database Files\033[0m"
		echo " 0 Back to upper menu"
		echo "-----------------------------------------------"
		read -p "Enter number > " num
		case "$num" in
		""|0)
			break
		;;
		1)
			geotype=china_ip_list.txt
			geoname=cn_ip.txt
			getgeo
		;;
		2)
			geotype=china_ipv6_list.txt
			geoname=cn_ipv6.txt
			getgeo
		;;
		3)
			geotype=cn_mini.mmdb
			geoname=Country.mmdb
			getgeo
		;;
		4)
			geotype=geosite.dat
			geoname=GeoSite.dat
			getgeo
		;;
		5)
			geotype=mrs.tar.gz
			geoname=mrs.tar.gz
			getgeo
		;;
		6)
			geotype=srs.tar.gz
			geoname=srs.tar.gz
			getgeo
		;;
		8)
			setcustgeo
		;;
		9)
			echo "-----------------------------------------------"
			echo -e "\033[33mThis will clear all DB files in $CRASHDIR and /ruleset!\033[0m"
			echo -e "\033[36mFiles will auto-download on next service start~\033[0m"
			echo "-----------------------------------------------"
			read -p "Confirm cleanup? [1/0] > " res
			[ "$res" = '1' ] && {
				for file in cn_ip.txt cn_ipv6.txt Country.mmdb GeoSite.dat geoip.db geosite.db;do
					rm -rf $CRASHDIR/$file
				done
				for var in Country_v cn_mini_v china_ip_list_v china_ipv6_list_v geosite_v geoip_cn_v geosite_cn_v mrs_geosite_cn_v srs_geoip_cn_v srs_geosite_cn_v mrs_v srs_v;do
					setconfig $var
				done
				rm -rf $CRASHDIR/ruleset/*
				echo -e "\033[33mAll database files cleaned!\033[0m"
				sleep 1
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

# Dashboard
getdb() {
    dblink="${update_url}/"
    echo "-----------------------------------------------"
    echo "Connecting to server for installation files..."
    get_bin "$TMPDIR"/clashdb.tar.gz bin/dashboard/${db_type}.tar.gz
    if [ "$?" = "1" ]; then
        echo "-----------------------------------------------"
        echo -e "\033[31mFile download failed!\033[0m"
        echo "-----------------------------------------------"
        error_down
        return 1
    else
        echo -e "\033[33mDownload successful, decompressing!\033[0m"
        mkdir -p $dbdir >/dev/null
        tar -zxf "$TMPDIR/clashdb.tar.gz" ${tar_para} -C $dbdir >/dev/null
        [ $? -ne 0 ] && echo "File decompression failed!" && rm -rf "$TMPDIR"/clashfm.tar.gz && exit 1
        # Modify default host and port
        if [ "$db_type" = "clashdb" -o "$db_type" = "meta_db" -o "$db_type" = "zashboard" ]; then
            sed -i "s/127.0.0.1/${host}/g" $dbdir/assets/*.js
            sed -i "s/9090/${db_port}/g" $dbdir/assets/*.js
        elif [ "$db_type" = "meta_xd" ]; then
            sed -i "s/127.0.0.1:9090/${host}:${db_port}/g" $dbdir/_nuxt/*.js
        else
            sed -i "s/127.0.0.1:9090/${host}:${db_port}/g" $dbdir/*.html
        fi
        # Write to config
        setconfig hostdir "'$hostdir'"
        echo "-----------------------------------------------"
        echo -e "\033[32mPanel installed! \033[36mIf not working, use [Ctrl+F5] to force refresh browser!!!\033[0m"
        rm -rf "$TMPDIR"/clashdb.tar.gz
    fi
    sleep 1
}

dbdir() {
    if [ -f /www/clash/CNAME -o -f "$CRASHDIR"/ui/CNAME ]; then
        echo "-----------------------------------------------"
        echo -e "\033[31mDetected local panel already installed!\033[0m"
        echo "-----------------------------------------------"
        read -p "Upgrade/Overwrite installation? [1/0] > " res
        if [ "$res" = 1 ]; then
            rm -rf "$BINDIR"/ui
            [ -f /www/clash/CNAME ] && rm -rf /www/clash && dbdir=/www/clash
            [ -f "$CRASHDIR"/ui/CNAME ] && rm -rf "$CRASHDIR"/ui && dbdir="$CRASHDIR"/ui
            getdb
        else
            echo -e "\033[33mInstallation cancelled!\033[0m"
            return 1
        fi
    elif [ -w /www -a -n "$(pidof nginx)" ]; then
        echo "-----------------------------------------------"
        echo -e "Select panel \033[33minstallation directory:\033[0m"
        echo "-----------------------------------------------"
        echo -e " 1 Install in ${CRASHDIR}/ui"
        echo -e " 2 Install in /www/clash"
        echo "-----------------------------------------------"
        echo " 0 Back to upper menu"
        read -p "Enter number > " num
        case "$num" in
        "" | 0)
            return 0
            ;;
        1)
            dbdir="$CRASHDIR"/ui
            hostdir=": $db_port/ui"
            getdb
            ;;
        2)
            dbdir=/www/clash
            hostdir='/clash'
            getdb
            ;;
        *)
            errornum
            sleep 1
            return 1
            ;;
        esac
    else
        dbdir="$CRASHDIR"/ui
        hostdir=":$db_port/ui"
        getdb
    fi
}

setdb() {
    while true; do
        echo "-----------------------------------------------"
        echo -e "\033[36mInstall local dashboard management panel\033[0m"
        echo -e "\033[32mFaster access and more stable\033[0m"
        echo "-----------------------------------------------"
        echo -e "Select panel \033[33minstall type:\033[0m"
        echo "-----------------Maintained--------------------"
        echo -e " 1 Install \033[32mzashboard panel\033[0m (~2.2mb)"
        echo -e " 2 Install \033[32mMetaXD panel\033[0m (~1.5mb)"
        echo -e " 3 Install \033[32mYacd-Meta modified panel\033[0m (~1.7mb)"
        echo "---------------Maintenance Stopped--------------"
        echo -e " 4 Install \033[32mBase panel\033[0m (~500kb)"
        echo -e " 5 Install \033[32mMeta base panel\033[0m (~800kb)"
        echo -e " 6 Install \033[32mYacd panel\033[0m (~1.1mb)"
        echo "-----------------------------------------------"
        echo -e " 9 Uninstall \033[33mLocal Panel\033[0m"
        echo " 0 Back to upper menu"
        read -p "Enter number > " num
        case "$num" in
        "" | 0)
            break
            ;;
        1)
            db_type=zashboard
            setconfig external_ui_url "https://github.com/Zephyruso/zashboard/releases/latest/download/dist-cdn-fonts.zip"
            dbdir
            ;;
        2)
            db_type=meta_xd
            setconfig external_ui_url "https://raw.githubusercontent.com/juewuy/ShellCrash/update/bin/dashboard/meta_xd.tar.gz"
            dbdir
            ;;
        3)
            db_type=meta_yacd
            dbdir
            ;;
        4)
            db_type=clashdb
            dbdir
            ;;
        5)
            db_type=meta_db
            dbdir
            ;;
        6)
            db_type=yacd
            dbdir
            ;;
        9)
            read -p "Confirm uninstall local panel? (1/0) > " res
            if [ "$res" = 1 ]; then
                rm -rf /www/clash
                rm -rf "$CRASHDIR"/ui
                rm -rf "$BINDIR"/ui
                echo "-----------------------------------------------"
                echo -e "\033[31mPanel uninstalled!\033[0m"
                sleep 1
            fi
            ;;
        *)
            errornum
            sleep 1
            break
            ;;
        esac
    done
}

# Root Certificate
getcrt(){
	echo "-----------------------------------------------"
	echo "Getting installation files from server..."
	get_bin "$TMPDIR"/ca-certificates.crt bin/fix/ca-certificates.crt
	if [ "$?" = "1" ];then
		echo "-----------------------------------------------"
		echo -e "\033[31mFile download failed!\033[0m"
		error_down
	else
		echo "-----------------------------------------------"
		[ "$systype" = 'mi_snapshot' ] && cp -f "$TMPDIR"/ca-certificates.crt $CRASHDIR/tools # Special handling for mirrored devices
		[ -f $openssldir/certs ] && rm -rf $openssldir/certs # Delete if certs is a file not a directory
		mkdir -p $openssldir/certs
		mv -f "$TMPDIR"/ca-certificates.crt $crtdir
		webget /dev/null https://baidu.com echooff rediron skipceroff
		if [ "$?" = "1" ];then
			export CURL_CA_BUNDLE=$crtdir
			echo "export CURL_CA_BUNDLE=$crtdir" >> /etc/profile
		fi
		echo -e "\033[32mCertificate installed successfully!\033[0m"
		sleep 1
	fi
}
setcrt(){
	openssldir="$(openssl version -d 2>&1 | awk -F '"' '{print $2}')"
	if [ -d "$openssldir/certs/" ];then
 		crtdir="$openssldir/certs/ca-certificates.crt"
   	else
    		crtdir="/etc/ssl/certs/ca-certificates.crt"
 	fi
	if [ -n "$openssldir" ];then
		echo "-----------------------------------------------"
		echo -e "\033[36mInstall/Update Local Root Certificates (ca-certificates.crt)\033[0m"
		echo -e "\033[33mUsed to solve cert validation and x509 errors\033[0m"
		echo -e "\033[31mDo not use if no such issues!\033[0m"
		echo "-----------------------------------------------"
		[ -f "$crtdir" ] && echo -e "\033[33mSystem already has root cert file ($crtdir)!\033[0m\n-----------------------------------------------"
		read -p "Overwrite update? (1/0) > " res

		if [ -z "$res" ];then
			errornum
		elif [ "$res" = '0' ]; then
			i=
		elif [ "$res" = '1' ]; then
			getcrt
		else
			errornum
		fi
	else
		echo "-----------------------------------------------"
		echo -e "\033[33mDevice might not have openssl, cannot install cert file!\033[0m"
		sleep 1
	fi
}

# Save configuration
saveserver() {
	setconfig update_url "'$update_url'"
	setconfig url_id $url_id
	setconfig release_type $release_type
	version_new=''
	echo "-----------------------------------------------"
	echo -e "\033[32mSource address switched successfully!\033[0m"
}

# Installation Source
setserver() {
	while true; do
		[ -z "$release_type" ] && release_name=Unspecified
		[ -n "$release_type" ] && release_name="$release_type(Rollback)"
		[ "$release_type" = stable ] && release_name=Stable
		[ "$release_type" = master ] && release_name=Beta
		[ "$release_type" = dev ] && release_name=Dev
		[ -n "$url_id" ] && url_name=$(grep "$url_id" "$CRASHDIR"/configs/servers.list 2>/dev/null | awk '{print $2}') || url_name="$update_url"
	
		echo "-----------------------------------------------"
		echo -e "\033[30;47mSwitch ShellCrash Version and Update Source\033[0m"
		echo -e "Current Version: \033[4;33m$release_name\033[0m Current Source: \033[4;32m$url_name\033[0m"
		echo "-----------------------------------------------"
		grep -E "^1|$release_name" "$CRASHDIR"/configs/servers.list | awk '{print " "NR" "$2}'
		echo "-----------------------------------------------"
		echo -e " a Switch to \033[32mStable-stable\033[0m"
		echo -e " b Switch to \033[36mPublic Test-master\033[0m"
		echo -e " c Switch to \033[33mDevelopment-dev\033[0m"
		echo "-----------------------------------------------"
		echo -e " d Custom Source (Local or self-built)"
		echo -e " e \033[31mVersion Rollback\033[0m"
		echo -e " 0 Back to upper menu"
		echo "-----------------------------------------------"
		read -p "Enter letter or number > " num
		case "$num" in
		""|0)
			checkupdate=false
			break
		;;
		[1-99])
			url_id_new=$(grep -E "^1|$release_name" "$CRASHDIR"/configs/servers.list | sed -n "$num"p | awk '{print $1}')
			if [ -z "$url_id_new" ];then
				errornum
				sleep 1
				continue
			elif [ "$url_id_new" -ge 200 ];then
				update_url=$(grep -E "^1|$release_name" "$CRASHDIR"/configs/servers.list | sed -n "$num"p | awk '{print $3}')
				url_id=''
				saveserver
				break
			else
				url_id=$url_id_new
				update_url=''
				saveserver
				break
			fi
			unset url_id_new
		;;
		a)
			release_type=stable
			[ -z "$url_id" ] && url_id=101
			saveserver
		;;
		b)
			release_type=master
			[ -z "$url_id" ] && url_id=101
			saveserver
		;;
		c)
			echo "-----------------------------------------------"
			echo -e "\033[33mDev version is not fully tested and may contain many bugs!!!\033[0m"
			echo -e "\033[36mIf you don't have patience or testing experience, do not use!\033[0m"
			echo -e "Please join our discussion group: \033[32;4mhttps://t.me/ShellClash\033[0m"
			read -p "Switch to dev version anyway? (1/0) > " res
			if [ "$res" = 1 ];then
				release_type=dev
				[ -z "$url_id" ] && url_id=101
				saveserver
			fi
		;;
		d)
			echo "-----------------------------------------------"
			read -p "Enter personal source path > " update_url
			if [ -z "$update_url" ];then
				echo "-----------------------------------------------"
				echo -e "\033[31mInput cancelled, returning to menu\033[0m"
			else
				url_id=''
				release_type=''
				saveserver
			fi
		;;
		e)
			echo "-----------------------------------------------"
			if [ -n "$url_id" ] && [ "$url_id" -lt 200 ];then
				echo -ne "\033[32mFetching version info!\033[0m\r"
				get_bin "$TMPDIR"/release_version bin/release_version
				if [ "$?" = "0" ];then
					echo -e "\033[31mSelect stable version to roll back to:\033[0m"
					cat "$TMPDIR"/release_version | awk '{print " "NR" "$1}'
					echo -e " 0 Back to upper menu"
					read -p "Enter number > " num
					if [ -z "$num" -o "$num" = 0 ]; then
						continue
					elif [ $num -le $(cat "$TMPDIR"/release_version 2>/dev/null | awk 'END{print NR}') ]; then
						release_type=$(cat "$TMPDIR"/release_version | awk '{print $1}' | sed -n "$num"p)
						update_url=''
						saveserver
					else
						echo "-----------------------------------------------"
						errornum
						sleep 1
						continue
					fi
				else
					echo "-----------------------------------------------"
					echo -e "\033[31mRollback info failed, try another source!\033[0m"
					sleep 1
					continue
				fi
				rm -rf "$TMPDIR"/release_version
			else
				echo -e "\033[31mCurrent source does not support rollback, try another!\033[0m"
				sleep 1
				continue
			fi
		;;
		*)
			errornum
			sleep 1
			break
		;;
		esac
	done
}
