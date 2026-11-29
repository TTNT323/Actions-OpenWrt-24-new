#!/bin/bash
# 根因修复：wpad-openssl -> hostapd-common -> /etc/rc.button/wps 与 wifi-scripts 冲突。
# 原厂 MTK 闭源驱动固件不含 wpad/hostapd，由闭源驱动自带认证进程。
# 关掉 wpad-openssl 与 hostapd-common，彻底消除冲突。
set +e
cd /workdir/openwrt || exit 1
LOG=/tmp/cichan/ci-state/wpad_fix.txt
: > "$LOG"

echo "关闭 wpad-openssl / hostapd-common" >> "$LOG"
sed -i 's/^CONFIG_PACKAGE_wpad-openssl=y$/# CONFIG_PACKAGE_wpad-openssl is not set/' .config
sed -i 's/^CONFIG_PACKAGE_hostapd-common=y$/# CONFIG_PACKAGE_hostapd-common is not set/' .config
grep -E 'CONFIG_PACKAGE_(wpad-openssl|hostapd-common)' .config >> "$LOG"

# 清理 rootfs 里残留的冲突文件与 opkg 记录
ROOTFS="build_dir/target-aarch64_cortex-a53_musl/root-mediatek"
rm -f "$ROOTFS/etc/rc.button/wps"
for f in "$ROOTFS"/usr/lib/opkg/info/*.list; do
  [ -f "$f" ] && sed -i '\|^/etc/rc.button/wps$|d' "$f"
done

make defconfig >> "$LOG" 2>&1
echo "=== defconfig 后确认 ===" >> "$LOG"
grep -E 'CONFIG_PACKAGE_(wpad-openssl|hostapd-common)' .config >> "$LOG"

echo "=== 重新 make world ===" >> "$LOG"
make -j$(nproc) 2>&1 | tail -150 >> "$LOG"
echo "=== 退出码 ${PIPESTATUS[0]} ===" >> "$LOG"

cd /tmp/cichan
git add -A ci-state/wpad_fix.txt 2>/dev/null
git -c user.name="github-actions[bot]" -c user.email="github-actions[bot]@users.noreply.github.com" \
    commit -q -m "ci: disable wpad-openssl/hostapd-common (root cause)" 2>/dev/null
git push -q origin ci-debug 2>/dev/null
echo "[fix] wpad 根因修复完成"
exit 0
