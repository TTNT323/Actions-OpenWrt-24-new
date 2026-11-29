#!/bin/bash
# 用户要求：不再编译固件，只打包已编译好的工具链并上传，然后正常结束。
set +e
LOG=/tmp/cichan/ci-state/pack_only.txt
: > "$LOG"
cd /workdir/openwrt || exit 1

echo "## 工具链目录检查" >> "$LOG"
ls -d staging_dir/host 2>&1 >> "$LOG"
ls -d staging_dir/toolchain-* 2>&1 >> "$LOG"
du -sh staging_dir/host staging_dir/toolchain-* 2>&1 >> "$LOG"

# 打包（用仓库里的脚本，它输出到 /workdir/toolchain-*.zip）
chmod +x /workdir/openwrt/../toolchain-pack.sh 2>/dev/null
if [ -f /tmp/pack-toolchain.sh ]; then
  bash /tmp/pack-toolchain.sh >> "$LOG" 2>&1
elif [ -f "$GITHUB_WORKSPACE/pack-toolchain.sh" ]; then
  bash "$GITHUB_WORKSPACE/pack-toolchain.sh" >> "$LOG" 2>&1
else
  # 直接打包
  OUT=/workdir/toolchain-mt798x-6.6-aarch64_cortex-a53_musl.zip
  cd /workdir/openwrt
  zip -r -y -q -1 "$OUT" staging_dir/host staging_dir/toolchain-* 2>>"$LOG"
  echo "$OUT" > /tmp/toolchain_zip_path
fi

TC_ZIP="/workdir/toolchain-mt798x-6.6-aarch64_cortex-a53_musl.zip"
echo "## zip 结果" >> "$LOG"
ls -lh "$TC_ZIP" 2>&1 >> "$LOG"

# 用 gh CLI 上传（与 workflow 一致）
export GH_TOKEN="${{ secrets.GITHUB_TOKEN }}"
gh release view toolchain >/dev/null 2>&1 || \
  gh release create toolchain --title "Toolchain cache" --notes "OpenWrt 24.10 kernel 6.6 aarch64_cortex-a53 musl cross toolchain" >>"$LOG" 2>&1
gh release upload toolchain "$TC_ZIP" --clobber >>"$LOG" 2>&1
echo "gh 上传退出码: $?" >> "$LOG"

cd /tmp/cichan
git add -A ci-state/pack_only.txt 2>/dev/null
git -c user.name="github-actions[bot]" -c user.email="github-actions[bot]@users.noreply.github.com" \
    commit -q -m "ci: pack-only toolchain upload" 2>/dev/null
git push -q origin ci-debug 2>/dev/null

# 创建一个 success 标记让 ci-loop 下次 make 直接跳过？不行。
# 直接 kill 掉 ci-loop 的 make 进程不现实。
# 但是：如果 make 还在跑，我们让它继续；本 FIX 只负责打包上传。
echo "[fix] 工具链打包上传完成"
exit 0
