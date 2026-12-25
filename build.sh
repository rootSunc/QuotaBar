#!/bin/sh
# 编译并打包成 dist/QuotaBar.app（本机签名）
set -e
cd "$(dirname "$0")"
swift build -c release
app=dist/QuotaBar.app
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources/claude-plugin"
cp .build/release/QuotaBar "$app/Contents/MacOS/"
strip -x "$app/Contents/MacOS/QuotaBar"
cp Info.plist "$app/Contents/"
cp -R claude-plugin/.claude-plugin claude-plugin/hooks "$app/Contents/Resources/claude-plugin/"
rm -rf "$app/Contents/Resources/claude-plugin/.claude-plugin/types"
codesign --force --sign - "$app"
echo "$app"
