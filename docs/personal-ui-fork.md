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

Offline component previews, using sample values and simplified supporting types (not a live app capture):

| Light | Dark |
| --- | --- |
| ![Light component preview](images/personal-ui/usage-panel-light.png) | ![Dark component preview](images/personal-ui/usage-panel-dark.png) |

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
Command Line Tools alone lack the SwiftUI macro plugin needed by current dependencies.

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
- Full app build and focused tests: blocked before compiling the modified views by missing
  `SwiftUIMacros.StateMacro` in the installed Command Line Tools.
- `make check`: stopped at the unchanged `Scripts/test_packaged_app_launch.py` check because
  its ambient-home fixture contained a `Library` directory. Earlier portable checks passed.
- SwiftLint: passed for all changed Swift files after pointing `TOOLCHAIN_DIR` at
  `/Library/Developer/CommandLineTools`.
- The modified provider header, metric header, title, spacing, and existing Canvas progress bar
  compile in a separate offline harness against the installed macOS 26.5 SDK. Supporting types
  are fixture stubs, so this is a component proof rather than a full application build.
  All 12 geometry/accessibility checks passed, and both appearances were rendered and inspected.
- No real provider fetches, account changes, live launch, or release publication were performed.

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
