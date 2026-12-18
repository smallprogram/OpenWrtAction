#!/bin/bash

source_code_platforms=(openwrt immortalwrt lede)

source "$(dirname "${BASH_SOURCE[0]}")/config_path.sh"

openwrt_value='{
  "REPO_URL": "https://github.com/openwrt/openwrt.git",
  "REPO_BRANCH": "openwrt-25.12",
  "DIY_P1_SH": "diy_script/openwrt_diy/diy-part1.sh",
  "DIY_P2_SH": "diy_script/openwrt_diy/diy-part2.sh",
  "DIY_P3_SH": "diy_script/openwrt_diy/diy-part3.sh",
  "DIY_P4_SH": "diy_script/openwrt_diy/diy-part4.sh"
}'

immortalwrt_value='{
  "REPO_URL": "https://github.com/immortalwrt/immortalwrt.git",
  "REPO_BRANCH": "openwrt-25.12",
  "DIY_P1_SH": "diy_script/immortalwrt_diy/diy-part1.sh",
  "DIY_P2_SH": "diy_script/immortalwrt_diy/diy-part2.sh",
  "DIY_P3_SH": "diy_script/immortalwrt_diy/diy-part3.sh"
}'

lede_value='{
  "REPO_URL": "https://github.com/coolsnowwolf/lede",
  "REPO_BRANCH": "master",
  "DIY_P1_SH": "diy_script/lean_diy/diy-part1.sh",
  "DIY_P2_SH": "diy_script/lean_diy/diy-part2.sh",
  "DIY_P3_SH": "diy_script/lean_diy/diy-part3.sh"
}'

# 平台列表直接取自 config/<平台>_config 下的 <PROFILE>.config 文件名
for _p in "${source_code_platforms[@]}"; do
    mapfile -t "${_p}_platforms" < <(Get_Config_List "$_p" | sed 's/\.config$//')
done

matrix_json="["
source_matrix_json="["

for source_platform in "${source_code_platforms[@]}"; do
    platforms_var="${source_platform}_platforms[@]"
    platforms=("${!platforms_var}")
    value_var="${source_platform}_value"
    value="${!value_var}"

    source_matrix_json+="{\"source_code_platform\":\"${source_platform}\",\"value\":${value}},"
    
    for platform in "${platforms[@]}"; do
        matrix_json+="{\"source_code_platform\":\"${source_platform}\",\"platform\":\"${platform}\",\"value\":${value}},"
    done
done

# 去除末尾的逗号并闭合数组
matrix_json="${matrix_json%,}]"
source_matrix_json="${source_matrix_json%,}]"

# 【关键修复】使用 jq -c 将多行 JSON 压缩为紧凑的单行，确保能安全写入 GITHUB_OUTPUT
COMPRESSED_MATRIX=$(echo "$matrix_json" | jq -c .)
COMPRESSED_SOURCE=$(echo "$source_matrix_json" | jq -c .)

# 打印到控制台方便日志排错 (用 jq 格式化输出)
echo "=== Matrix JSON ==="
echo "$COMPRESSED_MATRIX" | jq .
echo "=== Source Matrix JSON ==="
echo "$COMPRESSED_SOURCE" | jq .

# 安全写入到 GITHUB_OUTPUT
echo "matrix=$COMPRESSED_MATRIX" >> $GITHUB_OUTPUT
echo "source_matrix_json=$COMPRESSED_SOURCE" >> $GITHUB_OUTPUT