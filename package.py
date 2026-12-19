"""Build the installable AstraPad ZIP and a reproducible source archive."""

import hashlib
import json
from pathlib import Path
import re
import struct
import tempfile
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

ROOT = Path(__file__).resolve().parent
ADDON = ROOT / "AstraPad"
MANIFEST = "artwork/manifest.json"
SOURCE_FILES = (
    ".gitignore", "LICENSE", "README.md", "CHANGELOG.md", "package.py",
    "tools/render.sh", "tools/test.py", "artwork/AstraPad.svg",
    "artwork/Canvas.swift", "artwork/Brand.swift", "artwork/Controls.swift",
    "artwork/Frames.swift", "artwork/Party.swift", "artwork/Compass.swift",
    "artwork/CompassDetails.swift", "artwork/CompassIcons.swift", "artwork/ClassGlyphs.swift",
)


def check(condition, message):
    if not condition:
        raise ValueError(message)


def read(path):
    current = ROOT
    for part in path.relative_to(ROOT).parts:
        current /= part
        check(not current.is_symlink(), f"Refusing symlink: {current}")
    check(path.is_file(), f"Missing file: {path}")
    data = path.read_bytes()
    check(data.strip(), f"Empty file: {path}")
    return data


def toc_entries(data):
    versions, scripts = [], []
    for line in data.decode("utf-8-sig").splitlines():
        line = line.strip()
        if line.startswith("##"):
            field, _, value = line[2:].partition(":")
            key = field.strip().lower()
            if key == "version":
                versions.append(value.strip())
            if key.partition("-")[0] in {"dependencies", "deps", "requireddeps", "requireddependencies"}:
                check(not value.strip(), f"Hard dependency: {line}")
        elif line and not line.startswith("#"):
            check(re.fullmatch(r"[A-Za-z0-9_]+\.lua", line), f"Invalid TOC entry: {line}")
            scripts.append(line)
    check(len(versions) == 1 and re.fullmatch(r"\d+\.\d+\.\d+", versions[0]), "Invalid TOC version")
    check(scripts and scripts[0] == "Core.lua", "The TOC must start with Core.lua")
    check(len(set(map(str.lower, scripts))) == len(scripts), "Duplicate TOC entry")
    return versions[0], scripts


def validate_texture(name, data, metadata):
    check(len(data) >= 18, f"Truncated TGA: {name}")
    width, height = struct.unpack_from("<HH", data, 12)
    # Canvas.swift emits bottom-up, uncompressed 32-bit BGRA with 8 alpha bits.
    check(data[:12] == b"\x00\x00\x02" + bytes(9) and data[16:18] == bytes([32, 8])
          and len(data) == 18 + width * height * 4
          and all(0 < n <= 2048 and n & (n - 1) == 0 for n in (width, height)),
          f"Invalid TGA header or dimensions: {name}")
    check(metadata == [width, height, hashlib.sha256(data).hexdigest()],
          f"Artwork differs from {MANIFEST}: {name}")


def runtime(manifest):
    files = {"AstraPad.toc": read(ADDON / "AstraPad.toc")}
    version, scripts = toc_entries(files["AstraPad.toc"])
    for name in scripts:
        files[name] = read(ADDON / name)
        lua = files[name].decode("utf-8-sig")
        # Only the four built-in WoW font paths may appear as literal files.
        other = re.sub(r'''["']Fonts\\\\(?:FRIZQT__|ARIALN|MORPHEUS|SKURRI)\.TTF["']''', "", lua)
        check(not re.search(r"\.(?:ttf|ttc|otf|woff2?)\b|XIVForever_Media", other, re.I),
              f"External font or media reference: {name}")
    core = files["Core.lua"].decode("utf-8-sig")
    versions = re.findall(r'(?m)^\w+\.VERSION\s*=\s*"([^"]+)"', core)
    check(versions == [version], "Core.lua version must match the TOC")
    for name in ("LICENSE", "NOTICE.md", "README.md"):
        files[name] = read(ADDON / name)
    check(isinstance(manifest, dict) and "Icon.tga" in manifest and len(manifest) > 1,
          f"Missing icon or textures in {MANIFEST}")
    for name, metadata in manifest.items():
        check(name == "Icon.tga" or re.fullmatch(r"Media/Textures/(?:\w+/)*\w+\.tga", name),
              f"Unexpected path in {MANIFEST}: {name}")
        files[name] = read(ADDON / name)
        validate_texture(name, files[name], metadata)
    for path in ADDON.rglob("*"):
        check(not path.is_symlink(), f"Unexpected symlink: {path}")
        if not path.is_dir() and path.name != ".DS_Store":
            check(path.relative_to(ADDON).as_posix() in files, f"Unexpected runtime file: {path}")
    return version, {"AstraPad/" + name: data for name, data in files.items()}


def archive(path, files, prefix=""):
    check(not path.parent.is_symlink() and not path.is_symlink(), f"Output symlink: {path}")
    path.parent.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(dir=path.parent) as temp:
        output = Path(temp) / path.name
        with ZipFile(output, "w") as bundle:
            for name, data in sorted(files.items()):
                # Fixed times, permissions and order across machines and checkouts.
                info = ZipInfo(prefix + name, (1980, 1, 1, 0, 0, 0))
                info.create_system = 3
                info.external_attr = (0o100755 if name == "tools/render.sh" else 0o100644) << 16
                bundle.writestr(info, data, compress_type=ZIP_DEFLATED, compresslevel=9)
        output.replace(path)
    print(f"{path.relative_to(ROOT)} ({len(files)} files)")


def build():
    source = {name: read(ROOT / name) for name in (*SOURCE_FILES, MANIFEST)}
    version, files = runtime(json.loads(source[MANIFEST]))
    check(source["LICENSE"] == files["AstraPad/LICENSE"], "License notices must match")
    suites = ROOT / "tests"
    check(not suites.is_symlink(), f"Refusing symlink: {suites}")
    tests = sorted(suites.glob("*.lua"))
    check(tests, "Missing tests/*.lua")
    for test in tests:
        check(re.fullmatch(r"\w+\.lua", test.name), f"Invalid test filename: {test}")
        source["tests/" + test.name] = read(test)
    source.update(files)
    stem = "AstraPad-" + version
    release = ROOT / "dist" / (stem + ".zip")
    checksum = release.with_suffix(".zip.sha256")
    check(not checksum.is_symlink(), f"Output symlink: {checksum}")
    archive(release, files)
    digest = hashlib.sha256(release.read_bytes()).hexdigest()
    checksum.write_bytes(f"{digest}  {release.name}\n".encode("ascii"))
    print(f"SHA256 {digest}")
    archive(ROOT / "build" / (stem + "-source.zip"), source, stem + "-source/")
    return release, tests


if __name__ == "__main__":
    try:
        build()
    except (OSError, ValueError) as error:
        raise SystemExit(f"Packaging failed: {error}")
