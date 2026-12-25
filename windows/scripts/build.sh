#!/bin/sh
# Build dist/QuotaKite-Setup.exe with the .NET 10 SDK or later and NSIS.
# scripts/build.sh app  Publish to dist/app without creating the installer.
set -e
cd "$(dirname "$0")/.."
version=$(tr -d '\r\n' < ../VERSION)
rm -rf dist
dotnet publish src/QuotaKite -c Release -r win-x64 --self-contained -p:PublishReadyToRun=false -p:DebugType=None -o dist/app -v quiet --nologo
echo dist/app
[ "$1" = app ] && exit 0

makensis=$(command -v makensis || echo "/c/Program Files (x86)/NSIS/makensis.exe")
"$makensis" -V2 -NOCD -DVERSION="$version" -DSIZE="$(du -sk dist/app | cut -f1)" -DSOURCE=dist/app -DICON=src/QuotaKite/QuotaKite.ico -DOUTPUT=dist/QuotaKite-Setup.exe installer/QuotaKite.nsi
cd dist
if command -v sha256sum >/dev/null; then sha256sum QuotaKite-Setup.exe; else shasum -a 256 QuotaKite-Setup.exe; fi | sed 's| \*|  |' | tee QuotaKite-Setup.exe.sha256
