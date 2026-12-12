#!/bin/bash
#
# https://github.com/P3TERX/Actions-OpenWrt
# File name: diy-part2.sh
# Description: OpenWrt DIY script part 2 (After Update feeds)
#
# Copyright (c) 2019-2024 P3TERX <https://p3terx.com>
#
# This is free software, licensed under the MIT License.
# See /LICENSE for more information.
#
set -e

echo "=============================================================="
echo " DIY part 2: EA0326GMP 无线日志 / turboacc 依赖 / 镜像精简"
echo "=============================================================="

# ------------------------------------------------------------------
# 1. 无线日志级别降为 0（减少刷屏，登录可见）
# ------------------------------------------------------------------
sed -i '/wireless_add_vif "$name" "$ifname"/a iwpriv "$ifname" set Debug=0' package/mtk/applications/mtwifi-cfg/files/netifd/mtwifi.sh

# ------------------------------------------------------------------
# 2. 去掉 turboacc 强依赖的 luci-app-ttyd（本机不需要 ttyd）
# ------------------------------------------------------------------
TURBO_MK="package/mtk/applications/luci-app-turboacc-mtk/Makefile"
if [ -f "$TURBO_MK" ]; then
  sed -i 's/ +luci-app-ttyd//g' "$TURBO_MK"
  echo "[2] luci-app-turboacc-mtk 已移除 luci-app-ttyd 依赖"
else
  echo "[2] !! 警告: $TURBO_MK 不存在，跳过"
fi

# ------------------------------------------------------------------
# 3. 只保留 sysupgrade.bin（避免生成 factory.bin 造成刷机混淆）
# ------------------------------------------------------------------
FIRMWARE_MK="target/linux/mediatek/image/filogic.mk"
if [ -f "$FIRMWARE_MK" ] && grep -q 'define Device/nokia_ea0326gmp' "$FIRMWARE_MK"; then
  sed -i '/define Device\/nokia_ea0326gmp/,/^endef/{
    /IMAGES += factory.bin/d
    /IMAGE\/factory.bin/d
  }' "$FIRMWARE_MK"
  echo "[3] EA0326GMP 已禁用 factory.bin，只保留 sysupgrade.bin"
  sed -n '/define Device\/nokia_ea0326gmp/,/^endef/p' "$FIRMWARE_MK"
else
  echo "[3] !! 警告: 未找到 nokia_ea0326gmp 设备定义，跳过"
fi

echo "=============================================================="
echo " DIY part 2 完成"
echo "=============================================================="
