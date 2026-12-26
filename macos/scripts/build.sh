#!/bin/sh
# scripts/build.sh      Build dist/QuotaKite.app for this Mac.
# scripts/build.sh dmg  Build a universal app and package dist/QuotaKite.dmg.
# Set SIGN_IDENTITY for Developer ID signing. The default is ad hoc signing.
set -e
cd "$(dirname "$0")/.."
if [ "$1" = dmg ]; then archs="arm64 x86_64"; dmg=1; else archs=$(uname -m); dmg=; fi
# Build separately to avoid Xcode 16 language version errors on universal builds.
set --
bundle=
for arch in $archs; do
    options="-c release --product QuotaKite --arch $arch --scratch-path .build/$arch-release"
    swift build $options
    bin=$(swift build $options --show-bin-path)
    set -- "$@" "$bin/QuotaKite"
    bundle=$bin
done
app=dist/QuotaKite.app
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources/claude-plugin"
lipo -create "$@" -output "$app/Contents/MacOS/QuotaKite"
strip -x "$app/Contents/MacOS/QuotaKite"
cp Resources/Info.plist "$app/Contents/"
for key in CFBundleShortVersionString CFBundleVersion; do plutil -replace $key -string "$(cat ../VERSION)" "$app/Contents/Info.plist"; done
# Keep a single copy of the app icon where Finder can read it.
resources="$app/Contents/Resources/QuotaKite_QuotaKite.bundle"
cp -R "$bundle/QuotaKite_QuotaKite.bundle" "$resources"
if [ -d "$resources/Contents/Resources" ]; then resources="$resources/Contents/Resources"; fi
mv "$resources/AppIcon.icns" "$app/Contents/Resources/"
cp -R ../shared/claude-plugin/.claude-plugin ../shared/claude-plugin/hooks "$app/Contents/Resources/claude-plugin/"
rm -rf "$app/Contents/Resources/claude-plugin/.claude-plugin/types"
if [ -n "$SIGN_IDENTITY" ]; then codesign --force --options runtime --timestamp --sign "$SIGN_IDENTITY" "$app"; else codesign --force --sign - "$app"; fi
echo "$app"
[ -n "$dmg" ] || exit 0

stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
ditto "$app" "$stage/QuotaKite.app"
ln -s /Applications "$stage/Applications"
hdiutil create -quiet -volname QuotaKite -srcfolder "$stage" -format UDZO -ov dist/QuotaKite.dmg
(cd dist && shasum -a 256 QuotaKite.dmg | tee QuotaKite.dmg.sha256)
