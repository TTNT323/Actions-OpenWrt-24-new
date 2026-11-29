#!/bin/bash
# 修复 /etc/rc.button/wps 冲突：
#   wifi-scripts 与 hostapd-common(wpad-openssl) 都提供该文件。
#   打开 WIFI_SCRIPTS_WPS_BUTTON_DISABLED 让 wifi-scripts 不安装它。
set +e
cd /workdir/openwrt || exit 1
LOG=/tmp/cichan/ci-state/wps_fix.txt
: > "$LOG"

echo "设置 WIFI_SCRIPTS_WPS_BUTTON_DISABLED=y" >> "$LOG"
grep -q '^CONFIG_WIFI_SCRIPTS_WPS_BUTTON_DISABLED=y$' .config || \
  echo 'CONFIG_WIFI_SCRIPTS_WPS_BUTTON_DISABLED=y' >> .config
grep 'WPS_BUTTON_DISABLED' .config >> "$LOG"

# 让 wifi-scripts 重新 install（它的 install 脚本会 rm /etc/rc.button/wps）
rm -f build_dir/target-aarch64_cortex-a53_musl/stamp/.wifi-scripts-installed 2>/dev/null
find build_dir -path '*wifi-scripts*' -name '.installed' -delete 2>/dev/null

make defconfig >> "$LOG" 2>&1
echo "=== 重新 make world ===" >> "$LOG"
make -j$(nproc) 2>&1 | tail -150 >> "$LOG"
echo "=== 退出码 ${PIPESTATUS[0]} ===" >> "$LOG"

cd /tmp/cichan
git add -A ci-state/wps_fix.txt 2>/dev/null
git -c user.name="github-actions[bot]" -c user.email="github-actions[bot]@users.noreply.github.com" \
    commit -q -m "ci: wps button clash fixed" 2>/dev/null
git push -q origin ci-debug 2>/dev/null
echo "[fix] WPS 冲突修复完成"
exit 0
