#!/bin/sh
# scripts/build.sh      编译本机架构，打包成 dist/QuotaBar.app
# scripts/build.sh dmg  编译通用架构（Apple 芯片 + Intel），再生成 dist/QuotaBar.dmg
# 有 Developer ID 证书时设置 SIGN_IDENTITY；否则只做本机签名
set -e
cd "$(dirname "$0")/.."
if [ "$1" = dmg ]; then set -- --arch arm64 --arch x86_64; dmg=1; else set --; dmg=; fi
swift build -c release --product QuotaBar "$@"
bin=$(swift build -c release --product QuotaBar "$@" --show-bin-path)
app=dist/QuotaBar.app
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources/claude-plugin"
cp "$bin/QuotaBar" "$app/Contents/MacOS/"
strip -x "$app/Contents/MacOS/QuotaBar"
cp Resources/Info.plist "$app/Contents/"
cp Resources/AppIcon.icns "$app/Contents/Resources/"
cp -R Resources/claude-plugin/.claude-plugin Resources/claude-plugin/hooks "$app/Contents/Resources/claude-plugin/"
rm -rf "$app/Contents/Resources/claude-plugin/.claude-plugin/types"
if [ -n "$SIGN_IDENTITY" ]; then codesign --force --options runtime --timestamp --sign "$SIGN_IDENTITY" "$app"; else codesign --force --sign - "$app"; fi
echo "$app"
[ -n "$dmg" ] || exit 0

stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
ditto "$app" "$stage/QuotaBar.app"
ln -s /Applications "$stage/Applications"
hdiutil create -quiet -volname QuotaBar -srcfolder "$stage" -format UDZO -ov dist/QuotaBar.dmg
(cd dist && shasum -a 256 QuotaBar.dmg | tee QuotaBar.dmg.sha256)
