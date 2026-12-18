#!/bin/bash
# 直接按目录扫描 config/<平台>_config/<BOARD>/<SUBTARGET>/<PROFILE>.config，不再依赖任何映射表。
# 源码平台: openwrt | immortalwrt | lede；配置名: <PROFILE>.config 或 <PROFILE>（如 DEVICE_generic）
# seed 位于 config/seed/<平台>_config/ 下，与 config 目录结构一致。

CONFIG_PATH_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# 输出平台下所有 <PROFILE>.config 文件名（已排序）
Get_Config_List() {
    find "$CONFIG_PATH_ROOT/config/${1}_config" -type f -name '*.config' -printf '%f\n' 2>/dev/null | sort
}

Get_Config_Path() {
    local path
    path=$(find "$CONFIG_PATH_ROOT/config/${1}_config" -type f -name "${2%.config}.config" 2>/dev/null | sort | head -n 1)
    [ -n "$path" ] && echo "$path"
}

Get_Seed_Path() {
    local path
    path=$(Get_Config_Path "$1" "$2") || return 1
    echo "$CONFIG_PATH_ROOT/config/seed/${1}_config/${path#$CONFIG_PATH_ROOT/config/${1}_config/}"
}

# 新建配置时使用的seed模板：该平台第一个配置对应的seed
Get_Seed_Template() {
    local first
    first=$(Get_Config_List "$1" | head -n 1)
    [ -n "$first" ] && Get_Seed_Path "$1" "$first"
}

# 描述“架构、容量、编译目标”设置的行：目标平台选择项、镜像格式、分区容量等（含 "# ... is not set"）
Target_Settings_Regex() {
    local board re
    board=$(sed -n 's/^CONFIG_TARGET_BOARD="\(.*\)"$/\1/p' "$1")
    re='^CONFIG_TARGET_(BOARD|SUBTARGET|PROFILE)=|^(# )?CONFIG_(TARGET_(KERNEL_PARTSIZE|ROOTFS_|EXT4_|SQUASHFS_|UBIFS_|IMAGES_|ISO_)|GRUB_|[A-Z0-9]+_IMAGES)'
    [ -n "$board" ] && re="$re|^CONFIG_TARGET_${board}(_|=)"
    echo "$re"
}

# 输出 config 中的架构、容量、编译目标设置
Extract_Target_Settings() {
    grep -E "$(Target_Settings_Regex "$1")" "$1"
}

# 输出 seed 中除架构、容量、编译目标设置以外的内容（即软件包部分）
Strip_Target_Settings() {
    grep -vE "$(Target_Settings_Regex "$1")" "$1"
}

# 按 .config 中的 BOARD/SUBTARGET/PROFILE 归档 config 与 seed，成功时输出新 config 路径
# 新 seed = 新 config 的架构/容量/编译目标设置 + 模板 seed 的软件包部分
# 用法: Register_New_Config <platform> <.config文件> <seed模板文件>
Register_New_Config() {
    local platform=$1 src=$2 seed_tpl=$3
    local board sub profile rel seed_out
    board=$(sed -n 's/^CONFIG_TARGET_BOARD="\(.*\)"$/\1/p' "$src")
    sub=$(sed -n 's/^CONFIG_TARGET_SUBTARGET="\(.*\)"$/\1/p' "$src")
    profile=$(sed -n 's/^CONFIG_TARGET_PROFILE="\(.*\)"$/\1/p' "$src")
    if [ -z "$board" ] || [ -z "$sub" ] || [ -z "$profile" ]; then
        echo "无法从 $src 读取 BOARD/SUBTARGET/PROFILE" >&2
        return 1
    fi
    # 平台名取文件名(PROFILE)，同一源码平台内必须唯一
    if [ -n "$(Get_Config_Path "$platform" "$profile")" ]; then
        echo "配置已存在: ${profile}.config" >&2
        return 1
    fi
    rel="$board/$sub/$profile.config"
    seed_out="$CONFIG_PATH_ROOT/config/seed/${platform}_config/$rel"
    mkdir -p "$CONFIG_PATH_ROOT/config/${platform}_config/$board/$sub" \
             "$CONFIG_PATH_ROOT/config/seed/${platform}_config/$board/$sub"
    cp -a "$src" "$CONFIG_PATH_ROOT/config/${platform}_config/$rel"
    {
        Extract_Target_Settings "$src"
        [ -f "$seed_tpl" ] && Strip_Target_Settings "$seed_tpl"
    } > "$seed_out"
    echo "$CONFIG_PATH_ROOT/config/${platform}_config/$rel"
}
