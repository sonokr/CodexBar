#!/usr/bin/env bash
# Opt-in local build with the SDKs already installed by Command Line Tools.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
MODE="${1:-build}"
if [[ $# -gt 0 ]]; then shift; fi
case "$MODE" in
  build|test-ui|package) ;;
  *) echo "Usage: $0 [build|test-ui|package] [arguments...]" >&2; exit 2 ;;
esac

# Keep this route independent of xcode-select and any concurrent Xcode download.
export DEVELOPER_DIR="${CODEXBAR_CLT_DEVELOPER_DIR:-/Library/Developer/CommandLineTools}"
if [[ ! -d "$DEVELOPER_DIR" ]]; then
  echo "Missing Command Line Tools directory: $DEVELOPER_DIR" >&2
  exit 1
fi

SDK="${CODEXBAR_CLT_SDK:-/Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk}"
if [[ ! -d "$SDK" ]]; then
  echo "Missing compatibility SDK: $SDK. Set CODEXBAR_CLT_SDK to an installed SDK 26 path." >&2
  exit 1
fi
SDK="$(cd "$SDK" && pwd -P)"
SDK_VERSION="$(xcrun --sdk "$SDK" --show-sdk-version)"
case "$SDK_VERSION" in
  26.*) ;;
  *) echo "This compatibility route requires SDK 26 (found $SDK_VERSION)." >&2; exit 1 ;;
esac

SWIFT_EXECUTABLE="$(xcrun --find swift)"
PM_LIBS="$(dirname "$(dirname "$SWIFT_EXECUTABLE")")/lib/swift/pm"
LOCAL_PM_LIBS="$ROOT/.build/clt-support/pm"
# Some CLT installs contain stale private interfaces beside newer public interfaces.
# Use a local copy; never alter the system toolchain.
python3 - "$PM_LIBS" "$LOCAL_PM_LIBS" <<'PY'
import shutil
import sys
from pathlib import Path

source, destination = map(Path, sys.argv[1:])
for name in ("ManifestAPI", "PluginAPI"):
    if (source / name).is_dir():
        shutil.copytree(source / name, destination / name, dirs_exist_ok=True,
                        ignore=shutil.ignore_patterns("*.private.swiftinterface"))
        for stale in (destination / name).rglob("*.private.swiftinterface"):
            stale.unlink()
PY
export SWIFTPM_CUSTOM_LIBS_DIR="$LOCAL_PM_LIBS"
swift package resolve

# The pinned KeyboardShortcuts package has one @Entry and three Xcode-only previews.
# Expand the entry and exclude previews only in this opt-in build. Refuse to replace
# any user edits or an unexpected package revision. Re-running this patch is idempotent.
python3 - "$ROOT" <<'PY'
import json
import subprocess
import sys
from pathlib import Path

root = Path(sys.argv[1])
package = root / ".build/checkouts/KeyboardShortcuts"
pins = json.loads((root / "Package.resolved").read_text())["pins"]
revision = next(pin["state"]["revision"] for pin in pins if pin["identity"] == "keyboardshortcuts")
actual = subprocess.check_output(["git", "-C", str(package), "rev-parse", "HEAD"], text=True).strip()
if actual != revision:
    raise SystemExit("KeyboardShortcuts checkout does not match Package.resolved; refusing to patch.")

for name in ("ConflictPolicy.swift", "Recorder.swift"):
    relative = "Sources/KeyboardShortcuts/" + name
    path = package / relative
    original = subprocess.check_output(["git", "-C", str(package), "show", "HEAD:" + relative], text=True)
    if name == "ConflictPolicy.swift":
        before = "extension EnvironmentValues {\n\t@Entry\n\tvar keyboardShortcutsConflictPolicy = KeyboardShortcuts.ConflictPolicy.default\n}"
        after = """// CODEXBAR_CLT_COMPAT: equivalent explicit environment entry.
private struct KeyboardShortcutsConflictPolicyKey: EnvironmentKey {
    static var defaultValue: KeyboardShortcuts.ConflictPolicy { .default }
}

extension EnvironmentValues {
    var keyboardShortcutsConflictPolicy: KeyboardShortcuts.ConflictPolicy {
        get { self[KeyboardShortcutsConflictPolicyKey.self] }
        set { self[KeyboardShortcutsConflictPolicyKey.self] = newValue }
    }
}"""
        if original.count(before) != 1:
            raise SystemExit("Unexpected ConflictPolicy.swift; review the compatibility patch.")
        patched = original.replace(before, after)
    else:
        if original.count("#Preview {") != 3 or not original.endswith("#endif\n"):
            raise SystemExit("Unexpected Recorder.swift; review the compatibility patch.")
        start = original.index("#Preview {")
        patched = (original[:start] + "#if !CODEXBAR_CLT_COMPAT\n" + original[start:-len("#endif\n")]
                   + "#endif\n#endif\n")
    current = path.read_text()
    if current not in (original, patched):
        raise SystemExit(f"Existing changes in {path}; refusing to overwrite them.")
    if current != patched:
        path.chmod(path.stat().st_mode | 0o200)
        path.write_text(patched)
PY

ARGS=(--build-system native --sdk "$SDK" -j "${CODEXBAR_CLT_JOBS:-4}" -Xswiftc -DCODEXBAR_CLT_COMPAT)
case "$MODE" in
  build)
    exec swift build "${ARGS[@]}" --product CodexBar "$@"
    ;;
  test-ui)
    source "$ROOT/Scripts/test_environment.sh"
    swift build "${ARGS[@]}" --product CodexBar
    BINARIES="$(swift build "${ARGS[@]}" --show-bin-path)"
    exec python3 "$ROOT/Scripts/run_clt_ui_tests.py" "$SDK" "$SWIFT_EXECUTABLE" "$BINARIES" "$@"
    ;;
  package)
    export CODEXBAR_CLT_COMPAT=1
    export CODEXBAR_MACOS_SDK_PATH="$SDK"
    if [[ $# -eq 0 ]]; then set -- debug; fi
    exec "$ROOT/Scripts/package_app.sh" "$@"
    ;;
esac
