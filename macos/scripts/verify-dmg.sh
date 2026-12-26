#!/bin/sh
# Run on a clean Mac so SwiftPM cannot resolve resources in the original build tree.
set -eu
cd "$(dirname "$0")/.."
version=$(cat ../VERSION)
source_icons="$PWD/Sources/QuotaKite/ProviderIcons"
app_icon="$PWD/Resources/AppIcon.icns"
cd dist
shasum -a 256 -c QuotaKite.dmg.sha256
hdiutil verify QuotaKite.dmg

work=$(mktemp -d)
volume="$work/volume"
app="$work/QuotaKite.app"
cleanup() {
    if [ -d "$volume/QuotaKite.app" ]; then hdiutil detach "$volume"; fi
    rm -rf "$work"
}
trap cleanup EXIT
mkdir "$volume"
hdiutil attach -nobrowse -readonly -mountpoint "$volume" QuotaKite.dmg
ditto "$volume/QuotaKite.app" "$app"
hdiutil detach "$volume"

# Exercise the installed copy after ejecting the installer.
cd "$work"
bin="$app/Contents/MacOS/QuotaKite"
codesign --verify --deep --strict "$app"
for arch in arm64 x86_64; do lipo -archs "$bin" | grep -qw "$arch"; done
for key in CFBundleShortVersionString CFBundleVersion; do
    test "$(plutil -extract "$key" raw "$app/Contents/Info.plist")" = "$version"
done
cmp "$app_icon" "$app/Contents/Resources/AppIcon.icns"
for icon in "$source_icons"/*.png; do
    cmp "$icon" "$app/Contents/Resources/ProviderIcons/$(basename "$icon")"
done

for language in en zh; do
    mkdir "$language"
    set -- --png "$language" --demo
    if [ "$language" = zh ]; then set -- "$@" --zh; fi
    env -i HOME="$HOME" PATH=/usr/bin:/bin "$bin" "$@"
    for theme in light dark; do
        for view in menubar menubar-update panel panel-expanded tokens tokens-hover; do
            test -s "$language/$view-$theme.png"
        done
        if cmp -s "$language/tokens-$theme.png" "$language/tokens-hover-$theme.png"; then
            echo "Missing hover change ($language, $theme)" >&2
            exit 1
        fi
    done
    echo "Verified bundled icons and both themes ($language)"
done
