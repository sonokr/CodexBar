#!/usr/bin/env python3
"""Run the offline UI suites with CLT's bundled Swift Testing, without XCTest."""

import os
import shlex
import subprocess
import sys
from pathlib import Path


def main() -> int:
    root = Path(__file__).resolve().parent.parent
    sdk, swift, binaries = map(Path, sys.argv[1:4])
    frameworks = Path(os.environ["DEVELOPER_DIR"]) / "Library/Developer/Frameworks"
    if not (frameworks / "Testing.framework").is_dir():
        raise SystemExit("This CLT install does not include Testing.framework.")
    output = root / ".build/clt-ui-tests"
    output.mkdir(parents=True, exist_ok=True)
    runner = output / "Runner.swift"
    runner.write_text("""import AppKit
import Darwin
import Testing

@main
struct CLTUITestRunner {
    @MainActor static func main() async {
        _ = NSApplication.shared
        let result: CInt = await Testing.__swiftPMEntryPoint()
        exit(result)
    }
}
""")
    # SwiftPM's list has shell quoting; ld's -filelist expects literal paths, one per line.
    objects = shlex.split((binaries / "CodexBar.product/Objects.LinkFileList").read_text())
    object_list = output / "objects.txt"
    object_list.write_text("\n".join(objects) + "\n")
    executable = output / "run"
    suites = [
        "UsageMenuCardLayoutTests", "PolishedUsagePanelRenderTests", "MenuEnvironmentCompatibilityTests",
        "MenuCardStaleTintTests", "MenuCardHeightFingerprintTests",
    ]
    arguments = [
        str(swift.parent / "swiftc"), "-swift-version", "6", "-sdk", str(sdk),
        "-parse-as-library", "-module-name", "CodexBarCLTUITests",
        "-I", str(binaries / "Modules"), "-F", str(frameworks), "-F", str(binaries),
        "-framework", "Testing", "-framework", "Sparkle", "-framework", "JavaScriptCore",
        "-plugin-path", str(swift.parent.parent / "lib/swift/host/plugins/testing"),
        "-Xcc", "-fmodule-map-file=" + str(binaries / "CQuickJS.build/module.modulemap"),
        str(runner),
    ]
    arguments.extend(str(root / "Tests/CodexBarTests" / (suite + ".swift")) for suite in suites)
    arguments.extend([
        "-Xlinker", "-filelist", "-Xlinker", str(object_list),
        "-Xlinker", "-rpath", "-Xlinker", str(binaries),
        "-Xlinker", "-rpath", "-Xlinker", str(frameworks),
        "-Xlinker", "-rpath", "-Xlinker", str(frameworks.parent / "usr/lib"),
        "-o", str(executable),
    ])
    subprocess.run(arguments, cwd=root, check=True)
    environment = dict(os.environ)
    environment.pop("CODEXBAR_ALLOW_TEST_KEYCHAIN_ACCESS", None)
    environment.update(
        SWIFT_TESTING="1", CODEXBAR_SUPPRESS_TEST_KEYCHAIN_ACCESS="1",
        CODEXBAR_TEST_CODEX_FILE_ISOLATION="1", CODEXBAR_TEST_SESSION_FILE_ISOLATION="1",
    )
    return subprocess.run([str(executable), *sys.argv[4:]], cwd=root, env=environment).returncode


if __name__ == "__main__":
    sys.exit(main())
