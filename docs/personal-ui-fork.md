---
summary: "Personal menu-card styling fork: scope, verification, and upstream updates."
read_when:
  - Working on the personal menu-card styling fork
  - Building or reviewing the polished usage panel
---

# Personal usage-panel styling

This fork changes the shared menu-card presentation. Provider fetchers, authentication,
account selection, settings, notifications, and the menu-bar icon layout remain upstream implementations.

The first iteration adds more breathing room, a clearer provider title, a compact plan badge,
and a larger percentage aligned opposite the quota window and its reset time.
The existing used/remaining labels, stale-measurement tint, warning markers, accessibility,
and layout-preserving live updates remain in use. The shared views also style Meta Muse (`museai`).

Production Overview views rendered with synthetic models (not live account values):

| Light | Dark |
| --- | --- |
| ![Light component preview](images/personal-ui/usage-panel-light.png) | ![Dark component preview](images/personal-ui/usage-panel-dark.png) |

The [narrow-width layout proof](images/personal-ui/layout-proof-light.png) covers a long reset time
and mixed Japanese/German/French text at a 296-point menu width.

## Source boundaries

- `Sources/CodexBar/Menu/UsageMenuCardLayout.swift`: shared spacing.
- `Sources/CodexBar/Menu/UsageMenuCardTitleView.swift`: provider typography.
- `Sources/CodexBar/Menu/MenuCardView.swift`: plan badge and metric-section spacing.
- `Sources/CodexBar/Menu/MenuCardMetricRow.swift`: spacing within each quota row.
- `Sources/CodexBar/Menu/UsageMenuCardHeaderAndUsageSectionView.swift`: percentage and reset layout.

Keep future changes in these presentation seams where possible to reduce conflicts when merging upstream.
Do not replace the hidden layout copies with live, height-changing text inside an open AppKit menu.

## Build and offline verification

The upstream supported build environment is Xcode 27 (see `docs/DEVELOPMENT.md`).
This fork also has an opt-in Command Line Tools route using an already installed macOS 26 SDK:

```sh
./Scripts/build_clt.sh build
CODEXBAR_POLISHED_SCREENSHOT_DIR="$PWD/.build/polished-panel" ./Scripts/build_clt.sh test-ui
./Scripts/build_clt.sh package debug
```

The default compatibility SDK is `/Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk`;
set `CODEXBAR_CLT_SDK` to another installed SDK 26 path if needed. The helper pins
`DEVELOPER_DIR` for its own process, leaving the system's `xcode-select` setting alone.
It uses SwiftPM's native build engine to avoid Xcode's asset compiler. It makes a local copy
of SwiftPM manifest interfaces, excluding stale private interfaces in this CLT installation,
and patches the pinned KeyboardShortcuts checkout's one environment-entry macro and three
Xcode previews. The patch is idempotent, checks the pinned revision and expected source,
and refuses to overwrite other edits. No system toolchain files are modified.

The app and widget source use explicit environment keys in place of `@Entry`. The compatibility
build selects the existing SDK 26 settings-picker workaround. SwiftFormat's `environmentEntry`
rule is disabled so formatting preserves these keys.

**Limitation:** the compatibility app omits the desktop WidgetKit extension, which uses
`xcodebuild` in upstream packaging. The menu-bar app, provider fetchers, settings, bundled CLI,
and watchdog are included. `test-ui` runs five offline Swift Testing suites directly against
the actual compiled app; it does not claim to run the full XCTest/SwiftPM test inventory.

For a regular Xcode build, the upstream commands remain available:

```sh
swift build --product CodexBar
make test-fast FILTER='UsageMenuCardLayoutTests|PolishedUsagePanelRenderTests|MenuCardStaleTintTests|MenuCardHeightFingerprintTests'
make check
```

`PolishedUsagePanelRenderTests` uses synthetic models only. It checks that percentage updates
keep the measured header height and that accessibility retains the used/remaining labels and reset time.
To render the production Overview views in light and dark appearances:

```sh
CODEXBAR_POLISHED_SCREENSHOT_DIR="$PWD/.build/polished-panel" \
  make test-fast FILTER=PolishedUsagePanelRenderTests
```

These checks need no real provider requests or Keychain reads. Do not enable live credential
checks as a substitute for offline rendering. Configure and validate the user's accounts separately
when live access is explicitly requested.

## Local verification on 2026-12-03

- Swift syntax parsing and SwiftFormat checks: passed for the changed files.
- A read-only Claude investigation identified the shared UI seams and the live-layout,
  stale-state, and percent-semantics constraints; implementation and acceptance remained with Codex.
- Initial default-SDK builds were blocked by missing `SwiftUIMacros.StateMacro`.
  The CLT compatibility build then compiled the full app, bundled its CLI and watchdog,
  and passed deep, strict code-signature verification. Xcode was not used by that build.
- The app, Helpers CLI, and symlinked Helpers CLI resource probes all passed, including
  probes with the source checkout unreadable. The broader upstream launch smoke check
  stopped in its separate cold WebKit-cache maintenance step (`no named stores`, exit 1).
  A separate normal-startup check, with network/user state isolated and the cold WebKit
  phase excluded, kept the packaged app alive for six seconds. This does not mark the
  broader upstream smoke script as passing.
- Five offline UI suites passed: 26 tests covering layout, accessibility, explicit environment
  entries, stale-bar tint, and height-cache fingerprints. The production Overview views were
  rendered in light/dark appearances, including the narrow-width translation proof, and inspected.
- `make check`: stopped at the unchanged `Scripts/test_packaged_app_launch.py` check because
  its ambient-home fixture contained a `Library` directory. Earlier portable checks passed.
- SwiftLint: passed for all changed Swift files after pointing `TOOLCHAIN_DIR` at
  `/Library/Developer/CommandLineTools`.
- The modified provider header, metric header, title, spacing, and existing Canvas progress bar
  compile in a separate offline harness against the installed macOS 26.5 SDK. Supporting types
  are fixture stubs, so this is a component proof rather than a full application build.
  All 12 geometry/accessibility checks passed, and both appearances were rendered and inspected.
- No real provider fetches, account changes, live account validation, or release publication were performed.

## Keeping the fork current

Keep `main` aligned with upstream and maintain the UI work on a separate branch:

```sh
git fetch upstream
git switch codex/polished-usage-panel
git merge upstream/main
```

Review upstream UI changes, rerun the offline render proofs, then package using the upstream
`Scripts/package_app.sh`. Its default ad-hoc signing mode disables the upstream update feed,
so local customizations are not automatically replaced by an upstream release.
