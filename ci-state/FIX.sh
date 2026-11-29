#!/bin/bash
# 抓取 package/install 阶段失败的详细信息（round 4）
set +e
cd /workdir/openwrt || exit 1

OUT=/tmp/cichan/ci-state/install_detail.txt
{
  echo "## build-4.log 的错误行（含上下文，排除良性 Kconfig）"
  grep -nE "error:|Error [0-9]+|No rule to make target|cannot|not found|No such file|Permission denied" \
    /tmp/build-4.log 2>/dev/null | grep -v "recursive dependency" | head -200
  echo
  echo "## ERROR: xxx failed to build"
  grep -n "ERROR:" /tmp/build-4.log 2>/dev/null | head -50
  echo
  echo "## make *** 失败行"
  grep -nE "make.*\*\*\*" /tmp/build-4.log 2>/dev/null | head -80
  echo
  echo "## 最后 120 行"
  tail -120 /tmp/build-4.log 2>/dev/null
} > "$OUT" 2>&1

echo "[fix] install 详情 $(wc -l < "$OUT") 行"
cd /tmp/cichan
git add -A ci-state/install_detail.txt 2>/dev/null
git -c user.name="github-actions[bot]" -c user.email="github-actions[bot]@users.noreply.github.com" \
    commit -q -m "ci: install phase detail round 4" 2>/dev/null
git push -q origin ci-debug 2>/dev/null
echo "[fix] 已回传"
exit 0
