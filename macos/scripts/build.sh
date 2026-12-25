#!/bin/sh
# scripts/build.sh      编译本机架构，打包成 dist/QuotaBar.app
# scripts/build.sh dmg  编译通用架构（Apple 芯片 + Intel），再生成 dist/QuotaBar.dmg
# 有 Developer ID 证书时设置 SIGN_IDENTITY；否则只做本机签名
set -e
cd "$(dirname "$0")/.."
if [ "$1" = dmg ]; then archs="arm64 x86_64"; dmg=1; else archs=$(uname -m); dmg=; fi
# 逐个架构编译再合并：Xcode 16 一次编译两种架构会报语言版本错误
set --
for arch in $archs; do
    options="-c release --product QuotaBar --arch $arch --scratch-path .build/$arch-release"
    swift build $options
    set -- "$@" "$(swift build $options --show-bin-path)/QuotaBar"
done
app=dist/QuotaBar.app
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources/claude-plugin"
lipo -create "$@" -output "$app/Contents/MacOS/QuotaBar"
strip -x "$app/Contents/MacOS/QuotaBar"
cp Resources/Info.plist "$app/Contents/"
for key in CFBundleShortVersionString CFBundleVersion; do plutil -replace $key -string "$(cat ../VERSION)" "$app/Contents/Info.plist"; done
cp Resources/AppIcon.icns "$app/Contents/Resources/"
cp -R ../shared/claude-plugin/.claude-plugin ../shared/claude-plugin/hooks "$app/Contents/Resources/claude-plugin/"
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
