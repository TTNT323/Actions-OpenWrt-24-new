#!/bin/sh
cd /workdir/openwrt || exit 0
M=package/libs/elfutils/Makefile
if ! grep -q -- "-Wno-error=parentheses" "$M" 2>/dev/null; then
  sed -i '/^ifneq ($(CONFIG_GCC_USE_VERSION_11),y)/i TARGET_CFLAGS += -Wno-error=parentheses' "$M"
fi
rm -f build_dir/target-aarch64_cortex-a53_musl/elfutils-0.192/.built \
      build_dir/target-aarch64_cortex-a53_musl/elfutils-0.192/.built_check \
      staging_dir/target-aarch64_cortex-a53_musl/stamp/.elfutils_installed
echo "[FIX] elfutils -Wno-error=parentheses applied"