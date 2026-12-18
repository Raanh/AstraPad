"""Prepare the tested AstraPad ZIP for the CurseForge Upload API."""

import hashlib
import json
from pathlib import Path
import re
import sys
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
from package import check, toc_entries


def metadata(version, tag, changelog):
    check(tag in (f"v{version}", f"v{version}-beta"),
          f"Expected v{version}-beta or v{version} for this addon version")
    sections = re.split(r"(?m)^#{1,2} AstraPad (\d+\.\d+\.\d+)[ \t]*$", changelog)
    check(len(sections) >= 3 and sections[1] == version and sections[2].strip(),
          f"Start CHANGELOG.md with notes for AstraPad {version}")
    return {
        "displayName": f"AstraPad {version}",
        "releaseType": "beta" if tag.endswith("-beta") else "release",
        "gameVersionNames": ["1.60.1"],
        "changelogType": "markdown",
        "changelog": sections[2].strip(),
        "relations": {"projects": [
            {"slug": "ellesmereui", "type": "optionalDependency"},
            {"slug": "xiv-forever", "type": "incompatible"},
        ]},
    }


def prepare(tag):
    version, _ = toc_entries((ROOT / "AstraPad/AstraPad.toc").read_bytes())
    payload = metadata(version, tag or f"v{version}-beta",
                       (ROOT / "CHANGELOG.md").read_text(encoding="utf-8"))
    archive = ROOT / "dist" / f"AstraPad-{version}.zip"
    digest = hashlib.sha256(archive.read_bytes()).hexdigest()
    check(archive.with_suffix(".zip.sha256").read_text().strip() == f"{digest}  {archive.name}",
          "Checksum mismatch. Rebuild with python3 tools/test.py")
    with ZipFile(archive) as addon:
        check(toc_entries(addon.read("AstraPad/AstraPad.toc"))[0] == version,
              "Archive version mismatch")
    archive.with_name("curseforge.json").write_text(json.dumps(payload, indent=2), encoding="utf-8")
    print(f"{archive.name} | {payload['releaseType']} | WoW Forever 1.60.1 | {digest}")


if __name__ == "__main__":
    if len(sys.argv) > 2:
        raise SystemExit("Usage: python3 tools/curseforge.py [vX.Y.Z[-beta]]")
    try:
        prepare(sys.argv[1] if len(sys.argv) == 2 else None)
    except (OSError, ValueError) as error:
        raise SystemExit(str(error))
