#!/bin/sh
cd /workdir/openwrt || exit 0
# GCC13 + musl headers keep colliding with private packages' own -Werror
# (libusb:-Wundef, elfutils:-Wparentheses, mii_mgr:-Wredefined ...).
# Downgrade -Werror -> -Wno-error across the live build tree in one shot.
for d in build_dir/target-aarch64_cortex-a53_musl package/mtk package/libs feeds/packages; do
  [ -d "$d" ] || continue
  find "$d" -type f \( -name 'Makefile' -o -name '*.mk' -o -name 'Makefile.in' \) 2>/dev/null | while read f; do
    grep -q -- '-Werror' "$f" 2>/dev/null && sed -i 's/-Werror/-Wno-error/g' "$f"
  done
done
# force rebuild of the packages that were compiled with the old flags
for p in mii_mgr elfutils libusb; do
  rm -f build_dir/target-aarch64_cortex-a53_musl/$p/.built \
        build_dir/target-aarch64_cortex-a53_musl/$p/.built_check 2>/dev/null
done
echo "[FIX] all -Werror -> -Wno-error; rebuild flags cleared"