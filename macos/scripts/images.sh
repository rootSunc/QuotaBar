#!/bin/sh
# Render README images from sample accounts.
set -e
cd "$(dirname "$0")/.."
swift build
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
for language in en zh; do
    mkdir "$work/$language"
    .build/debug/QuotaKite --png "$work/$language" --demo $([ $language = zh ] && echo --zh)
    swift scripts/images.swift "$work/$language" $language ../docs/images
done
