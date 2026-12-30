#!/usr/bin/env python3
"""Idempotent fork patcher for PureIDE private TestFlight builds of PallavAg/mobile-dive."""
from __future__ import annotations

import argparse
import pathlib
import re
import sys

UPSTREAM_BUNDLE = "io.github.pallavag.skydive.live"
FORK_BUNDLE = "com.pureide.mobiledive"


def patch_file(path: pathlib.Path, fn) -> bool:
    orig = path.read_text(encoding="utf-8")
    updated = fn(orig)
    if updated != orig:
        path.write_text(updated, encoding="utf-8")
        return True
    return False


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--team-id", default="", help="Apple Developer Team ID")
    ap.add_argument("--build-number", default="", help="Override CURRENT_PROJECT_VERSION")
    ap.add_argument("--bundle-id", default=FORK_BUNDLE, help="Base iOS bundle identifier")
    args = ap.parse_args()

    root = pathlib.Path(__file__).resolve().parents[1]
    bundle = args.bundle_id.strip()

    project_yml = root / "iOS/project.yml"
    recovery_swift = root / "iOS/App/RecoveryTunnel.swift"
    archive_py = root / "Tests/Flight/archive.py"

    def patch_project(text: str) -> str:
        text = text.replace(UPSTREAM_BUNDLE, bundle)
        if "ITSAppUsesNonExemptEncryption:" not in text:
            text = text.replace("        NSSupportsLiveActivities: true\n", "        NSSupportsLiveActivities: true\n        ITSAppUsesNonExemptEncryption: false\n", 1)
        if args.team_id:
            if re.search(r"^    DEVELOPMENT_TEAM:", text, flags=re.M):
                text = re.sub(
                    r"^    DEVELOPMENT_TEAM:.*$",
                    f'    DEVELOPMENT_TEAM: "{args.team_id}"',
                    text,
                    flags=re.M,
                )
            else:
                text = text.replace(
                    "    CODE_SIGN_STYLE: Automatic\n",
                    f'    CODE_SIGN_STYLE: Automatic\n    DEVELOPMENT_TEAM: "{args.team_id}"\n',
                    1,
                )
        if args.build_number:
            text = re.sub(
                r"^    CURRENT_PROJECT_VERSION:.*$",
                f'    CURRENT_PROJECT_VERSION: "{args.build_number}"',
                text,
                flags=re.M,
            )
        return text

    patch_file(project_yml, patch_project)
    patch_file(recovery_swift, lambda s: s.replace(UPSTREAM_BUNDLE, bundle))
    patch_file(archive_py, lambda s: s.replace(UPSTREAM_BUNDLE, bundle))

    pyml = project_yml.read_text(encoding="utf-8")
    assert UPSTREAM_BUNDLE not in pyml, "Upstream bundle ID still present in iOS/project.yml"
    for suffix in ("", ".route", ".Controls"):
        expected = f"PRODUCT_BUNDLE_IDENTIFIER: {bundle}{suffix}"
        assert expected in pyml, f"Missing expected bundle ID line: {expected}"

    rswift = recovery_swift.read_text(encoding="utf-8")
    assert UPSTREAM_BUNDLE not in rswift, "Upstream bundle ID still present in RecoveryTunnel.swift"
    assert bundle in rswift

    apy = archive_py.read_text(encoding="utf-8")
    assert UPSTREAM_BUNDLE not in apy, "Upstream bundle ID still present in Tests/Flight/archive.py"
    assert bundle in apy

    m = re.search(r'CURRENT_PROJECT_VERSION:\s*["\']?(\d+)["\']?', pyml)
    ver = m.group(1) if m else "unknown"
    print(f"[patch-fork] OK: base={bundle}, route={bundle}.route, controls={bundle}.Controls, build={ver}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
