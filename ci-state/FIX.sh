#!/bin/bash
# ci-agent: 提取本轮真实错误并回传通道（不做破坏性改动）
set +e
cd /workdir/openwrt || exit 1

LOG=""
for f in /tmp/build-1.log /tmp/build-loop.log /tmp/build.log; do
  [ -s "$f" ] && LOG="$f" && break
done
echo "[fix] 使用日志: $LOG"

OUT=/tmp/cichan/ci-state/live_errors.txt
{
  echo "## fatal 错误行"
  grep -nE "error:|Error [0-9]+|No rule to make target|undefined reference|fatal error|cannot find|not found" \
    "$LOG" 2>/dev/null | grep -v "recursive dependency" | head -250
  echo
  echo "## make 目标失败"
  grep -nE "make\[[0-9]+\]: \*\*\*" "$LOG" 2>/dev/null | head -120
  echo
  echo "## 最后 200 行"
  tail -200 "$LOG" 2>/dev/null
} > "$OUT" 2>&1

echo "[fix] 提取完成 $(wc -l < "$OUT") 行"

cd /tmp/cichan
git add -A ci-state/live_errors.txt 2>/dev/null
git -c user.name="github-actions[bot]" -c user.email="github-actions[bot]@users.noreply.github.com" \
    commit -q -m "ci: live errors round 1" 2>/dev/null
git push -q origin ci-debug 2>/dev/null
echo "[fix] 错误已回传 ci-debug"

# 记录本轮错误后故意让 make 再跑一次是浪费；这里做 defconfig 刷新作为最小动作
cd /workdir/openwrt
make defconfig
exit 0
