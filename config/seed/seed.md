make menuconfig
## 修改架构，然后执行命令，注意修改最后config名称
## seed 与 config 目录结构一致：config/seed/<平台>_config/<BOARD>/<SUBTARGET>/<PROFILE>.config
## 新建配置请直接使用 wsl2op.sh 的“创建新配置”流程，会自动按目录结构归档 config 与 seed

##### 初始化immortalwrt config（示例：R4SE）
rm -rf .config && make menuconfig && cat ../OpenWrtAction/config/seed/immortalwrt_config/rockchip/armv8/DEVICE_friendlyarm_nanopi-r4se.config >> .config && make defconfig && cp -f .config ../OpenWrtAction/config/immortalwrt_config/rockchip/armv8/DEVICE_friendlyarm_nanopi-r4se.config

##### 初始化openwrt config（示例：X86）
rm -rf .config && make menuconfig && cat ../OpenWrtAction/config/seed/openwrt_config/x86/64/DEVICE_generic.config >> .config && make defconfig && cp -f .config ../OpenWrtAction/config/openwrt_config/x86/64/DEVICE_generic.config

##### 初始化lede config（示例：R2S）
rm -rf .config && make menuconfig && cat ../OpenWrtAction/config/seed/lede_config/rockchip/armv8/DEVICE_friendlyarm_nanopi-r2s.config >> .config && make defconfig && cp -f .config ../OpenWrtAction/config/lede_config/rockchip/armv8/DEVICE_friendlyarm_nanopi-r2s.config
