#!/bin/bash
# 精准抓 package/install 的 opkg 错误行（不 tail 截断）
set +e
cd /workdir/openwrt || exit 1
OUT=/tmp/cichan/ci-state/install_precise.txt
: > "$OUT"

echo "## .config 里的 WPS 设置（最终）" >> "$OUT"
grep 'WPS_BUTTON_DISABLED' .config >> "$OUT" 2>&1
echo "## rc.button/wps 实际提供者" >> "$OUT"
ls -l build_dir/target-aarch64_cortex-a53_musl/root-mediatek/etc/rc.button/wps 2>&1 >> "$OUT"
echo "## wifi-scripts install 脚本里的 wps 处理" >> "$OUT"
grep -n 'rc.button/wps' package/network/config/wifi-scripts/Makefile >> "$OUT" 2>&1

echo "## 单核 V=s make 的 opkg 错误（只 grep 关键行）" >> "$OUT"
make -j1 V=s world 2>&1 | grep -E 'clash|provided by|opkg_install|Cannot install|collected errors|\*\*\*|Error [0-9]|error:' | grep -v 'recursive dependency' | head -80 >> "$OUT"

echo "## 完成" >> "$OUT"
cd /tmp/cichan
git add -A ci-state/install_precise.txt 2>/dev/null
git -c user.name="github-actions[bot]" -c user.email="github-actions[bot]@users.noreply.github.com" \
    commit -q -m "ci: precise install errors" 2>/dev/null
git push -q origin ci-debug 2>/dev/null
echo "[fix] 精准错误已回传"
exit 0
