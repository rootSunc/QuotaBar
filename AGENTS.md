# Agent guide

Rules for every AI agent working in this repository. `CLAUDE.md` only imports this file, so edit the rules here.

## Commits

Use [Conventional Commits](https://www.conventionalcommits.org): `type(scope): summary`.

- **Types:** `feat`, `fix`, `docs`, `refactor`, `perf`, `test`, `build`, `ci`, `chore`, `revert`.
- **Scope is optional:** `macos`, `windows`, `shared`, or a tool such as `cursor`.
- **Summary:** English, imperative, lowercase first word, no trailing period, 72 characters or fewer.
- **Body:** leave it out when the summary is enough. Otherwise write one or two short sentences. If the commit covers several things, use up to five bullets, one short line each.
- Say what changed and why. Don't restate the diff.
- Mark breaking changes with `!`, as in `feat!: ...`.

```
feat(cursor): add official token usage

- Read usage events from cursor.com once an hour
- Count cached tokens in the totals
- Keep the larger of the official and local daily totals
```

## Language

- English is the project's main language. Write commits, pull requests, docs, issue templates and new code comments in English.
- Some existing code comments are in Chinese. Translate them when you change the code around them.
- The app's interface is in English and Simplified Chinese. Give every new interface string both.
- `README.md` is the source for `README.zh-CN.md`, `README.ja.md`, `README.ko.md` and `README.es.md`. When it changes, update every translation in the same commit.
- `docs/providers.md` is the source for `docs/providers.zh-CN.md`. Keep them in step too.

## Releases

Release titles, release notes and `CHANGELOG.md` are in English only. Don't add translations.

## Code

- `macos/` and `windows/` don't share code. When a rule or parser changes, change both and use the same test samples.
- Run the tests for what you changed:
  - macOS: `swift test --package-path macos`
  - Windows core: `dotnet test windows/tests/QuotaBar.Tests` (also runs on macOS and Linux)
- See [docs/building.md](docs/building.md) for builds and layout, and [docs/design.md](docs/design.md) for the reasons behind the rules.

## Files

- Don't commit build output, installers, logs, editor settings, or anything holding a sign-in, token or API key. Add new kinds of generated files to `.gitignore`.
- Use made-up accounts and tokens in tests, screenshots and docs.
