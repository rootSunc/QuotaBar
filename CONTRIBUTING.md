# Contributing

Issues and pull requests are welcome, in English or Chinese.

The most useful thing you can do is check a tool marked 🧪 in the [README](README.md#supported-tools) against your own subscription and [report whether the numbers match](https://github.com/rootSunc/QuotaBar/issues).

## Get started

You need macOS 14 or later and Xcode 16 or later.

```sh
make test      # run the tests
make build     # build dist/QuotaBar.app
make dmg       # build the universal installer
make images    # regenerate the README images
```

Useful while developing:

```sh
swift run QuotaBar --once                  # check every tool once and print the result
swift run QuotaBar --png <folder> --demo   # render the UI with sample data (add --zh for Chinese)
```

## Layout

```
Sources/QuotaBar/
  App/         Launch, menu bar item, menus, adding accounts
  Core/        Data model, refresh scheduling, settings, languages, update check
  Providers/   One file per tool
  UI/          Panel and menu bar drawing
  Support/     Files, HTTP, subprocesses, SQLite, JSON
Resources/     Info.plist, app icon, Claude Code plugin
Tests/         Parsing, rules and scheduling
scripts/       Build, icon and image scripts
docs/          Provider details, design notes (Chinese), images
```

## Add a tool

1. Add a case to `Provider` in `Sources/QuotaBar/Core/Model.swift`.
2. Add a `Source` in `Sources/QuotaBar/Providers/`. `Grok.swift` is a good example.
   - `discover` finds the accounts that are signed in.
   - `remote` fetches the quota.
   - Keep parsing in a separate `parse` function so it can be tested.
3. Register it in `Providers/Source.swift`.
4. Add a test with a sample response, and a section in `docs/providers.md`.

## Ground rules

- Use official commands, sign-ins saved by official tools, or local files. Never browser cookies.
- Never refresh or rewrite another tool's sign-in. Let that tool do it.
- Send a token only to the service it belongs to, and never write it to disk or logs.
- If usage is unknown, show it as unknown, not as 0%.
- No third-party dependencies.
- Give every string shown in the app in both languages: `L("English", "中文")`.
