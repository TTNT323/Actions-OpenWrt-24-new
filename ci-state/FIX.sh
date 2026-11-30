#!/bin/bash
# FIX: libusb 1.0.27 的 -Werror=undef 撞上 musl 头文件的 #if __AARCH64EB__ / #if __cplusplus
# 给 TARGET_CFLAGS 加 -Wno-error=undef 覆盖（TARGET_CFLAGS 输出在 AM_CFLAGS 之后）
set -u
cd /workdir/openwrt || exit 1
LOG=/tmp/fix-libusb.log
echo "[fix] $(date -u +%FT%TZ) libusb -Werror=undef 修复开始" | tee "$LOG"

MK="package/libs/libusb/Makefile"
python3 - "$MK" >>"$LOG" 2>&1 <<'PYEOF'
import sys
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
if 'Wno-error=undef' in s:
    print('[fix] 已含 -Wno-error=undef，跳过')
else:
    anchor = 'include $(INCLUDE_DIR)/package.mk'
    if anchor in s:
        s = s.replace(anchor, 'TARGET_CFLAGS += -Wno-error=undef\n' + anchor, 1)
        open(p, 'w', encoding='utf-8').write(s)
        print('[fix] 已插入 TARGET_CFLAGS += -Wno-error=undef 到 ' + p)
    else:
        print('[fix] !! 锚点未找到'); sys.exit(1)
PYEOF
FIXRC=$?
if [ "$FIXRC" -ne 0 ]; then echo "[fix] python 修改失败 rc=$FIXRC" | tee -a "$LOG"; exit 1; fi

rm -f build_dir/target-aarch64_cortex-a53_musl/libusb-1.0.27/.built
rm -f build_dir/target-aarch64_cortex-a53_musl/libusb-1.0.27/.built_check
rm -f staging_dir/target-aarch64_cortex-a53_musl/stamp/.libusb-1.0_installed
rm -f staging_dir/target-aarch64_cortex-a53_musl/stamp/.fxload_installed
echo "[fix] 已清除 libusb 构建标记，强制重编" | tee -a "$LOG"
grep -n 'TARGET_CFLAGS' "$MK" | tee -a "$LOG"
echo "[fix] 完成" | tee -a "$LOG"
exit 0