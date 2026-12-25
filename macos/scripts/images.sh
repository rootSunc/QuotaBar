#!/bin/sh
# 用示例数据重新生成 README 配图
set -e
cd "$(dirname "$0")/.."
swift build
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
for language in en zh; do
    mkdir "$work/$language"
    .build/debug/QuotaBar --png "$work/$language" --demo $([ $language = zh ] && echo --zh)
    swift scripts/images.swift "$work/$language" $language ../docs/images
done
