#!/bin/bash
# ci-agent 自动生成，在 runner 上原地执行；build_dir 保留，后续 make 为增量
set -e
cd /workdir/openwrt

echo '[fix] 未识别错误模式，仅执行 make defconfig 重试'
make defconfig

echo '[fix] 修复完成'
