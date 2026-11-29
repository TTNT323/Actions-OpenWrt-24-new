#!/bin/bash
# 真正修复 wps 冲突：改配置后 wifi-scripts 没重装，旧 wps 文件残留在 rootfs。
# 直接删除残留文件，让 hostapd-common 安装它。
set +e
cd /workdir/openwrt || exit 1
LOG=/tmp/cichan/ci-state/wps_fix2.txt
: > "$LOG"

ROOTFS="build_dir/target-aarch64_cortex-a53_musl/root-mediatek"
echo "删除前:" >> "$LOG"
ls -l "$ROOTFS/etc/rc.button/wps" 2>&1 >> "$LOG"

# 删除残留的 wps 文件（wifi-scripts 在 WPS_DISABLED 时本就不该装它）
rm -f "$ROOTFS/etc/rc.button/wps"

# 也要从 opkg 的 filelist 里移除 wifi-scripts 对该文件的记录（关键！）
# opkg 通过 status 文件判断提供者，改这里
STATUS="$ROOTFS/usr/lib/opkg/status"
if [ -f "$STATUS" ]; then
  sed -i '/^Package: wifi-scripts$/,/^$/{
    /\/etc\/rc.button\/wps/d
  }' "$STATUS" 2>/dev/null
fi
# opkg 的 info 目录里也可能有文件列表
rm -f "$ROOTFS/usr/lib/opkg/info/wifi-scripts.list" 2>/dev/null
# 让 wifi-scripts 重装（会用新配置，不装 wps）
find build_dir -path '*wifi-scripts*' -name '.installed' -delete 2>/dev/null
rm -f staging_dir/target-aarch64_cortex-a53_musl/stamp/.wifi-scripts-installed 2>/dev/null

echo "删除后:" >> "$LOG"
ls -l "$ROOTFS/etc/rc.button/wps" 2>&1 >> "$LOG"

echo "=== 重新 make world ===" >> "$LOG"
make -j$(nproc) 2>&1 | tail -120 >> "$LOG"
echo "=== 退出码 ${PIPESTATUS[0]} ===" >> "$LOG"

cd /tmp/cichan
git add -A ci-state/wps_fix2.txt 2>/dev/null
git -c user.name="github-actions[bot]" -c user.email="github-actions[bot]@users.noreply.github.com" \
    commit -q -m "ci: remove stale wps file and reinstall wifi-scripts" 2>/dev/null
git push -q origin ci-debug 2>/dev/null
echo "[fix] 残留 wps 文件已删除"
exit 0
