# Building from source

The two apps share their design and behavior, but not their code: each uses its platform's own language and UI toolkit.

## macOS

You need macOS 14 or later and Xcode 16 or later.

```sh
cd macos
make test      # run the tests
make install   # build and copy to /Applications (quit QuotaBar first)
make dmg       # build the universal installer
make images    # regenerate the README images
swift run QuotaBar --once                  # check every tool once and print the result
swift run -c release QuotaBar --tokens     # count token usage from scratch and print it
swift run QuotaBar --png <folder> --demo   # render the UI with sample data (add --zh for Chinese)
```

## Windows

You need the .NET 10 SDK or later, and [NSIS](https://nsis.sourceforge.io) for the installer. The core library and its tests also run on macOS and Linux. Run these in Git Bash:

```sh
cd windows
dotnet test tests/QuotaBar.Tests           # run the tests
dotnet run --project src/QuotaBar          # run the app
scripts/build.sh                           # build dist/QuotaBar-Setup.exe
dist/app/QuotaBar.exe --once               # check every tool once and print the result
dist/app/QuotaBar.exe --png <folder>       # render the UI with sample data (add --zh for Chinese)
```

## Layout

```
macos/
  Sources/QuotaBar/   App, Core, Providers, UI, Support
  Tests/              Parsing, rules and scheduling
  Resources/          Info.plist and app icon
  scripts/            Build, icon and image scripts
windows/
  src/QuotaBar.Core/  Core, Providers, Support (no UI, runs on any OS)
  src/QuotaBar/       Tray icon, panel, menus, dialogs
  tests/              Parsing, rules and scheduling
  installer/          NSIS script
  scripts/            Build script and installer smoke test
shared/claude-plugin/ Claude Code plugin used by both apps
docs/                 Provider details, design notes (Chinese), images
VERSION               The version of both apps
```
