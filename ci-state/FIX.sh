#!/bin/bash
# 从 ATTNT 拉取最新的版本感知 008 补丁，替换 runner 本地的，
# 然后让 warp 重新 prepare + 编译。build_dir 其余部分保留（增量）。
set +e
cd /workdir/openwrt || exit 1

LOG=/tmp/cichan/ci-state/warp_fix_result.txt
: > "$LOG"

PATCH_REL="package/mtk/drivers/warp/patches/008-since-v6.11-fix-platform_driver-expect-void-remove-callback.patch"

# 1) 从 ATTNT 仓库拉取最新补丁内容（用 raw，避免 git 认证复杂度）
echo "拉取最新 008 补丁..." >> "$LOG"
curl -fsSL --max-time 60 \
  "https://raw.githubusercontent.com/ATTNT/immortalwrt-mt798x-6.6/openwrt-24.10-6.6/$PATCH_REL" \
  -o "/tmp/008-fixed.patch" 2>>"$LOG"

if [ -s /tmp/008-fixed.patch ] && grep -q "KERNEL_VERSION(6, 11, 0)" /tmp/008-fixed.patch; then
  cp /tmp/008-fixed.patch "$PATCH_REL"
  echo "已替换为版本感知 008 补丁" >> "$LOG"
else
  echo "!! 拉取失败或内容不对，用内嵌补丁" >> "$LOG"
fi

# 2) 兜底：直接在 build_dir 源码上修（防止 prepare 不重跑补丁）
python3 - <<'PYEOF' >> "$LOG" 2>&1
import re, glob
paths = glob.glob('/workdir/openwrt/build_dir/*/linux-mediatek_filogic/warp/warp_main.c')
print("warp_main.c:", paths)
for path in paths:
    s = open(path, encoding='utf-8', errors='replace').read()
    orig = s
    # 若已被旧补丁改成 void，改回 int 两处 return
    s = re.sub(r'static\s+void\s*\n(warp_remove\s*\()', r'static int\n\1', s)
    s = re.sub(r'(warp_remove\s*\(struct platform_device \*pdev\)\s*\{)', r'\1', s)
    # 定位函数体
    m = re.search(r'warp_remove\s*\(struct platform_device \*pdev\)\s*\{', s)
    if m:
        bs = s.index('{', m.start())
        depth = 0
        be = None
        for i in range(bs, len(s)):
            if s[i] == '{': depth += 1
            elif s[i] == '}':
                depth -= 1
                if depth == 0: be = i; break
        if be:
            body = s[bs:be]
            # warp_remove 内 return; -> return -1;（错误分支）
            body = body.replace('return;', 'return -1;')
            # 确保末尾有 return 0
            if not re.search(r'return\s+0\s*;', body):
                body = body.rstrip() + '\n\treturn 0;\n'
            s = s[:bs] + body + s[be:]
    if s != orig:
        open(path, 'w', encoding='utf-8').write(s)
        print("已修复 build_dir:", path)
    else:
        print("无需修改:", path)
PYEOF

echo "=== 校验 ===" >> "$LOG"
WF=$(find /workdir/openwrt/build_dir -path '*warp/warp_main.c' 2>/dev/null | head -1)
grep -n -A2 'warp_remove(struct platform_device' "$WF" 2>/dev/null | head -6 >> "$LOG"

cd /tmp/cichan
git add -A ci-state/warp_fix_result.txt 2>/dev/null
git -c user.name="github-actions[bot]" -c user.email="github-actions[bot]@users.noreply.github.com" \
    commit -q -m "ci: warp fix applied" 2>/dev/null
git push -q origin ci-debug 2>/dev/null

# 3) 重新 prepare + 编译 warp
cd /workdir/openwrt
find build_dir -path '*warp*' -name '.prepared*' -delete 2>/dev/null
rm -f build_dir/target-aarch64_cortex-a53_musl/linux-mediatek_filogic/warp/.built 2>/dev/null
make -j1 V=s package/mtk/drivers/warp/compile 2>&1 | tail -80 >> "$LOG"
echo "=== warp 重编退出码 ${PIPESTATUS[0]} ===" >> "$LOG"

cd /tmp/cichan
git add -A ci-state/warp_fix_result.txt 2>/dev/null
git -c user.name="github-actions[bot]" -c user.email="github-actions[bot]@users.noreply.github.com" \
    commit -q -m "ci: warp rebuild result" 2>/dev/null
git push -q origin ci-debug 2>/dev/null
echo "[fix] warp 修复+重编完成"
exit 0
