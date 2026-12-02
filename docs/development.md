# Development Guide

Technical notes for building Cairn from source and contributing. Product spec lives in
[PRD.md](../PRD.md); repository conventions live in [AGENTS.md](../AGENTS.md).

## Prerequisites

- Xcode 26+ on a compatible macOS host, with SDKs for the platforms being built.
  The source uses Liquid Glass APIs from the 26 SDKs with older-OS fallbacks.
  App deployment targets remain macOS 14 and iOS/iPadOS 17; `project.yml` selects
  Swift 5.10 language mode with complete strict concurrency checking.
- Homebrew packages: `xcodegen`, `swiftlint`. The shared Claude Code hook in
  `.claude/settings.json` lints edited Swift files when SwiftLint is installed.
  ```sh
  brew install xcodegen swiftlint
  ```

No Apple Developer account is required for local builds. The shipped entitlements are
sandbox + network client + user-selected files, plus the lookup exception the Mac
updater's installer needs, and the Makefile signs with an ad-hoc identity.

The macOS build links [Sparkle](https://sparkle-project.org) for updates, the
project's only package dependency. Xcode downloads it on the first build; iOS
and iPadOS builds do not include it.

## Build & Run

The Xcode project is **not** committed — it is regenerated from [`project.yml`](../project.yml)
via [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```sh
make gen          # generate Cairn.xcodeproj
make open         # generate + open in Xcode
make build        # xcodebuild for macOS (ad-hoc signed)
make test         # run unit tests
make lint         # run SwiftLint (incl. i18n custom rules)
make clean        # wipe project + build artifacts
```

The default destination is Apple silicon macOS. Override `DESTINATION` when needed:

```sh
make build DESTINATION='generic/platform=iOS Simulator'
```

For a physical iPhone or iPad, run `make open`, select your device and Personal Team
in Xcode's Signing & Capabilities settings, and run the app. Local Xcode signing
selections can be overwritten by project regeneration; keep personal team IDs out
of shared project settings.

## Validation

Follow the scope and authorization rules in [AGENTS.md](../AGENTS.md). Explanation,
diagnosis, and review requests do not authorize fixes; static review alone does
not authorize tests, runtime probes, or a wider audit. The workflow below applies
to authorized implementation work.

Choose checks for the change: review links and content for documentation edits;
run focused tests for domain behavior; build affected platforms for code changes.
Shared UI and platform API changes should also be checked on macOS and iOS when
the SDKs are available. For visual changes, inspect the affected layout and
interaction, including language overrides, accessibility, and resizing as relevant.

To run one existing test class (or `Class/testMethod`) with the Makefile's local
signing settings:

```sh
make test ONLY=CairnTests/SnapshotServiceTests
```

Replace the test class or `DESTINATION` as needed; simulator tests require a concrete
installed simulator destination, not a generic build destination.

Makefile builds filter `xcodebuild` output to errors, warnings, test counts, and
the final status line while preserving its exit status; run with `LOG_FILTER=cat`
for the full log. DerivedData lives in `build/DerivedData` per checkout, so
parallel git worktrees do not share build state.

Use `make test` when the change's impact or a concrete risk warrants the full
macOS suite, or an authorized release workflow requires it. Use `make lint` for Swift changes.
Add regression tests for meaningful behavior, not tests that mirror low-risk
implementation or only assert versions, counts, wording, or field order. Small
demos and version updates should not introduce test frameworks, checkers, or CI
gates. Documentation-only edits do not need an app build or test run.

Domain tests use in-memory SwiftData containers and injected FX stubs. The test
bundle is app-hosted, however, and some tests/previews use `UserDefaults.standard`;
in-memory model fixtures alone do not isolate app startup or settings. Use
disposable data and isolated settings when exercising imports, migrations, or
settings changes. Report checks that could not run and fix failures caused by
the change; after checks pass, repeat or broaden them only for new changes,
failures, or concrete risks. Report unrelated, non-blocking findings without
fixing them. Stop when acceptance criteria are met and summarize changed files,
validation results, and checks not performed.

### Sample data

Use the mock dataset [`example/cairn-mock-data.json`](../example/cairn-mock-data.json)
as the sample data for manual testing, visual review, and screenshots, so every
check sees the same members, accounts, currencies, history, and possession
photos. It is a complete backup: import it with **Settings → Import Backup** only
into a disposable store, such as a simulator or a separate build instance, because
importing replaces all existing data. Never import it into the user's store.
Regenerate it with `python3 example/generate_mock.py` (see
[`example/README.md`](../example/README.md)) rather than editing the JSON by hand.

The screenshot scripts load it automatically (see
[Sample-data screenshots](#sample-data-screenshots)). Unit tests keep focused
in-memory fixtures that construct only the data each case needs, and SwiftUI
previews keep `PreviewSampleData`.

## UI layout and visual review

Follow [DESIGN.md](../DESIGN.md) for the 「私人银行」 visual system. Use the palette
tokens in [`GlassCardStyle.swift`](../Cairn/Shared/UI/GlassCardStyle.swift) and the
shared section, row, and hero components in `Cairn/Shared/UI/Ledger*.swift`; take
gain/loss colors from `ChangeTone` rather than hard-coding red or green. Match neighboring screens
and reuse shared spacing or sizing values for related components; introduce a
shared layout constant when repeated values need to stay synchronized.

For alignment, choose the intended content edges and columns first. Align mixed
font sizes by text baseline where they belong on one line. Give repeated icons a
consistent slot, and align form labels, input fields, headers, and totals using
shared columns. Independent `Spacer()` layouts in each row can drift with content;
prefer `Grid`, `Table`, or shared column sizing where cross-row alignment matters.
Keep numeric columns trailing-aligned with monospaced digits. Do not insert spaces
or repeatedly nudge individual rows to simulate alignment.

For UI implementation, inspect affected screens in a preview, simulator, or
running app. Use the mock dataset described in [Sample data](#sample-data) and isolate settings as
described above. Choose the cases that exercise the change; this is not a full
device/locale matrix for every UI edit:

- **Layout:** compact and expanded widths, relevant iPhone/iPad orientations,
  consistent card edges/insets, text baselines, row columns, and button alignment.
- **Content:** long English/Chinese labels, large or negative amounts, and missing
  values. Important amounts and actions must remain legible without clipping.
- **Appearance and access:** light/dark mode for surface changes, larger text for
  sizing changes, and appropriate contrast, labels, focus, and hit areas.
- **State:** affected empty/populated, loading/error, focused, or keyboard-visible
  states. Optional subtitles and badges should not shift unrelated columns.

For visual refinements, compare before/after at the same viewport and with the
same data; inspect screenshots for alignment and the running UI for interaction.
Fix visible defects caused by the change or blocking its acceptance, then recheck
the affected area. Report other findings without expanding scope. Summarize which
cases were inspected and any unavailable checks.

### Sample-data screenshots

Debug builds accept `-CairnMockData <path>`, which restores that backup file into
an in-memory store instead of opening the persistent store, and
`-CairnScreen dashboard|assets|accounts|settings` to choose the initial screen.
(`-CairnSampleData` still seeds the smaller `PreviewSampleData` graph.) The
screenshot scripts load `example/cairn-mock-data.json` this way (override with
`MOCK_DATA=<path>`) and also pass onboarding, home currency (USD), language, and
appearance settings as launch arguments, which are read for that launch only, so
the user's store and saved settings are not used.

```sh
make screenshot-ios SCREEN=assets LANG_CODE=zh-Hans APPEARANCE=dark
```

This builds for the iOS Simulator, installs over the booted simulator's Cairn
(set `DEVICE=<udid>` for another), and writes
`build/screenshots/ios-<screen>-<lang>-<appearance>.png`. Its data container is
left untouched. `make screenshot` is the macOS equivalent and writes
`build/screenshots/<screen>-<lang>-<appearance>.png`. Because the sandboxed app can
only read inside its container, it stages the mock file in
`~/Library/Containers/com.zhuangqh.cairn/Data/tmp` for the run and deletes it
afterwards. It needs Screen Recording permission for the terminal, launches a
separate instance from `build/`, and exits
if one from that build is already running. Instances from Xcode or `/Applications`
are left alone. The scripts cover launch state only; use the running app for
interaction, resizing, and larger text.

## Release Builds

Publishing or pushing a release requires user confirmation under
[AGENTS.md](../AGENTS.md); preparing a local build does not authorize those actions.

Pushing a tag named `v*` (for example `v0.1.0`) runs the GitHub release workflow:

1. Check the release inputs (`make release-check`): the tag matches
   `MARKETING_VERSION`, `CURRENT_PROJECT_VERSION` is higher than every build in
   the update feed, `release-notes/x.y.z.md` exists, and the app carries the
   feed's public key.
2. Install `xcodegen` and `swiftlint`, then run SwiftLint and the macOS test
   suite with ad-hoc signing.
3. Build `build/Cairn-x.y.z.dmg` with the shipped entitlements.
4. Sign the DMG for the update feed (`make appcast`) and publish it to a GitHub
   Release with `release-notes/x.y.z.md` as the notes.
5. Commit the new feed to `docs/appcast.xml` on `main`, ask GitHub Pages to
   rebuild, and wait until the published feed lists the version.

Manual `workflow_dispatch` runs build the same DMG and expose it as a workflow
artifact. They do not publish a release or touch the feed.

To prepare a release, raise `MARKETING_VERSION` and `CURRENT_PROJECT_VERSION` in
`project.yml` and write `release-notes/x.y.z.md` in English. The same text
becomes the GitHub Release notes and the notes in the app's update window, so
keep it to headings, lists, and emphasis.

### Mac updates

Installed copies of Cairn read `https://zhuangqh.github.io/cairn/appcast.xml`
(GitHub Pages, from `docs/appcast.xml`) once a day and download the DMG from the
GitHub Release. The updater's settings live in
[`Cairn/Support/Info-macOS.plist`](../Cairn/Support/Info-macOS.plist) and
[`AppUpdater`](../Cairn/Core/Services/AppUpdater.swift). Debug builds never start
the updater, so the Settings button and menu item are disabled there.

`docs/appcast.xml` is written only by the release workflow; do not edit it by
hand except to withdraw a release.

#### Update signing key

Every update is signed with an Ed25519 key. Cairn installs an update only when
the signature matches `SUPublicEDKey` in `Info-macOS.plist`, which is the whole
of the protection, because the builds are not signed with a Developer ID. Set it
up once, on the maintainer's Mac, after a `make build` has downloaded Sparkle:

```sh
BIN=build/DerivedData/SourcePackages/artifacts/sparkle/Sparkle/bin
$BIN/generate_keys                 # creates the key in the login Keychain, prints the public key
$BIN/generate_keys -x sparkle.key  # exports the private key to a file
gh secret set SPARKLE_ED_PRIVATE_KEY < sparkle.key
```

Put the printed public key in `SUPublicEDKey`, store `sparkle.key` somewhere
offline, and delete the working copy. Never commit the private key.

If the key is lost, no further update can be delivered to installed copies:
publish a build with a new key and ask users to download it by hand once.

#### If the feed step fails

A release whose last steps fail is published on GitHub but not offered to
installed copies. Do not re-run the job or re-tag: a rebuilt DMG would not match
the published one. Instead, rebuild the feed from the published DMG, signing
with the Keychain key:

```sh
gh release download vx.y.z --pattern 'Cairn-x.y.z.dmg' --dir build
make appcast VERSION=x.y.z
cp build/appcast/appcast.xml docs/appcast.xml
```

Commit `docs/appcast.xml` to `main` and push. A push from a maintainer's own
account starts the Pages build.

#### Withdrawing a release

1. Remove the release's `<item>` from `docs/appcast.xml` on `main` and push, so
   no more copies are offered it.
2. Mark the GitHub Release as a pre-release, or delete it, so the download page
   stops recommending it.
3. Fix forward: release a new version with a higher `CURRENT_PROJECT_VERSION`.
   Copies that already installed the withdrawn build update to it normally;
   there is no downgrade.

#### Testing an update locally

Use a copy of the repository with a different bundle identifier, a throwaway
key, and a feed served from `127.0.0.1`, so the installed Cairn and its data are
never involved. Build two versions, install the older one in `/Applications`,
generate a feed for the newer DMG with `generate_appcast`, and run
**Check for Updates…**. Local HTTP needs `NSAllowsLocalNetworking` in the test
copy's `Info-macOS.plist`.

## Project Structure

```
Cairn/
├─ App/          # CairnApp, RootView, tab container
├─ Features/     # Dashboard / Overview / Accounts / Snapshots / Assets / Settings
├─ Core/
│  ├─ Models/         # SwiftData @Model types
│  ├─ Persistence/    # ModelContainer (local-only)
│  └─ Services/       # Domain services: Holding, Snapshot, Backup; AppUpdater (macOS)
├─ Shared/
│  ├─ L10n/           # Localization helpers
│  └─ Formatters/     # Currency catalog, formatters
├─ Resources/
│  ├─ Localizable.xcstrings   # Single source of truth for user-facing strings
│  └─ Assets.xcassets
└─ Support/
   ├─ Cairn.entitlements      # Sandbox + network client + user-selected file access + updater lookup
   └─ Info-macOS.plist        # Updater keys, merged into the generated Info.plist on macOS
```

## Localization

**All user-facing strings live in [`Cairn/Resources/Localizable.xcstrings`](../Cairn/Resources/Localizable.xcstrings)**
(Xcode String Catalog). `Text("overview.title")` and friends are auto-localized by SwiftUI.
See PRD §5.5 for the hard rules.

The SwiftLint config includes custom rules that fail the build if `Text(...)`, `.navigationTitle(...)`
or `Button(...)` contain untokenized free-form English.

## Contributing

Pull requests welcome. Before opening one:

1. Run the checks appropriate to the change above and describe the results or
   limitations in the PR. Release CI requires the full macOS suite and lint.
2. Any new user-facing text has keys in `Localizable.xcstrings` with both `en` and `zh-Hans`
   translations.
3. Keep one logical change per commit and follow the commit standards below.

### Commit preparation and messages

For an authorized commit task, inspect the working tree and index, stage only the
intended files or hunks, then check the staged result:

```sh
git status --short
git diff --cached --stat
git diff --cached --check
```

Read each patch once, not before and again after staging. An agent that made
the changes in the current session already knows them and confirms the scope
from the stat; read the patch (`git diff --cached -U1 -- <path>`) for work it did
not author or for any file whose stat is unexpected. Show only changed lines for
bulky files such as string catalogs. If the index changes after review, inspect
the updated staged content. Preserve unrelated work and existing
staging; ask the user to resolve unrelated staged changes rather than silently
including or unstaging them. Do not create an empty commit to complete a task.

Use the [Conventional Commits 1.0.0 format](https://www.conventionalcommits.org/en/v1.0.0/):

```text
<type>[optional scope][!]: <summary>

[optional body explaining why and any relevant validation]

[optional footers]
```

Choose the type from the actual change: `feat` adds behavior, `fix` corrects a bug,
`docs` changes documentation, and `refactor` changes structure without changing
behavior. Use `test`, `perf`, `build`, `ci`, or `chore` where they fit. The optional
scope identifies an area such as `snapshots`, `ui`, or `agents`. Write a concise
imperative summary describing the result, not a vague message such as "update
files". For example:

```text
docs(agents): define staged diff review and commit standards
```

For simple changes, a subject alone is sufficient. Use a body for motivation,
non-obvious consequences, and useful validation details; do not claim checks that
were not run. Use `!` or a `BREAKING CHANGE:` footer only for an actual incompatible
change, and describe its impact and migration path.

Prepare the proposed scope and message before requesting commit confirmation.
Committing does not authorize a push, amend, or other history rewrite. After an
authorized commit, report its ID, what it contains, validation results, and any
remaining staged or unstaged work. These instructions do not require commit hooks,
message linters, or new CI gates.
