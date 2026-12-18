#!/bin/bash

# OP编译
# Copyright (c) 2019-2024 smallprogram
#
# This is free software, licensed under the MIT License.
# See /LICENSE for more information.
#
# https://github.com/smallprogram/OpenWrtAction
# File: wsl2op_function.sh
# Description: WSL automatically compiles Openwrt script code

source "$(dirname "${BASH_SOURCE[0]}")/compile_script/config_path.sh"

Func_LogMessage() {
    Begin="\033[1;96m"
    End="\033[0m"

    if [ ! -n "$isChinese" ]; then
        echo -e "${Begin}$1${End}"
    else
        echo -e "${Begin}$2${End}"
    fi
}

Func_LogSuccess() {
    Begin="\033[1;92m"
    End="\033[0m"

    if [ ! -n "$isChinese" ]; then
        echo -e "${Begin}$1${End}"
    else
        echo -e "${Begin}$2${End}"
    fi
}

Func_LogError() {
    Begin="\033[1;91m"
    End="\033[0m"

    if [ ! -n "$isChinese" ]; then
        echo -e "${Begin}$1${End}"
    else
        echo -e "${Begin}$2${End}"
    fi
}



# 编译时间函数 打印编译日志内容并计算输出总耗时
# ==========================================
# 参  数: $1 - 编译日志的绝对路径
# ==========================================
Func_Show_Compile_Time() {
    # 接收传入的文件路径参数
    local log_file="$1"

    # 1. 检查文件是否存在
    if [ ! -f "$log_file" ]; then
        echo "错误：找不到文件 $log_file"
        return 1 # 在函数中使用 return 而不是 exit，避免中断整个主脚本
    fi

    # 2. 打印文件内容
    echo "================ 编译时间日志内容 ================"
    cat "$log_file"
    echo "=============================================="
    echo ""

    # 3. 提取时间字符串
    local start_str=$(grep "开始时间" "$log_file" | sed 's/开始时间//')
    local end_str=$(grep "结束时间" "$log_file" | sed 's/结束时间//')

    # 异常处理：确保成功提取到了时间
    if [ -z "$start_str" ] || [ -z "$end_str" ]; then
        echo "错误：日志格式不匹配，未能提取到完整的开始或结束时间。"
        return 1
    fi

    # 4. 将时间格式转换
    local start_fmt=$(echo "$start_str" | sed -E 's/([0-9]{4}-[0-9]{2}-[0-9]{2})-([0-9]{2})-([0-9]{2})-([0-9]{2})/\1 \2:\3:\4/')
    local end_fmt=$(echo "$end_str" | sed -E 's/([0-9]{4}-[0-9]{2}-[0-9]{2})-([0-9]{2})-([0-9]{2})-([0-9]{2})/\1 \2:\3:\4/')

    # 5. 转换为 Unix 时间戳 (秒)
    local start_ts=$(date -d "$start_fmt" +%s)
    local end_ts=$(date -d "$end_fmt" +%s)

    # 6. 计算时间差
    local diff=$((end_ts - start_ts))

    # 7. 计算小时、分钟、秒
    local hours=$((diff / 3600))
    local minutes=$(((diff % 3600) / 60))
    local seconds=$((diff % 60))

    # 8. 格式化输出
    if [ "$hours" -gt 0 ]; then
        echo ">> 编译总耗时: ${hours}小时 ${minutes}分钟 ${seconds}秒"
    else
        echo ">> 编译总耗时: ${minutes}分钟 ${seconds}秒"
    fi
}


Func_Copy_Backgroundfiles() {
    local is_wsl2op=$1
    local platform_config=$2
    local platform="${platform_config%%.config}"

    # Func_LogMessage "开始执行背景文件生成脚本" "Start executing copy background files script"
    # sleep 1s

    # bash ../OpenWrtAction/compile_script/step04_copy_backgroundfiles.sh "$is_wsl2op" "$platform"

    # Func_LogSuccess "背景文件生成脚本执行完成" "copy background files script execution completed"
    # sleep 2s
}

# Func_ZH_CN_Init(){
#     sed -i '/^# .*zh-cn.* is not set$/ { s/^# //; s/ is not set$/=y/ }' "$1"
# }

#GIT设置
Func_GitSetting() {
    git config --global user.email "${git_email}"
    git config --global user.name "${git_user}"
    export GIT_SSL_NO_VERIFY=1
}

#GIT源码时间同步git日志函数
Func_SyncCodeToGitLogTime(){
    cd /home/${user_name}/${openwrt_dir}
    find . -name ".git" -type d | while read gitdir; do
        repo_dir=$(dirname "$gitdir")
        Func_LogSuccess "-> 正在处理 Git 仓库:${repo_dir}" "-> Processing Git repository:${repo_dir}"
        cd "/home/${user_name}/${openwrt_dir}/$repo_dir"
        git log --format=%at --name-only | perl -ane '
        if (/^(\d+)$/) { $t = $1; }
        elsif (/^(\S+)$/) {
            $f = $1;
            if (-e $f && !-d $f && !$seen{$f}) {
            utime($t, $t, $f);
            $seen{$f} = 1;
            }
        }
        '
        cd /home/${user_name}/${openwrt_dir}
    done
    
    # find /home/${user_name}/${openwrt_dir}/dl -type f | xargs -r touch -t 200001010000
    # Func_LogSuccess "-> 处理DL目录时间戳完成" "-> Git repository processing completed"
}

# 编译报错检查函数
Func_Check_Compile_Error() {
    local is_compile_error=$1
    local messages=$2

    if [ "$is_compile_error" -ne 0 ]; then
        Func_LogError "${messages},的编译状态:${is_compile_error}" "${messages}，Compile Status Code:${is_complie_error}"
        exit $1
    else
        Func_LogSuccess "${messages},的编译状态:${is_compile_error}" "${messages}，Compile Status Code:${is_complie_error}"
    fi
}

# config文件夹的config文件列表函数
Func_ConfigList() {
    key=0
    for conf in ${config_list[*]}; do
        key=$((${key} + 1))
        echo "$key: $conf"
        # echo "129 key的值："$key
    done
    read -t $timer configNameInp
    if [ ! -n "$configNameInp" ]; then
        i=1
        for context in ${config_list[*]}; do
            if [[ $context == $config_name ]]; then
                break
            fi
            i=$((${i} + 1))
            # echo "142 i的值："$i
        done
        configNameInp=$i
        # echo "145 configNameInp的值："$configNameInp
        Func_LogError "输入超时使用默认值$config_name" "Use the default value $config_name for input timeout"
    else
        if [[ $configNameInp -ge 1 && $configNameInp -le $key ]]; then
            config_name=${config_list[$(($configNameInp - 1))]}
            openwrt_dir=${openwrt_dir_front}_${openwrt_branch}_${config_name}
            # echo $configNameInp
            # echo $configName
        fi
    fi
}

#清理日志文件夹函数
Func_CleanLogFolder() {
    if [ -d "/home/${user_name}/${log_folder_name}" ]; then
        Func_LogMessage "是否清理存储超过$clean_day天的日志文件，默认删除，如果录入任意值不删除" "Whether to clean up the log files stored for more than $clean_day days, delete by default, if you enter any value, it will not be deleted"
        Func_LogMessage "将会在$timer秒后自动选择默认值" "The default value will be automatically selected after $timer seconds"
        read -t $timer isclean
        if [ ! -n "$isclean" ]; then
            cd /home/${user_name}/${log_folder_name}
            find -mtime +$clean_day -type d | xargs rm -rf
            find -mtime +$clean_day -type f | xargs rm -rf
            Func_LogSuccess "清理成功" "Cleaned up successfully"
        else
            Func_LogSuccess "OK，不清理超过$clean_day天的日志文件" "OK, do not clean up log files older than $clean_day"
        fi
    fi

}

# 同步源码函数
Func_SyncGitSource(){
    echo
    Func_LogMessage "开始同步源码...." "Start to synchronize source code..."
    sleep 2s

    cd /home/${user_name}




    if [ ! -d "/home/${user_name}/${openwrt_dir}" ]; then
        git clone -b ${openwrt_branch} --single-branch $openwrt_source  ${openwrt_dir}
        cd /home/${user_name}
        is_first_compile=1
    else
        cd ${openwrt_dir}
        
        git fetch --prune origin

        git reset --hard origin/${openwrt_branch}


        cd /home/${user_name}
        is_first_compile=0
    fi
}

# make clean函数
Func_CleanCompile(){
    # CheckUpdate
    cd /home/${user_name}/${openwrt_dir}
    begin_date=开始时间$(date "+%Y-%m-%d-%H-%M-%S")
    folder_name=log_Compile_${config_name}_$(date "+%Y-%m-%d-%H-%M-%S")
    Func_LogMessage "是否启用Clean编译，如果不输入任何值默认否，输入任意值启用Clean编译，Clean操作适用于大版本更新" "Whether to enable Clean compilation, if you do not enter any value, the default is No, enter any value to enable Clean compilation, Clean operation is suitable for major version updates"
    Func_LogMessage "将会在$timer秒后自动选择默认值" "The default value will be automatically selected after $timer seconds"
    read -t $timer is_clean_compile
    if [ ! -n "$is_clean_compile" ]; then
        Func_LogMessage "不执行Clean操作 " "OK, do not execute Clean operation "
    else
        Func_LogMessage "配置为Clean编译。执行Clean操作" "OK, configure for Clean compilation."
        # make clean
        # make dirclean
        make distclean
        Func_LogSuccess "执行Clean操作完毕，准备开始编译" "Ready to compile"
        sleep 1s
    fi
    Func_LogMessage "创建编译日志文件夹/home/${user_name}/${log_folder_name}/${folder_name}" "Create compilation log folder /home/${user_name}/${log_folder_name}/${folder_name}"
    sleep 1s

    mkdir -p /home/${user_name}/${log_folder_name}
    mkdir -p /home/${user_name}/${log_folder_name}/${folder_name}

    echo -e $begin_date >/home/${user_name}/${log_folder_name}/${folder_name}/Func_Main6_Compile_Time-git_log.log

    Func_LogSuccess "编译日志文件夹创建成功" "The compilation log folder was created successfully"
    sleep 1s
    Func_LogMessage "开始编译！！" "Start compiling! !"
    sleep 1s
}

# DIY1 Script函数
Func_DIY1_Script() {
    cd /home/${user_name}/${openwrt_dir}
    Func_LogMessage "开始执行DIY1设置脚本" "Start executing the DIY1 setup script"
    sleep 1s

    bash ../OpenWrtAction/$diy_script_1

    Func_LogSuccess "DIY1脚本执行完成" "DIY script execution completed"
    sleep 2s
}

# feeds更新函数，防止feeds force push导致feeds无法更新
Func_FeedsUpdate() {
    cd /home/${user_name}/${openwrt_dir}

    Func_LogMessage "是否清理feeds，如果不输入任何值默认否，输入任意值清理feeds" "Whether to clean up feeds. If no value is entered, the default is "no". If any value is entered, the feeds are cleaned up."
    Func_LogMessage "将会在$timer秒后自动选择默认值" "The default value will be automatically selected after $timer seconds"
    read -t $timer is_clean_feeds
    if [ ! -n "$is_clean_feeds" ]; then
        Func_LogSuccess "OK，不清理feeds " "OK, do not clean up feeds"
    else
        Func_LogMessage "开始clean feeds...." "begin update feeds...."
        ./scripts/feeds clean
    fi
    echo


    Func_LogMessage "强制同步 feeds 到远程最新状态..." "Force syncing feeds to latest remote..."

    for d in feeds/*; do
        if [ -d "$d/.git" ]; then
            echo "Syncing feed: $d"

            # 清理过时引用 + 拉取最新
            git -C "$d" fetch --prune origin

            # 强制重置到当前分支的远程最新版本（@{u} 是 upstream 的简写）
            git -C "$d" reset --hard @{u}

            # 彻底清理残留文件（-x 会连 .gitignore 里的也删掉，更干净）
            git -C "$d" clean -fdx
        fi
    done

    Func_LogMessage "开始 update feeds..." "Updating feeds..."
    sleep 1
    ./scripts/feeds update -a | tee -a /home/${user_name}/${log_folder_name}/${folder_name}/Func_Main1_feeds_update-git_log.log
    echo
}

Func_FeedsInstall() {
    cd /home/${user_name}/${openwrt_dir}

    Func_LogMessage "开始 update -i feeds..." "update -i feeds ..."
    sleep 1
    ./scripts/feeds update -i | tee -a /home/${user_name}/${log_folder_name}/${folder_name}/Func_Main1_feeds_update-i-git_log.log
    echo

    Func_LogMessage "开始安装feeds..." "Starting to install feeds..."
    sleep 1
    ./scripts/feeds install -a | tee -a /home/${user_name}/${log_folder_name}/${folder_name}/Func_Main2_feeds_install-git_log.log
    echo
}

# DIY2 Script函数
Func_DIY2_Script() {
    cd /home/${user_name}/${openwrt_dir}
    Func_LogMessage "开始执行DIY2设置脚本" "Start executing the DIY2 setup script"
    sleep 1s

    bash ../OpenWrtAction/$diy_script_2

    Func_LogSuccess "DIY2脚本执行完成" "DIY script execution completed"
    sleep 2s
}


Func_DIY3_Script() {
    cd /home/${user_name}/${openwrt_dir}
    Func_LogMessage "开始执行DIY3设置脚本" "Start executing the DIY3 setup script"
    sleep 1s

    bash ../OpenWrtAction/$diy_script_3

    Func_LogSuccess "DIY3脚本执行完成" "DIY script execution completed"
    sleep 2s
}

# make defconfig函数
Func_Defconfig(){
    cd /home/${user_name}/${openwrt_dir}
    # 获取第一个参数：是否从源注入配置
    local inject_from_source=$1
    echo
    # 判断是否执行注入操作
    if [ "$inject_from_source" = "true" ]; then
        Func_LogMessage "开始将OpenwrtAction中config文件夹下的${config_name}注入源码中..." "Start to inject ${config_name} under the config folder in OpenwrtAction into source code..."
        sleep 2s
        local seed_path
        seed_path=$(Get_Seed_Path "${openwrt_dir_front}" "${config_name}")
        if [ "$is_use_seed" = "true" ] && [ -f "$seed_path" ]; then
            Func_LogMessage "使用对应的seed生成全新的config..." "Generate a brand-new config from the matching seed..."
            cp -a "$seed_path" "/home/${user_name}/${openwrt_dir}/.config"
        else
            cp -a "$(Get_Config_Path "${openwrt_dir_front}" "${config_name}")" "/home/${user_name}/${openwrt_dir}/.config"
        fi
    else
        Func_LogMessage "跳过配置注入，直接使用现有配置。" "Skipping config injection, using existing configuration."
    fi

    cp -a /home/${user_name}/${openwrt_dir}/.config /home/${user_name}/${log_folder_name}/${folder_name}/.config_old
    # echo -e "\nCONFIG_ALL=y" >> .config

    # echo -e "\nCONFIG_ALL_NONSHARED=y" >> .config

    Func_LogMessage "开始执行make defconfig!" "Start to execute make defconfig!"
    sleep 1s
    rm -rf tmp/
    make defconfig | tee -a /home/${user_name}/${log_folder_name}/${folder_name}/Func_Main3_make_defconfig-git_log.log

    # 用seed生成的config经过defconfig后，更新仓库中的现有config
    if [ "$is_use_seed" = "true" ] && [ "$inject_from_source" = "true" ]; then
        cp -a /home/${user_name}/${openwrt_dir}/.config "$(Get_Config_Path "${openwrt_dir_front}" "${config_name}")"
        if [ -n "$(git -C /home/${user_name}/OpenWrtAction status -s)" ]; then
            git -C /home/${user_name}/OpenWrtAction add .
            git -C /home/${user_name}/OpenWrtAction commit -m "update $config_name from seed by local bash"
            git -C /home/${user_name}/OpenWrtAction push origin
            Func_LogSuccess "已将seed生成的config同步回OpenwrtAction" "The config generated from seed has been synchronized back to OpenwrtAction"
        fi
    fi

    # 判定变量${openwrt_dir_front}等于openwrt，如果是openwrt则执行diy-part4.sh脚本，安装rustdesk-server
    if [ "${openwrt_dir_front}" == "openwrt" ]; then
        source "/home/${user_name}/OpenWrtAction/diy_script/openwrt_diy/diy-part4.sh"
        install_rustdesk_server
    fi

    cp -a /home/${user_name}/${openwrt_dir}/.config /home/${user_name}/${log_folder_name}/${folder_name}/.config_new
    diff /home/${user_name}/${log_folder_name}/${folder_name}/.config_old /home/${user_name}/${log_folder_name}/${folder_name}/.config_new -y -W 200 >/home/${user_name}/${log_folder_name}/${folder_name}/.config_diff

    if [ -n "$is_only_update_source" ]; then
        Func_LogSuccess "make defconfig 执行完成，已选择仅更新源码，不进行编译" "make defconfig completed. Only update source code was selected, skipping compilation"
        exit 0
    fi
}

# make Compile Base (Tools, Toolchain, Kernel, LongTime Packages)
# Func_MakeBase(){
#     # cd /home/${user_name}/${openwrt_dir}
#     Func_LogMessage "开始执行make base!" "Start to execute make base!"
#     sleep 1s

#     echo "==== 1. 下载系统工具源码 ===="
#     time make tools/download -j8 || exit 1
#     echo "==== 1. 编译系统工具 ===="
#     time make tools/compile -j$(nproc) || exit 1

#     echo "==== 2. 下载交叉工具链源码 ===="
#     time make toolchain/download -j8 || exit 1
#     echo "==== 2. 编译交叉工具链 ===="
#     time make toolchain/compile -j$(nproc) || exit 1

#     # echo "==== 3. 下载 Linux 内核源码 ===="
#     # time make target/download -j8 || exit 1
#     # echo "==== 3. 编译 Linux 内核 ===="
#     # time make target/compile -j$(nproc) || exit 1

#     echo "==== 4. 下载长期存在的包源码 ===="
#     LONG_TIME_TARGETS=(
#         "package/feeds/packages/golang/host/download"
#         "package/feeds/packages/rust/host/download"
#         "package/feeds/packages/ruby/host/download"
#         "package/libs/gettext-full/host/download"
#     )
#     for target in "${LONG_TIME_TARGETS[@]}"; do
#         echo "==== 4. 下载${target}包 ===="
#         time make $target -j8 || exit 1
#         echo "==== 4. 编译${target}包 ===="
#         time make $target -j$(nproc) || exit 1
#     done

#     echo "==== 局部下载编译完成！ ===="
#     is_complie_error=${PIPESTATUS[0]}
#     Func_Check_Compile_Error "$is_complie_error" "make base"
# }

# make download函数
Func_MakeDownload() {
    cd /home/${user_name}/${openwrt_dir}
    Func_LogMessage "开始执行make download!" "Start to execute make download!"
    sleep 1s
    make -j$(nproc) download | tee -a /home/${user_name}/${log_folder_name}/${folder_name}/Func_Main4_make_download-git_log.log
    is_complie_error=${PIPESTATUS[0]}
    Func_Check_Compile_Error "$is_complie_error" "make download"

    Func_LogMessage "开始清理download残留!" "Start cleaning up download residue!"
    # find dl -mindepth 1 -type d -exec rm -rf {} \;
    # find dl -size -1024c -exec ls -l {} \;
    # find dl -size -1024c -exec rm -f {} \;
}

# make toolchain函数
Func_MakeToolchain() {
    cd /home/${user_name}/${openwrt_dir}
    echo
    Func_LogMessage "开始make toolchain." "Begin make toolchain"
    sleep 2s
    echo
    if [[ $sysenv == 1 ]]; then
        Func_LogMessage "是否启用单线程编译，如果不输入任何值默认否，输入任意值启用单线程编译" "Whether to enable single-threaded compilation, if you do not enter any value, the default is No, enter any value to enable single-threaded compilation"
        Func_LogMessage "将会在$timer秒后自动选择默认值" "The default value will be automatically selected after $timer seconds"
        read -t $timer is_single_compile
        if [ ! -n "$is_single_compile" ]; then
            Func_LogSuccess "OK，不执行单线程编译 " "OK, do not perform single-threaded compilation "
            sleep 1s
            # echo "PATH=$wsl_path"
            PATH=$wsl_path make tools/compile -j$(nproc) $is_VS | tee -a /home/${user_name}/${log_folder_name}/${folder_name}/log_Compile2_tools.log
            PATH=$wsl_path make toolchain/compile -j$(nproc) $is_VS | tee -a /home/${user_name}/${log_folder_name}/${folder_name}/log_Compile2_toolchain.log
            is_complie_error=${PIPESTATUS[0]}
        else
            Func_LogSuccess "OK，执行单线程编译。" "OK, execute single-threaded compilation."
            Func_LogMessage "准备开始编译" "Ready to compile"
            sleep 1s
            PATH=$wsl_path make tools/compile -j1 $is_VS | tee -a /home/${user_name}/${log_folder_name}/${folder_name}/log_Compile2_tools.log
            PATH=$wsl_path make toolchain/compile -j1 $is_VS | tee -a /home/${user_name}/${log_folder_name}/${folder_name}/log_Compile2_toolchain.log
            is_complie_error=${PIPESTATUS[0]}
        fi

    else
        Func_LogMessage "是否启用单线程编译，如果不输入任何值默认否，输入任意值启用单线程编译" "Whether to enable single-threaded compilation, if you do not enter any value, the default is No, enter any value to enable single-threaded compilation"
        Func_LogMessage "将会在$timer秒后自动选择默认值" "The default value will be automatically selected after $timer seconds"
        read -t $timer is_single_compile
        if [ ! -n "$is_single_compile" ]; then
            Func_LogSuccess "OK，不执行单线程编译 " "OK, do not perform single-threaded compilation "
            sleep 1s
            # echo "PATH=$wsl_path"
            make tools/compile -j$(nproc) $is_VS | tee -a /home/${user_name}/${log_folder_name}/${folder_name}/log_Compile2_tools.log
            make toolchain/compile -j$(nproc) $is_VS | tee -a /home/${user_name}/${log_folder_name}/${folder_name}/log_Compile2_toolchain.log
            is_complie_error=${PIPESTATUS[0]}
        else
            Func_LogSuccess "OK，执行单线程编译。" "OK, execute single-threaded compilation."
            Func_LogMessage "准备开始编译" "Ready to compile"
            sleep 1s
            make tools/compile -j1 $is_VS | tee -a /home/${user_name}/${log_folder_name}/${folder_name}/log_Compile2_tools.log
            make toolchain/compile -j1 $is_VS | tee -a /home/${user_name}/${log_folder_name}/${folder_name}/log_Compile2_toolchain.log
            is_complie_error=${PIPESTATUS[0]}
        fi
        # $PATH
    fi

    Func_Check_Compile_Error "$is_complie_error" "make toolchain"
}

# make固件函数
Func_MakeFirmware() {
    cd /home/${user_name}/${openwrt_dir}
    Func_LogMessage "开始执行生成固件" "Start to Generate Frimware!"
    sleep 1s
    if [[ $sysenv == 1 ]]; then
        Func_LogMessage "是否启用单线程编译，如果不输入任何值默认否，输入任意值启用单线程编译" "Whether to enable single-threaded compilation, if you do not enter any value, the default is No, enter any value to enable single-threaded compilation"
        Func_LogMessage "将会在$timer秒后自动选择默认值" "The default value will be automatically selected after $timer seconds"
        read -t $timer is_single_compile
        if [ ! -n "$is_single_compile" ]; then
            Func_LogSuccess "OK，不执行单线程编译 " "OK, do not perform single-threaded compilation "
            sleep 1s
            # echo "PATH=$wsl_path"
            if [ ! -n "$is_VS" ]; then
                if [ ! -n "$is_showTime" ]; then
                    PATH=$wsl_path make -j$(nproc) | tee -a /home/${user_name}/${log_folder_name}/${folder_name}/log_Compile6_Generate_Frimware.log
                    is_complie_error=${PIPESTATUS[0]}
                else
                    PATH=$wsl_path stdbuf -oL  make -j$(nproc) | perl -nE 'state $last = time(); $now = time(); chomp; print "[⬆" . ($now - $last) . "s] $_\n"; $last = $now' | tee -a /home/${user_name}/${log_folder_name}/${folder_name}/log_Compile6_Generate_Frimware.log
                    is_complie_error=${PIPESTATUS[0]}
                fi
            else
                PATH=$wsl_path make -j$(nproc) $is_VS | tee -a /home/${user_name}/${log_folder_name}/${folder_name}/log_Compile6_Generate_Frimware.log
                is_complie_error=${PIPESTATUS[0]}
            fi
        else
            Func_LogSuccess "OK，执行单线程编译。" "OK, execute single-threaded compilation."
            Func_LogMessage "准备开始编译" "Ready to compile"
            sleep 1s
            if [ ! -n "$is_VS" ]; then
                if [ ! -n "$is_showTime" ]; then
                    PATH=$wsl_path make -j1 | tee -a /home/${user_name}/${log_folder_name}/${folder_name}/log_Compile6_Generate_Frimware.log
                    is_complie_error=${PIPESTATUS[0]}
                else
                    PATH=$wsl_path stdbuf -oL  make -j1 | perl -nE 'state $last = time(); $now = time(); chomp; print "[⬆" . ($now - $last) . "s] $_\n"; $last = $now' | tee -a /home/${user_name}/${log_folder_name}/${folder_name}/log_Compile6_Generate_Frimware.log
                    is_complie_error=${PIPESTATUS[0]}
                fi               
            else
                PATH=$wsl_path make -j1 $is_VS | tee -a /home/${user_name}/${log_folder_name}/${folder_name}/log_Compile6_Generate_Frimware.log
                is_complie_error=${PIPESTATUS[0]}
            fi
        fi

    else
        Func_LogMessage "是否启用单线程编译，如果不输入任何值默认否，输入任意值启用单线程编译" "Whether to enable single-threaded compilation, if you do not enter any value, the default is No, enter any value to enable single-threaded compilation"
        Func_LogMessage "将会在$timer秒后自动选择默认值" "The default value will be automatically selected after $timer seconds"
        read -t $timer is_single_compile
        if [ ! -n "$is_single_compile" ]; then
            Func_LogSuccess "OK，不执行单线程编译 " "OK, do not perform single-threaded compilation "
            sleep 1s
            if [ ! -n "$is_VS" ]; then
                if [ ! -n "$is_showTime" ]; then
                    make -j$(nproc) | tee -a /home/${user_name}/${log_folder_name}/${folder_name}/log_Compile6_Generate_Frimware.log
                    is_complie_error=${PIPESTATUS[0]}
                else
                    stdbuf -oL  make -j$(nproc) | perl -nE 'state $last = time(); $now = time(); chomp; print "[⬆" . ($now - $last) . "s] $_\n"; $last = $now' | tee -a /home/${user_name}/${log_folder_name}/${folder_name}/log_Compile6_Generate_Frimware.log
                    is_complie_error=${PIPESTATUS[0]}
                fi
            else
                make -j$(nproc) $is_VS | tee -a /home/${user_name}/${log_folder_name}/${folder_name}/log_Compile6_Generate_Frimware.log
                is_complie_error=${PIPESTATUS[0]}
            fi
        else
            Func_LogSuccess "OK，执行单线程编译。" "OK, execute single-threaded compilation."
            Func_LogMessage "准备开始编译" "Ready to compile"
            sleep 1s
            if [ ! -n "$is_VS" ]; then
                if [ ! -n "$is_showTime" ]; then
                    make -j1 | tee -a /home/${user_name}/${log_folder_name}/${folder_name}/log_Compile6_Generate_Frimware.log
                    is_complie_error=${PIPESTATUS[0]}
                else
                    stdbuf -oL  make -j1 | perl -nE 'state $last = time(); $now = time(); chomp; print "[⬆" . ($now - $last) . "s] $_\n"; $last = $now' | tee -a /home/${user_name}/${log_folder_name}/${folder_name}/log_Compile6_Generate_Frimware.log
                    is_complie_error=${PIPESTATUS[0]}
                fi
                
            else
                make -j1 $is_VS | tee -a /home/${user_name}/${log_folder_name}/${folder_name}/log_Compile6_Generate_Frimware.log
                is_complie_error=${PIPESTATUS[0]}
            fi
        fi
        # $PATH
    fi

    Func_Check_Compile_Error "$is_complie_error" "Generate Frimware"

    Func_LogMessage "编译状态:${is_complie_error}" "Compile Status Code:${is_complie_error}"

    Func_LogMessage "make编译结束!" "Make compilation is over!"
    sleep 1s

    end_date=结束时间$(date "+%Y-%m-%d-%H-%M-%S")
    echo -e $end_date >>/home/${user_name}/${log_folder_name}/${folder_name}/Func_Main6_Compile_Time-git_log.log

    Func_Show_Compile_Time "/home/${user_name}/${log_folder_name}/${folder_name}/Func_Main6_Compile_Time-git_log.log"
}

# 编译函数
Func_Compile_Firmware() {
    # 获取第一个参数：是否从源注入配置
    local inject_from_source=$1

    Func_SyncGitSource

    Func_CleanCompile

    Func_DIY1_Script
    
    Func_FeedsUpdate

    Func_DIY2_Script

    Func_FeedsInstall

    Func_DIY3_Script

    Func_Copy_Backgroundfiles "1" "${config_name}"

    Func_Defconfig "$inject_from_source"
    
    Func_MakeDownload

    Func_SyncCodeToGitLogTime

    Func_MakeToolchain

    Func_MakeFirmware
    
    Func_LogMessage "是否拷贝编译固件到${log_folder_name}/${folder_name}下？不输入默认不拷贝，输入任意值拷贝" "Do you want to copy and compile the firmware to ${log_folder_name}/${folder_name}? Don’t copy by default, input any value to copy"
    Func_LogMessage "将会在$timer秒后自动选择默认值" "The default value will be automatically selected after $timer seconds"
    read -t $timer iscopy
    if [ ! -n "$iscopy" ]; then
        Func_LogSuccess "OK，不拷贝" "OK, don't copy"
    else
        Func_LogMessage "开始拷贝" "Start copying"
        cp -a /home/${user_name}/${openwrt_dir}/bin/targets /home/${user_name}/${log_folder_name}/${folder_name}
        Func_LogSuccess "拷贝完成" "Copy completed"
    fi
}

Func_Wsl2Check(){
    echo
    Func_LogMessage "准备就绪，请按照导航选择操作...." "Ready, please follow the navigation options..."
    sleep 2s

    Func_LogMessage "你的编译环境是WSL2并且没有配置appendWindowsPath吗？" "Is your compilation environment WSL2?"
    Func_LogMessage "将会在$timer秒后自动选择默认值" "The default value will be automatically selected after $timer seconds"
    Func_LogError "关于WSL2如何通过配置屏蔽Windows宿主机的环境变量，请参考:https://learn.microsoft.com/zh-cn/windows/wsl/wsl-config ，配置wsl.conf的appendWindowsPath值" "Regarding how WSL2 shields the environment variables of the Windows host through configuration, please refer to: https://learn.microsoft.com/zh-cn/windows/wsl/wsl-config and configure the appendWindowsPath value of wsl.conf"
    Func_LogMessage "1. 是" "1. Yes"
    Func_LogMessage "2. 不是(默认) " "2. NO (default)"
    read -t $timer sysenv
    if [ ! -n "$sysenv" ]; then
        sysenv=1
        Func_LogError "输入超时使用默认值" "Use default value for input timeout"
    fi
    until [[ $sysenv -ge 1 && $sysenv -le 2 ]]; do
        Func_LogMessage "你的编译环境是WSL2并且没有配置appendWindowsPath吗？" "Is your compilation environment WSL2?"
        Func_LogMessage "将会在$timer秒后自动选择默认值" "The default value will be automatically selected after $timer seconds"
        Func_LogError "关于WSL2如何通过配置屏蔽Windows宿主机的环境变量，请参考:https://learn.microsoft.com/zh-cn/windows/wsl/wsl-config ，配置wsl.conf的appendWindowsPath值" "Regarding how WSL2 shields the environment variables of the Windows host through configuration, please refer to: https://learn.microsoft.com/zh-cn/windows/wsl/wsl-config and configure the appendWindowsPath value of wsl.conf"
        Func_LogMessage "1. 是" "1. Yes"
        Func_LogMessage "2. 不是(默认) " "2. NO (default)"
        read -t $timer sysenv
        if [ ! -n "$sysenv" ]; then
            sysenv=1
            Func_LogSuccess "使用默认值" "Use default"
        fi
    done
    echo
}

# 获取远程分支列表并选择分支函数
Func_SelectBranch(){
    # 先从远程获取最新分支列表（不克隆整个仓库）
    Func_LogMessage "正在从远程仓库获取分支列表..." "Fetching branch list from remote repository..."

    branches=$(git ls-remote --heads --sort=-version:refname "$openwrt_source" | awk '{print $2}' | sed 's|^refs/heads/||' | grep -v '^HEAD$')

    if [ -z "$branches" ]; then
        Func_LogMessage "错误：无法获取远程分支列表，请检查网络或仓库 URL。将使用默认分支。" \
                        "Error: Failed to fetch remote branch list. Check network or repository URL. Falling back to default branch."
    else
        # 将分支转为数组
        mapfile -t branch_array <<< "$branches"

        Func_LogMessage "远程仓库可用分支：" "Available branches in remote repository:"
        for i in "${!branch_array[@]}"; do
            Func_LogMessage "$((i+1))) ${branch_array[i]}" "$((i+1))) ${branch_array[i]}"
        done

        Func_LogMessage "" ""  # 空行分隔
        Func_LogMessage "请输入分支编号使用该分支，或直接回车使用默认分支（$openwrt_branch)" \
                        "Enter the branch number to use it, or press Enter directly to use the default branch ($openwrt_branch):"

        read -r choice

        if [ -z "$choice" ]; then
            # 用户直接回车，使用默认
            Func_LogMessage "使用默认分支: $openwrt_branch" "Using default branch: $openwrt_branch"
        elif [[ "$choice" =~ ^[0-9]+$ ]] && [ "$choice" -ge 1 ] && [ "$choice" -le "${#branch_array[@]}" ]; then
            # 用户输入有效编号
            openwrt_branch="${branch_array[$((choice-1))]}"
            Func_LogMessage "选择分支: $openwrt_branch" "Selected branch: $openwrt_branch"
        else
            Func_LogMessage "输入无效，使用默认分支: $openwrt_branch" "Invalid input, using default branch: $openwrt_branch"
        fi
    fi
}

#主函数
Func_Main() {
    # GitSetting
    Func_GitSetting
    # 默认语言中文，其他英文
    echo -e "请选择默认语言，输入任意字符为英文，不输入默认中文"
    echo -e "Please select the default language, enter any character as English, and do not enter the default Chinese."
    read -t $timer isChinese

    Func_LogMessage "注意，请确保当前linux账户为非root账户，并且已经安装相关编译依赖" "Note, please make sure that the current linux account is a non-root account, and the relevant compilation dependencies have been installed"
    Func_LogMessage "如果不符合上述条件，请安装依赖或ctrl+C退出" "If the above conditions are not met, please Install dependencies or ctrl+C to exit"
    Func_LogMessage "是否安装编译依赖，不输入默认不安装，输入任意值安装，将会在$timer秒后自动选择默认值" "Whether to install the compilation dependencies. Do not enter the default. Do not install. Enter any value to install. The default value will be automatically selected after $timer seconds"
    read -t $timer dependencies
    if [ ! -n "$dependencies" ]; then
        Func_LogSuccess "OK，不安装" "OK, Not installed"
    else
        Func_LogMessage "开始安装" "Start installation"
        sudo apt update -y
        sudo apt full-upgrade -y
        sleep 5s
        sudo apt -y install $(curl -fsSL $my_depends)
        sleep 5s
        git config --global http.sslverify false
        git config --global https.sslverify false
        Func_LogSuccess "安装完成" "Installation Completed"
    fi

    Func_Wsl2Check
    Func_CleanLogFolder
    sleep 2s


    Func_SelectBranch
    


    Func_LogMessage "是否创建新的编译配置，默认否，输入任意字符将创建新的配置" "Whether to create a new compilation configuration, the default is no, input any character will create a new configuration"
    Func_LogMessage "将会在$timer秒后自动选择默认值" "The default value will be automatically selected after $timer seconds"
    read -t $timer isCreateNewConfig
    if [ ! -n "$isCreateNewConfig" ]; then
        Func_LogSuccess "OK，不创建新的编译配置" "OK, do not create a new compilation configuration"
        openwrt_dir=${openwrt_dir_front}_${openwrt_branch}_${config_name}

        echo
        Func_LogMessage "请输入默认OpenwrtAction中的config文件名，默认为$config_name" "Please enter the config file name in the default OpenwrtAction, the default is $config_name"
        Func_LogMessage "将会在$timer秒后自动选择默认值" "The default value will be automatically selected after $timer seconds"
        Func_ConfigList
        until [[ $configNameInp -ge 1 && $configNameInp -le $key ]]; do
            Func_LogError "你输入的 ${configNameInp} 是啥玩应啊，看好了序号，输入数值就行了。" "What is the function of the ${configNameInp} you entered? Just take a good look at the serial number and just enter the value."
            Func_LogMessage "请输入默认OpenwrtAction中的config文件名，默认为$config_name" "Please enter the config file name in the default OpenwrtAction, the default is $config_name"
            Func_ConfigList
        done

        Func_LogMessage "请输入默认源码文件夹名称,如果不输入默认$openwrt_dir,将在($timer秒后使用默认值)" "Please enter the default source folder name, if you do not enter the default $openwrt_dir, the default value will be used after ($timer seconds)"
        Func_LogMessage "将会在$timer秒后自动选择默认值" "The default value will be automatically selected after $timer seconds"
        read -t $timer openwrt_dirInp
        if [ ! -n "$openwrt_dirInp" ]; then
            Func_LogSuccess "OK，使用默认值$openwrt_dir" "OK, use the default value $openwrt_dir"
        else
            Func_LogMessage "使用 ${openwrt_dir_front}_${openwrt_branch}_${config_name} 作为源码文件夹名。" "Use ${openwrt_dir_front}${config_name} as the source folder name."
            echo -e
            openwrt_dir=${openwrt_dir_front}_${openwrt_branch}_${config_name}
        fi

        Func_LogMessage "你接下来要干啥？？？" "What are you going to do next? ? ?"
        Func_LogMessage "将会在$timer秒后自动选择默认值" "The default value will be automatically selected after $timer seconds"
        Func_LogMessage "1. 根据config自动编译固件。(默认)" "1. Automatically compile the firmware according to config. (default) "
        Func_LogMessage "2. 我要配置config。" "2. I want to configure config."
        read -t $timer num
        if [ ! -n "$num" ]; then
            num=1
            Func_LogSuccess "使用默认值" "Use default"
        fi
        # echo $num
        until [[ $num -ge 1 && $num -le 2 ]]; do
            Func_LogMessage "你输入的 ${num} 是啥玩应啊，看好了序号，输入数值就行了。" "What is the function of the ${num} you entered? Just enter the number after you are optimistic about the serial number."
            Func_LogMessage "你接下来要干啥？？？" "What are you going to do next? ? ?"
            Func_LogMessage "将会在$timer秒后自动选择默认值" "The default value will be automatically selected after $timer seconds"
            Func_LogMessage "1. 根据config自动编译固件。(默认)" "1.Automatically compile the firmware according to config. (default)"
            Func_LogMessage "2. 我要配置config。" "2.I want to configure config"
            read -t $timer num
            if [ ! -n "$num" ]; then
                num=1
                Func_LogSuccess "使用默认值" "Use default"
            fi
        done

        if [[ $num == 1 ]]; then
            Func_LogMessage "是否使用对应的seed生成全新的config？默认否(沿用现有config)，输入任意值为是" "Generate a brand-new config from the matching seed? Default is No (use the existing config), enter any value for Yes"
            Func_LogMessage "将会在$timer秒后自动选择默认值" "The default value will be automatically selected after $timer seconds"
            read -t $timer isUseSeed
            if [ -n "$isUseSeed" ]; then
                is_use_seed='true'
            else
                is_use_seed=''
            fi
            Func_Compile_Firmware "true"
        fi

        if [[ $num == 2 ]]; then
            echo
            cd /home/${user_name}/${openwrt_dir}

            Func_LogMessage "创建编译日志文件夹/home/${user_name}/${log_folder_name}/${folder_name}" "Create compilation log folder /home/${user_name}/${log_folder_name}/${folder_name}"
            sleep 1s

            mkdir -p /home/${user_name}/${log_folder_name}
            mkdir -p /home/${user_name}/${log_folder_name}/${folder_name}

            echo -e $begin_date >/home/${user_name}/${log_folder_name}/${folder_name}/Func_Main6_Compile_Time-git_log.log

            Func_LogSuccess "编译日志文件夹创建成功" "The compilation log folder was created successfully"
            sleep 1s


            Func_SyncGitSource
            cd /home/${user_name}/${openwrt_dir}
            Func_DIY1_Script
            Func_FeedsUpdate
            Func_DIY2_Script
            Func_FeedsInstall
            Func_DIY3_Script
            Func_Copy_Backgroundfiles "1" "${config_name}"

            echo
            Func_LogMessage "开始将OpenwrtAction中config文件夹下的${config_name}注入源码中...." "Start to inject ${config_name} under the config folder in OpenwrtAction into source code..."
            sleep 2s
            echo
            cp -a "$(Get_Config_Path "${openwrt_dir_front}" "${config_name}")" /home/${user_name}/${openwrt_dir}/.config

            


            cd /home/${user_name}/${openwrt_dir}
            make menuconfig
            

            if [ ! -n "$(git config --global user.email)" ]; then
                Func_LogSuccess "请输入git Global user.email:" "Please enter git Global user.email:"
                read gitUserEmail
                until [[ -n "$gitUserEmail" ]]; do
                    Func_LogError "不能输入空值" "Cannot enter a null value"
                    read gitUserEmail
                done
                git config --global user.email "$gitUserEmail"
            fi

            if [ ! -n "$(git config --global user.name)" ]; then
                Func_LogSuccess "请输入git Global user.name:" "Please enter git Global user.name:"
                read gitUserName
                until [[ -n "$gitUserName" ]]; do
                    Func_LogError "不能输入空值" "Cannot enter a null value"
                    read gitUserName
                done
                git config --global user.email "$gitUserName"
            fi

            Func_LogMessage "是否将新配置的config提交并同步回OpenwrtAction远程仓库？" "Do you want to commit and push the new config to OpenwrtAction remote repository?"
            Func_LogMessage "将会在$timer秒后自动选择默认值" "The default value will be automatically selected after $timer seconds"
            Func_LogMessage "1. 是(默认值)" "1. Yes(Default)"
            Func_LogMessage "2. 不提交" "2. No"
            read -t $timer is_push_config
            if [ ! -n "$is_push_config" ]; then
                is_push_config=1
            fi
            until [[ $is_push_config -ge 1 && $is_push_config -le 2 ]]; do
                Func_LogError "输入无效，请重新输入" "Invalid input, please re-enter"
                Func_LogMessage "是否将新配置的config提交并同步回OpenwrtAction远程仓库？" "Do you want to commit and push the new config to OpenwrtAction remote repository?"
                Func_LogMessage "1. 是(默认值)" "1. Yes(Default)"
                Func_LogMessage "2. 不提交" "2. No"
                read -t $timer is_push_config
                if [ ! -n "$is_push_config" ]; then
                    is_push_config=1
                fi
            done

            if [[ $is_push_config == 1 ]]; then
                cp -a /home/${user_name}/${openwrt_dir}/.config "$(Get_Config_Path "${openwrt_dir_front}" "${config_name}")"
                cd /home/${user_name}/OpenWrtAction
                if [ -n "$(git status -s)" ]; then
                    git add .
                    git commit -m "update $config_name from local bash"
                    git push origin
                    Func_LogSuccess "已将新配置的config同步回OpenwrtAction" "The newly configured config has been synchronized back to OpenwrtAction"
                    sleep 2s
                fi
            else
                Func_LogSuccess "跳过git提交操作" "Skipped git commit operation"
            fi

            Func_LogMessage "是否根据新的config编译？" "Is it compiled according to the new config?"
            Func_LogMessage "将会在$timer秒后自动选择默认值" "The default value will be automatically selected after $timer seconds"
            Func_LogMessage "1. 是(默认值)" "1.Yes(Default)"
            Func_LogMessage "2. 不编译了。退出" "2.NO, Exit"
            read -t $timer num_continue
            if [ ! -n "$num_continue" ]; then
                num_continue=1
            fi
            until [[ $num_continue -ge 1 && $num_continue -le 2 ]]; do
                Func_LogMessage "你输入的 ${num_continue} 是啥玩应啊，看好了序号，输入数值就行了。" "What's the answer for the ${num_continue} you entered? Just enter the number after you are optimistic about the serial number."
                Func_LogMessage "是否根据新的config编译？" "Is it compiled according to the new config?"
                Func_LogMessage "将会在$timer秒后自动选择默认值" "The default value will be automatically selected after $timer seconds"
                Func_LogMessage "1. 是(默认值)" "1. Yes(Default)"
                Func_LogMessage "2. 不编译了。退出  NO, Exit" "2.NO, Exit"
                read -t $timer num_continue
                if [ ! -n "$num_continue" ]; then
                    num_continue=1
                    Func_LogSuccess "使用默认值" "Use default"
                fi
            done

            if [[ $num_continue == 1 ]]; then

                Func_Defconfig "false"
     
                Func_MakeDownload

                Func_SyncCodeToGitLogTime

                Func_MakeToolchain

                Func_MakeFirmware
            else
                exit
            fi
        fi
    else
        Func_LogMessage "请输入新配置的临时名称(仅用于源码文件夹命名，保存时config会按 BOARD/SUBTARGET/PROFILE.config 自动归档)，例如xiaomi3.config" "Please enter a temporary name for the new config (only used for the source folder name; the config is saved as BOARD/SUBTARGET/PROFILE.config), for example xiaomi3.config"
        read newConfigName
        for conf in ${config_list[*]}; do
            if [[ $newConfigName = $conf ]]; then
                newConfigName=''
            fi
        done
        until [[ -n "$newConfigName" ]]; do
            Func_LogError "你输入的值为空或者与现有config文件名重复,请重新输入！" "The value you entered is empty or duplicates the name of the existing config file, please re-enter!"
            read newConfigName
            for conf in ${config_list[*]}; do
                if [[ $newConfigName = $conf ]]; then
                    newConfigName=''
                fi
            done
        done
        config_name=$newConfigName
        openwrt_dir=${openwrt_dir_front}_${openwrt_branch}_${config_name}

        Func_SyncGitSource
        Func_CleanCompile
        Func_DIY1_Script
        Func_FeedsUpdate
        Func_DIY2_Script
        Func_FeedsInstall
        Func_DIY3_Script
        rm -rf .config
        make menuconfig

        Func_LogMessage "是否加载seed" "Is it add seed?"
        Func_LogMessage "将会在$timer秒后自动选择默认值" "The default value will be automatically selected after $timer seconds"
        Func_LogMessage "1. 是(默认值)" "1.Yes(Default)"
        Func_LogMessage "2. 不加载seed" "2.NO"
        read -t $timer is_add_seed
        if [ ! -n "$is_add_seed" ]; then
            is_add_seed=1
        fi
        until [[ $is_add_seed -ge 1 && $is_add_seed -le 2 ]]; do
            Func_LogMessage "你输入的 ${is_add_seed} 是啥玩应啊，看好了序号，输入数值就行了。" "What's the answer for the ${is_add_seed} you entered? Just enter the number after you are optimistic about the serial number."
            Func_LogMessage "是否加载seed" "Is it add seed?"
            Func_LogMessage "将会在$timer秒后自动选择默认值" "The default value will be automatically selected after $timer seconds"
            Func_LogMessage "1. 是(默认值)" "1.Yes(Default)"
            Func_LogMessage "2. 不加载seed" "2.NO"
            read -t $timer is_add_seed
            if [ ! -n "$is_add_seed" ]; then
                is_add_seed=1
                Func_LogSuccess "使用默认值" "Use default"
            fi
        done
        seed_template=$(Get_Seed_Template "${openwrt_dir_front}")
        if [[ $is_add_seed == 1 ]]; then
            Strip_Target_Settings "${seed_template}" >> .config
            make defconfig
        fi
        


        # 按 BOARD/SUBTARGET/PROFILE 归档 config 与 seed，之后 config_name 即为 <PROFILE>.config
        new_config_path=$(Register_New_Config "${openwrt_dir_front}" .config "${seed_template}") || exit 1
        config_name=$(basename "$new_config_path")
        if [ -n "$(git -C /home/${user_name}/OpenWrtAction status -s)" ]; then
            git -C /home/${user_name}/OpenWrtAction add .
            git -C /home/${user_name}/OpenWrtAction commit -m "add $config_name from local bash"
            git -C /home/${user_name}/OpenWrtAction push origin
            Func_LogSuccess "已将新配置的config同步回OpenwrtAction" "The newly configured config has been synchronized back to OpenwrtAction"
            sleep 2s
        fi

        Func_LogMessage "是否根据新的config编译？" "Is it compiled according to the new config?"
        Func_LogMessage "将会在$timer秒后自动选择默认值" "The default value will be automatically selected after $timer seconds"
        Func_LogMessage "1. 是(默认值)" "1.Yes(Default)"
        Func_LogMessage "2. 不编译了。退出" "2.NO, Exit"
        read -t $timer num_continue
        if [ ! -n "$num_continue" ]; then
            num_continue=1
        fi
        until [[ $num_continue -ge 1 && $num_continue -le 2 ]]; do
            Func_LogMessage "你输入的 ${num_continue} 是啥玩应啊，看好了序号，输入数值就行了。" "What's the answer for the ${num_continue} you entered? Just enter the number after you are optimistic about the serial number."
            Func_LogMessage "是否根据新的config编译？" "Is it compiled according to the new config?"
            Func_LogMessage "将会在$timer秒后自动选择默认值" "The default value will be automatically selected after $timer seconds"
            Func_LogMessage "1. 是(默认值)" "1. Yes(Default)"
            Func_LogMessage "2. 不编译了。退出  NO, Exit" "2.NO, Exit"
            read -t $timer num_continue
            if [ ! -n "$num_continue" ]; then
                num_continue=1
                Func_LogSuccess "使用默认值" "Use default"
            fi
        done

        if [[ $num_continue == 1 ]]; then
            Func_Copy_Backgroundfiles "1" "${config_name}"

            Func_Defconfig "true"

            Func_MakeDownload

            Func_SyncCodeToGitLogTime

            Func_MakeToolchain

            Func_MakeFirmware
        else
            exit
        fi
    fi
}
