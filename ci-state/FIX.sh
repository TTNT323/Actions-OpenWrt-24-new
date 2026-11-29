#!/bin/bash
# 6.6 内核修复 conninfra：
#   007 补丁是 6.11+ 专用（remove 回调改 void 且删掉 return 0），
#   在 6.6 会导致 -Werror 编译失败。正确做法：禁用该补丁并重新解包。
set +e
cd /workdir/openwrt || exit 1

LOG=/tmp/cichan/ci-state/fix_result2.txt
: > "$LOG"

PATCH_DIR="/workdir/openwrt/package/mtk/drivers/conninfra/patches"
P007="$PATCH_DIR/007-since-v6.11-fix-platform_driver-expect-void-in-remove-callback.patch"

# 1) 禁用 007 补丁
if [ -f "$P007" ]; then
  mv "$P007" "$P007.disabled-for-6.6"
  echo "已禁用 007 补丁 (6.11+ only)" >> "$LOG"
fi

# 2) 兜底：直接修 build_dir 里已被补丁改过的源码（含补回 return 0）
python3 - <<'PYEOF' >> "$LOG" 2>&1
import re, glob
paths = glob.glob('/workdir/openwrt/build_dir/*/linux-mediatek_filogic/conninfra/platform/consys_hw.c')
print("目标文件:", paths)
for path in paths:
    s = open(path, encoding='utf-8', errors='replace').read()
    orig = s
    s = re.sub(r'(\bstatic\s+)void(\s+mtk_conninfra_remove\s*\()', r'\1int\2', s)
    s = re.sub(r'\bvoid(\s+mtk_conninfra_remove\s*\([^;]*?\)\s*\{)', r'int\1', s)
    # 定位函数体，确保结尾有 return 0;
    m = re.search(r'mtk_conninfra_remove\s*\([^)]*\)\s*\{', s)
    if m:
        bs = s.index('{', m.start())
        depth = 0
        be = None
        for i in range(bs, len(s)):
            if s[i] == '{': depth += 1
            elif s[i] == '}':
                depth -= 1
                if depth == 0:
                    be = i
                    break
        if be:
            body = s[bs:be]
            body = body.replace('return;', 'return 0;')
            if not re.search(r'return\s+[^;]+;', body):
                body = body.rstrip() + '\n\treturn 0;\n'
            s = s[:bs] + body + s[be:]
    if s != orig:
        open(path, 'w', encoding='utf-8').write(s)
        print("已修复源码:", path)
    else:
        print("源码无需修改:", path)
PYEOF

echo "=== 校验 ===" >> "$LOG"
C_FILE=$(find /workdir/openwrt/build_dir -path '*conninfra/platform/consys_hw.c' 2>/dev/null | head -1)
grep -n -A2 'static int mtk_conninfra_remove\|^int mtk_conninfra_remove' "$C_FILE" 2>/dev/null >> "$LOG"

cd /tmp/cichan
git add -A ci-state/fix_result2.txt 2>/dev/null
git -c user.name="github-actions[bot]" -c user.email="github-actions[bot]@users.noreply.github.com" \
    commit -q -m "ci: conninfra fix applied" 2>/dev/null
git push -q origin ci-debug 2>/dev/null

# 3) 删除 prepared 标记，让 conninfra 用禁用补丁后的源码重新 prepare + 编译
cd /workdir/openwrt
find build_dir -path '*conninfra*' -name '.prepared*' -delete 2>/dev/null
rm -f build_dir/target-aarch64_cortex-a53_musl/linux-mediatek_filogic/conninfra/.built 2>/dev/null
make -j1 V=s package/mtk/drivers/conninfra/compile 2>&1 | tail -100 >> "$LOG"

echo "=== 重编退出码: ${PIPESTATUS[0]} ===" >> "$LOG"
cd /tmp/cichan
git add -A ci-state/fix_result2.txt 2>/dev/null
git -c user.name="github-actions[bot]" -c user.email="github-actions[bot]@users.noreply.github.com" \
    commit -q -m "ci: conninfra rebuild result" 2>/dev/null
git push -q origin ci-debug 2>/dev/null
echo "[fix] 完成"
exit 0
