#!/bin/bash
# 抓 build-4.log 的完整尾部（不过滤） + 磁盘状态 + V=s 单核重试的最后错误
set +e
cd /workdir/openwrt || exit 1
OUT=/tmp/cichan/ci-state/install_detail2.txt
{
  echo "## 磁盘空间"
  df -h /workdir 2>/dev/null
  df -h / 2>/dev/null
  echo
  echo "## build-4.log 完整尾部 200 行（不过滤）"
  tail -200 /tmp/build-4.log 2>/dev/null
  echo
  echo "## build-4.log 里 package/install 之后"
  awk '/make\[2\] package\/install/{f=1} f' /tmp/build-4.log 2>/dev/null | head -150
  echo
  echo "## V=s 单核重试 world 的最后 150 行（真实错误）"
  make -j1 V=s world 2>&1 | tail -150
} > "$OUT" 2>&1
echo "[fix] detail2 $(wc -l < "$OUT") 行"
cd /tmp/cichan
git add -A ci-state/install_detail2.txt 2>/dev/null
git -c user.name="github-actions[bot]" -c user.email="github-actions[bot]@users.noreply.github.com" \
    commit -q -m "ci: full install detail + V=s retry" 2>/dev/null
git push -q origin ci-debug 2>/dev/null
echo "[fix] 已回传"
exit 0
