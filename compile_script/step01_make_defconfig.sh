#!/bin/bash
source $GITHUB_WORKSPACE/compile_script/platforms.sh
source $GITHUB_WORKSPACE/compile_script/config_path.sh
source_code_platform=$1
Is_Copy_Seeds=$2

if [[ "$source_code_platform" == "openwrt" ]]; then
  selected_platforms=("${openwrt_platforms[@]}")
elif [[ "$source_code_platform" == "immortalwrt" ]]; then
  selected_platforms=("${immortalwrt_platforms[@]}")
elif [[ "$source_code_platform" == "lede" ]]; then
  selected_platforms=("${lede_platforms[@]}")
fi

cd ..
for i in "${selected_platforms[@]}"; do
    echo $i
    config_path=$(Get_Config_Path "$source_code_platform" "$i")
    seed_path=$(Get_Seed_Path "$source_code_platform" "$i")
    [ -e "$config_path" ] && cp -a "$config_path" openwrt/.config
    cd openwrt
    if [[ "$Is_Copy_Seeds" == "true" ]]; then
      echo ""
      echo "copy seed for $i platform....."
      if [ -f "$seed_path" ]; then
        cat "$seed_path" >> .config
      else
        echo "seed not found for $i: $seed_path"
      fi
      echo ""
    fi
    echo ""
    echo "make defconfig for $i platform....."
    echo "result:"
    make defconfig
    echo ""
    cd ..
    [ -n "$config_path" ] && cp -a openwrt/.config "$config_path"
done
cd openwrt
rm -rf .config
