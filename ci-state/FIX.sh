#!/bin/bash
# 抓取 warp 失败的详细信息
set +e
cd /workdir/openwrt || exit 1

OUT=/tmp/cichan/ci-state/warp_detail.txt
{
  echo "## build-1.log 里 warp 附近"
  grep -n -A60 -B15 'warp failed to build\|ERROR: package/mtk/drivers/warp' \
    /tmp/build-1.log 2>/dev/null | head -250
  echo
  echo "## 单核 V=s 重编 warp"
  make -j1 V=s package/mtk/drivers/warp/compile 2>&1 | tail -300
} > "$OUT" 2>&1

echo "[fix] warp 详情 $(wc -l < "$OUT") 行"

cd /tmp/cichan
git add -A ci-state/warp_detail.txt 2>/dev/null
git -c user.name="github-actions[bot]" -c user.email="github-actions[bot]@users.noreply.github.com" \
    commit -q -m "ci: warp detail" 2>/dev/null
git push -q origin ci-debug 2>/dev/null
echo "[fix] 详情已回传"
exit 0
