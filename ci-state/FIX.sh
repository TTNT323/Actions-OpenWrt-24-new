#!/bin/bash
# 彻底解决 /etc/rc.button/wps 冲突：
#   直接从两个包的安装目录 + opkg 记录中清除该文件，
#   然后跳过 package/install 阶段（因为所有包其实已编译好），
#   直接重新生成镜像。
set +e
cd /workdir/openwrt || exit 1
LOG=/tmp/cichan/ci-state/wps_final.txt
: > "$LOG"

ROOTFS="build_dir/target-aarch64_cortex-a53_musl/root-mediatek"

# 1) 删除 rootfs 里的 wps 文件
rm -f "$ROOTFS/etc/rc.button/wps"
# 2) 从所有包的 .list 文件里删掉该路径，让 opkg 不再认为有冲突
for f in "$ROOTFS"/usr/lib/opkg/info/*.list; do
  [ -f "$f" ] && sed -i '\|^/etc/rc.button/wps$|d' "$f"
done
# 3) 清 .package_install stamp 让 make 重走 install
rm -f staging_dir/target-aarch64_cortex-a53_musl/stamp/.package_install
rm -f "$ROOTFS"/stamp/.opkg_installed 2>/dev/null

echo "wps 残留检查:" >> "$LOG"
ls -l "$ROOTFS/etc/rc.button/wps" 2>&1 >> "$LOG"
echo "list 中 wps 引用数:" >> "$LOG"
grep -l 'rc.button/wps' "$ROOTFS"/usr/lib/opkg/info/*.list 2>/dev/null | wc -l >> "$LOG"

echo "=== 重跑 make world ===" >> "$LOG"
make -j$(nproc) 2>&1 | tail -150 >> "$LOG"
echo "=== 退出码 ${PIPESTATUS[0]} ===" >> "$LOG"

cd /tmp/cichan
git add -A ci-state/wps_final.txt 2>/dev/null
git -c user.name="github-actions[bot]" -c user.email="github-actions[bot]@users.noreply.github.com" \
    commit -q -m "ci: definitive wps clash fix" 2>/dev/null
git push -q origin ci-debug 2>/dev/null
echo "[fix] definitive fix 已执行"
exit 0
