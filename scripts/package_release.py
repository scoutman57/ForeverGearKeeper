#!/usr/bin/env python3
"""Build install-ready Forever Gear Keeper archives from the runtime tree."""

import argparse
import hashlib
from pathlib import Path, PurePosixPath
import re
import shutil
import stat
import subprocess
import sys
import tempfile
from zipfile import BadZipFile, ZIP_DEFLATED, ZipFile, ZipInfo

ADDON = "ForeverGearKeeper"
TOC = f"{ADDON}.toc"
ASSETS = ("Media/Lock.tga",)
ROOT = Path(__file__).resolve().parents[1]
VERSION_NUMBER = r"(?:0|[1-9][0-9]*)"
VERSION = re.compile(rf"{VERSION_NUMBER}\.{VERSION_NUMBER}\.{VERSION_NUMBER}")
PATH_PART = re.compile(r"[A-Za-z0-9_-][A-Za-z0-9_. -]*")
EXCLUDED = {
    "development", "dist", "scripts", "test", "tests", "wtf",
    "savedvariables", "savedvariables.lua", "forevergearkeeper.lua",
}
WINDOWS_DEVICES = {"con", "prn", "aux", "nul"} | {f"{kind}{number}" for kind in ("com", "lpt") for number in range(1, 10)}


class PackagingError(ValueError):
    pass


def runtime_file(root: Path, reference: str) -> bytes:
    parts = reference.split("/")
    if any(not PATH_PART.fullmatch(part) or part.endswith((".", " "))
           or part.casefold() in EXCLUDED or part.partition(".")[0].rstrip().casefold() in WINDOWS_DEVICES
           for part in parts):
        raise PackagingError(f"Unsafe or excluded runtime path: {reference!r}")
    path = root
    for part in parts:
        path /= part
        if path.is_symlink():
            raise PackagingError(f"Symlink in runtime path: {reference}")
    if not path.is_file():
        raise PackagingError(f"Missing runtime file: {reference}")
    return path.read_bytes()


def read_runtime(source: Path) -> tuple[str, dict[str, bytes]]:
    if source.is_symlink() or not source.is_dir():
        raise PackagingError("The runtime source must be a real directory")
    toc = runtime_file(source, TOC)
    lines = [line.strip() for line in toc.decode("utf-8-sig").splitlines()]
    version_lines = [line for line in lines if re.match(r"##\s*Version\b", line, re.I)]
    if len(version_lines) != 1:
        raise PackagingError("The TOC must contain exactly one Version field")
    field = re.fullmatch(r"##\s*Version\s*:\s*(\S+)", version_lines[0], re.I)
    if not field or not VERSION.fullmatch(field[1]):
        raise PackagingError("The TOC Version must be a canonical MAJOR.MINOR.PATCH")

    lua_files = [line.replace("\\", "/") for line in lines if line and not line.startswith("#")]
    if not lua_files or any(PurePosixPath(name).suffix != ".lua" for name in lua_files):
        raise PackagingError("TOC runtime entries must list Lua source files")
    names = [TOC, *lua_files, *ASSETS]
    if len({name.casefold() for name in names}) != len(names):
        raise PackagingError("Duplicate runtime path in the release manifest")

    contents = {TOC: toc}
    for name in (*lua_files, *ASSETS):
        contents[name] = runtime_file(source, name)
    return field[1], contents


def check_lua(contents: dict[str, bytes], luac: str) -> None:
    executable = shutil.which(luac)
    if not executable:
        raise PackagingError(f"Lua 5.1 compiler unavailable: {luac}. Use --luac to specify it.")
    executable = str(Path(executable).absolute())
    version = subprocess.run(
        [executable, "-v"], capture_output=True, text=True, timeout=30, check=False,
    )
    if version.returncode or not re.search(r"\bLua 5\.1(?:\.\d+)?(?=\s|$)", version.stdout + version.stderr):
        raise PackagingError(f"Expected PUC-Rio luac 5.1, got: {(version.stdout + version.stderr).strip()}")

    # Compile the exact bytes that will be archived. Parse only and never execute addon code.
    with tempfile.TemporaryDirectory(prefix="fgk-lua-") as folder:
        for name, data in contents.items():
            if not name.endswith(".lua"):
                continue
            if data.startswith(b"\x1bLua"):
                raise PackagingError(f"Expected Lua source rather than bytecode: {name}")
            path = Path(folder, name)
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(data)
            checked = subprocess.run(
                [executable, "-p", "--", name], cwd=folder, capture_output=True,
                text=True, timeout=30, check=False,
            )
            if checked.returncode:
                raise PackagingError(f"Invalid Lua in {name}: {checked.stderr.strip() or checked.stdout.strip()}")


def validate_zip(path: Path, contents: dict[str, bytes]) -> None:
    expected = {f"{ADDON}/{name}": data for name, data in contents.items()}
    try:
        with ZipFile(path) as archive:
            if archive.namelist() != list(expected):
                raise PackagingError(f"Unexpected archive manifest or entry order: {path.name}")
            bad = archive.testzip()
            if bad:
                raise PackagingError(f"ZIP integrity check failed: {bad}")
            for info in archive.infolist():
                if not stat.S_ISREG(info.external_attr >> 16) or archive.read(info) != expected[info.filename]:
                    raise PackagingError(f"Archive entry differs from runtime source: {info.filename}")
    except BadZipFile as error:
        raise PackagingError(f"Invalid ZIP: {path.name}: {error}") from error


def build_release(source: Path, output: Path, luac: str, tag: str | None = None) -> tuple[Path, Path, Path]:
    version, contents = read_runtime(source)
    if tag is not None and tag != f"v{version}":
        raise PackagingError(f"Tag {tag!r} does not match TOC version v{version}")
    check_lua(contents, luac)

    if output.is_symlink():
        raise PackagingError("The release output directory must not be a symlink")
    output.mkdir(parents=True, exist_ok=True)
    versioned = f"{ADDON}-v{version}.zip"
    latest = f"{ADDON}.zip"
    manifest = "SHA256SUMS"
    with tempfile.TemporaryDirectory(prefix=".fgk-release-", dir=output) as folder:
        staging = Path(folder)
        with ZipFile(staging / versioned, "w") as archive:
            for name, data in contents.items():
                entry = ZipInfo(f"{ADDON}/{name}")
                entry.create_system = 3
                entry.external_attr = (stat.S_IFREG | 0o644) << 16
                archive.writestr(entry, data, compress_type=ZIP_DEFLATED, compresslevel=9)
        validate_zip(staging / versioned, contents)
        shutil.copyfile(staging / versioned, staging / latest)
        data = (staging / versioned).read_bytes()
        if (staging / latest).read_bytes() != data:
            raise PackagingError("The two release ZIPs differ")
        digest = hashlib.sha256(data).hexdigest()
        (staging / manifest).write_bytes(f"{digest}  {versioned}\n{digest}  {latest}\n".encode("ascii"))
        for name in (versioned, latest, manifest):
            (staging / name).replace(output / name)
    return output / versioned, output / latest, output / manifest


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--luac", default="luac5.1", help="path or name of the Lua 5.1 compiler")
    parser.add_argument("--tag", help="require an exact vMAJOR.MINOR.PATCH match to the TOC")
    args = parser.parse_args()
    try:
        paths = build_release(ROOT / "source", ROOT / "dist", args.luac, args.tag)
    except (OSError, ValueError, subprocess.TimeoutExpired) as error:
        print(f"Packaging failed: {error}", file=sys.stderr)
        return 1
    for path in paths:
        print(path.relative_to(ROOT))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
