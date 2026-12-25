#!/bin/sh
# 编译并生成 dist/QuotaBar-Setup.exe。需要 .NET 10 SDK 以上和 NSIS；macOS、Linux 或 Windows 的 Git Bash 都能运行
# scripts/build.sh app  只编译到 dist/app
set -e
cd "$(dirname "$0")/.."
version=$(tr -d '\r\n' < ../VERSION)
rm -rf dist
dotnet publish src/QuotaBar -c Release -r win-x64 --self-contained -p:PublishReadyToRun=false -o dist/app -v quiet --nologo
echo dist/app
[ "$1" = app ] && exit 0

makensis=$(command -v makensis || echo "/c/Program Files (x86)/NSIS/makensis.exe")
"$makensis" -V2 -NOCD -DVERSION="$version" -DSIZE="$(du -sk dist/app | cut -f1)" -DSOURCE=dist/app -DICON=src/QuotaBar/QuotaBar.ico -DOUTPUT=dist/QuotaBar-Setup.exe installer/QuotaBar.nsi
cd dist
if command -v sha256sum >/dev/null; then sha256sum QuotaBar-Setup.exe; else shasum -a 256 QuotaBar-Setup.exe; fi | sed 's| \*|  |' | tee QuotaBar-Setup.exe.sha256
