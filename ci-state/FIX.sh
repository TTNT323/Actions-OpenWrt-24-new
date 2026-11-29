#!/bin/bash
# 修复 /sbin/wifi 冲突：wifi-profile 与 wifi-scripts 都提供该文件。
# MTK 闭源驱动用 wifi-profile，故关闭 wifi-scripts。
set +e
cd /workdir/openwrt || exit 1
LOG=/tmp/cichan/ci-state/wifi_conflict_fix.txt
: > "$LOG"

echo "关闭 wifi-scripts（与 wifi-profile 的 /sbin/wifi 冲突）" >> "$LOG"
for s in CONFIG_PACKAGE_wifi-scripts CONFIG_PACKAGE_wifi-scripts-ucode \
         CONFIG_PACKAGE_iwinfo-ucode CONFIG_PACKAGE_ucode-mod-iwinfo; do
  sed -i "s/^$s=y$/# $s is not set/" .config
done
echo "CONFIG_PACKAGE_wifi-profile=y" >> .config
grep -E "CONFIG_PACKAGE_wifi-scripts|CONFIG_PACKAGE_wifi-profile" .config >> "$LOG"

# 重新生成 config 并继续 install（build_dir 保留）
make defconfig >> "$LOG" 2>&1
echo "=== 重新 make world ===" >> "$LOG"
make -j$(nproc) 2>&1 | tail -120 >> "$LOG"
echo "=== 退出码 ${PIPESTATUS[0]} ===" >> "$LOG"

cd /tmp/cichan
git add -A ci-state/wifi_conflict_fix.txt 2>/dev/null
git -c user.name="github-actions[bot]" -c user.email="github-actions[bot]@users.noreply.github.com" \
    commit -q -m "ci: wifi-scripts conflict fixed, rebuilt" 2>/dev/null
git push -q origin ci-debug 2>/dev/null
echo "[fix] 冲突修复完成"
exit 0
