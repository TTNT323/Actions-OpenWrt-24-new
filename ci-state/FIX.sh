#!/bin/bash
# 抓取 conninfra 失败的详细信息，然后单核重编 conninfra
set +e
cd /workdir/openwrt || exit 1

OUT=/tmp/cichan/ci-state/conninfra_detail.txt

# 1) 找 conninfra 的编译日志（build_dir 下的 config.log / 编译输出）
{
  echo "## conninfra build_dir 目录"
  find build_dir -maxdepth 4 -type d -name '*conninfra*' 2>/dev/null | head -20
  echo
  echo "## build-1.log 里 conninfra 附近"
  grep -n -A40 -B10 'conninfra failed\|ERROR: package/mtk/drivers/conninfra' \
    /tmp/build-1.log 2>/dev/null | head -200
  echo
  echo "## conninfra 目录下所有 .log 的错误"
  for d in $(find build_dir -maxdepth 4 -type d -name '*conninfra*' 2>/dev/null); do
    echo "--- $d"
    find "$d" -name '*.log' -type f 2>/dev/null | while read f; do
      echo "=== $f"
      grep -nE 'error:|Error [0-9]|fatal|No such file|undefined' "$f" 2>/dev/null | head -40
    done
  done
  echo
  echo "## 单核 V=s 重编 conninfra（真实错误会在这里）"
  make -j1 V=s package/mtk/drivers/conninfra/compile 2>&1 | tail -250
} > "$OUT" 2>&1

echo "[fix] conninfra 详情 $(wc -l < "$OUT") 行"

cd /tmp/cichan
git add -A ci-state/conninfra_detail.txt 2>/dev/null
git -c user.name="github-actions[bot]" -c user.email="github-actions[bot]@users.noreply.github.com" \
    commit -q -m "ci: conninfra detail" 2>/dev/null
git push -q origin ci-debug 2>/dev/null
echo "[fix] 详情已回传"
exit 0
