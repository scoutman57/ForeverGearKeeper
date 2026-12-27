"""Exercise the real Lua 5.1 parser, package validation and a mocked release CLI."""

import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT))
from scripts import package_release as package

LUAC = os.environ.get("FGK_LUAC51", "luac5.1")
VERSIONED = "ForeverGearKeeper-v0.3.1.zip"
LATEST = "ForeverGearKeeper.zip"
SUMS = "SHA256SUMS"
COMMIT = "a" * 40


def fixture_source(root):
    source = root / "source"
    (source / "Media").mkdir(parents=True)
    (source / package.TOC).write_text("## Version: 0.3.1\nData.lua\nCore.lua\n")
    (source / "Data.lua").write_text("return {1, 2, 3}\n")
    (source / "Core.lua").write_text("return true\n")
    (source / "Media/Lock.tga").write_bytes(b"synthetic texture bytes")
    return source


class PackagingTests(unittest.TestCase):
    def setUp(self):
        workspace = tempfile.TemporaryDirectory()
        self.addCleanup(workspace.cleanup)
        self.root = Path(workspace.name)
        self.source = fixture_source(self.root)
        self.output = self.root / "dist"
        self.toc = self.source / package.TOC

    def build(self, tag=None, luac=LUAC):
        return package.build_release(self.source, self.output, luac, tag)

    def replace_toc(self, text):
        self.toc.write_text(text, encoding="utf-8")

    def reject(self, message, **kwargs):
        with self.assertRaisesRegex(package.PackagingError, message):
            self.build(**kwargs)
        self.assertFalse(self.output.exists())

    def test_installed_tree_order_checksum_and_reproducibility(self):
        for filename in ("notes.md", "SavedVariables.lua", "unreferenced.lua", ".env"):
            (self.source / filename).write_text("excluded")
        versioned, latest, sums = self.build("v0.3.1")
        self.assertEqual([p.name for p in (versioned, latest, sums)], [VERSIONED, LATEST, SUMS])
        data = versioned.read_bytes()
        self.assertEqual(latest.read_bytes(), data)
        digest = hashlib.sha256(data).hexdigest()
        self.assertEqual(sums.read_text(), f"{digest}  {VERSIONED}\n{digest}  {LATEST}\n")
        paths = [package.TOC, "Data.lua", "Core.lua", "Media/Lock.tga"]
        with ZipFile(versioned) as archive:
            self.assertIsNone(archive.testzip())
            self.assertEqual(archive.namelist(), [f"ForeverGearKeeper/{p}" for p in paths])
            for path in paths:
                self.assertEqual(archive.read(f"ForeverGearKeeper/{path}"), (self.source / path).read_bytes())
        (self.source / "Core.lua").touch()
        self.assertEqual(self.build()[0].read_bytes(), data)

    def test_future_version_and_nested_toc_entries(self):
        (self.source / "Lib").mkdir()
        (self.source / "Lib/Helper.lua").write_text("return 1")
        self.replace_toc("## Version: 1.2.3\nLib\\Helper.lua\nData.lua\n")
        zip_path, _, _ = self.build("v1.2.3")
        self.assertEqual(zip_path.name, "ForeverGearKeeper-v1.2.3.zip")
        with ZipFile(zip_path) as archive:
            self.assertEqual(archive.namelist(), [
                "ForeverGearKeeper/ForeverGearKeeper.toc", "ForeverGearKeeper/Lib/Helper.lua",
                "ForeverGearKeeper/Data.lua", "ForeverGearKeeper/Media/Lock.tga",
            ])

    def test_version_missing_duplicate_and_malformed(self):
        for fields in ("", "## Version: 0.3.1\n## version: 0.3.1",
                       "## Version 0.3.1", "## Version: v0.3.1", "## Version: 0.03.1"):
            with self.subTest(fields=fields):
                self.replace_toc(f"{fields}\nData.lua\n")
                self.reject("[Vv]ersion")

    def test_tag_mismatch_and_malformed_tag(self):
        for tag in ("v0.3.2", "0.3.1", "v0.3.1-rc1", "V0.3.1"):
            with self.subTest(tag=tag):
                self.reject("does not match", tag=tag)

    def test_missing_toc_module_and_asset(self):
        for name in (package.TOC, "Data.lua", "Media/Lock.tga"):
            with self.subTest(name=name):
                path = self.source / name
                data = path.read_bytes()
                path.unlink()
                try:
                    self.reject("Missing runtime file")
                finally:
                    path.write_bytes(data)

    def test_path_traversal_absolute_drive_unc_and_exclusions(self):
        for name in ("../outside.lua", "/tmp/outside.lua", "C:\\outside.lua",
                     "\\\\server\\file.lua", "Lib/./File.lua", "Lib//File.lua",
                     "development/test.lua", ".git/hidden.lua", "WTF/Account.lua",
                     "ForeverGearKeeper.lua", "SavedVariables.lua", "dist/output.lua", "COM1.lua"):
            with self.subTest(name=name):
                self.replace_toc(f"## Version: 0.3.1\n{name}\n")
                self.reject("Unsafe or excluded runtime path")

    def test_non_lua_or_duplicate_toc_paths(self):
        for entry, error in (("coverage.txt", "Lua source"), ("Data.lua\ndata.lua", "Duplicate")):
            self.replace_toc(f"## Version: 0.3.1\n{entry}\n")
            self.reject(error)

    def test_symlink_in_runtime_path(self):
        for name in ("Core.lua", "Media"):
            with self.subTest(name=name):
                path = self.source / name
                target = self.root / name
                path.rename(target)
                path.symlink_to(target)
                try:
                    self.reject("Symlink in runtime path")
                finally:
                    path.unlink()
                    target.rename(path)

    def test_output_symlink_is_rejected(self):
        target = self.root / "other-output"
        target.mkdir()
        self.output.symlink_to(target)
        with self.assertRaisesRegex(package.PackagingError, "output directory"):
            self.build()
        self.assertFalse(list(target.iterdir()))

    def test_missing_or_incompatible_compiler(self):
        self.reject("compiler unavailable", luac=str(self.root / "missing-luac"))
        wrong = self.root / "wrong-luac"
        wrong.write_text("#!/bin/sh\nprintf 'Lua 5.4.8\\n'\n")
        wrong.chmod(0o755)
        self.reject("Expected PUC-Rio luac 5.1", luac=str(wrong))

    def test_invalid_or_newer_lua_keeps_existing_release_files(self):
        artifacts = self.build()
        originals = [file.read_bytes() for file in artifacts]
        for text in ("local =", "goto done\n::done::"):
            with self.subTest(lua=text):
                (self.source / "Core.lua").write_text(text)
                with self.assertRaisesRegex(package.PackagingError, "Invalid Lua in Core.lua"):
                    self.build()
                self.assertEqual([file.read_bytes() for file in artifacts], originals)

    def test_zip_validation_rejects_corruption_unexpected_members_and_changed_bytes(self):
        archive, _, _ = self.build()
        _, contents = package.read_runtime(self.source)
        original = archive.read_bytes()
        archive.write_bytes(original[:20])
        with self.assertRaisesRegex(package.PackagingError, "Invalid ZIP"):
            package.validate_zip(archive, contents)

        archive.write_bytes(original)
        with ZipFile(archive, "a") as zip_file:
            zip_file.writestr("other/runtime.lua", "return 2")
        with self.assertRaisesRegex(package.PackagingError, "manifest"):
            package.validate_zip(archive, contents)

        archive.write_bytes(original)
        changed = self.output / "changed.zip"
        with ZipFile(archive) as old, ZipFile(changed, "w") as new:
            for member in old.infolist():
                data = old.read(member)
                new.writestr(member, data + b"\n" if member.filename.endswith("/Core.lua") else data)
        with self.assertRaisesRegex(package.PackagingError, "differs from runtime"):
            package.validate_zip(changed, contents)


class PublishTests(unittest.TestCase):
    def setUp(self):
        workspace = tempfile.TemporaryDirectory()
        self.addCleanup(workspace.cleanup)
        self.root = Path(workspace.name)
        self.calls = self.root / "gh-calls.jsonl"
        fake_gh = self.root / "gh"
        fake_gh.write_text(f"#!{sys.executable}\n" + '''
import json
import os
from pathlib import Path
import sys

args = sys.argv[1:]
with open(os.environ["FGK_TEST_CALLS"], "a") as log:
    log.write(json.dumps(args) + "\\n")
mode = os.environ.get("FGK_TEST_MODE", "")
if args[:2] == ["release", "create"]:
    notes = Path(args[args.index("--notes-file") + 1]).read_text()
    print(notes)
elif "releases?per_page=100" in " ".join(args):
    if mode == "existing":
        print("v0.3.1")
    elif mode == "list-error":
        sys.exit(1)
elif "/git/ref/tags/" in " ".join(args):
    if mode == "missing-tag":
        sys.exit(1)
    print("tag\\t" + "b" * 40)
elif "/git/tags/" in " ".join(args):
    print("commit\\t" + ("c" if mode == "moved-tag" else "a") * 40)
else:
    sys.exit(2)
''', encoding="utf-8")
        fake_gh.chmod(0o755)
        self.env = {
            **os.environ, "PATH": os.pathsep.join((str(self.root), os.environ["PATH"])),
            "GH_REPO": "example/ForeverGearKeeper", "GH_TOKEN": "mock-token",
            "RELEASE_TAG": "v0.3.1", "AUTHORIZED_RELEASE_TAG": "v0.3.1",
            "VALIDATED_COMMIT": COMMIT, "FGK_TEST_CALLS": str(self.calls),
        }
        (self.root / "CHANGELOG.md").write_text("# Changelog\n\n## 0.3.1\n\n- Fixture notes.\n\n## 0.2.0\n\nOld.\n")
        self.output = self.root / "dist"
        package.build_release(fixture_source(self.root), self.output, LUAC)

    def invoke(self, **settings):
        return subprocess.run(
            ["bash", str(ROOT / "scripts/publish_release.sh")],
            cwd=self.root, env={**self.env, **settings}, capture_output=True, text=True, check=False,
        )

    def assert_no_publish(self, result, error=None):
        self.assertNotEqual(result.returncode, 0)
        if error:
            self.assertIn(error, result.stderr)
        calls = self.calls.read_text() if self.calls.exists() else ""
        self.assertNotIn('"release", "create"', calls)

    def test_unauthorized_tag_never_calls_github(self):
        self.assert_no_publish(self.invoke(AUTHORIZED_RELEASE_TAG=""), "has not authorized")
        self.assertFalse(self.calls.exists())

    def test_mismatched_archives_or_checksum_never_call_github(self):
        versioned = self.output / VERSIONED
        latest = self.output / LATEST
        latest.write_bytes(b"bad")
        self.assert_no_publish(self.invoke(), "missing or differ")
        latest.write_bytes(versioned.read_bytes())
        (self.output / SUMS).write_text("missing one or both hashes")
        self.assert_no_publish(self.invoke(), "SHA256SUMS must match")
        self.assertFalse(self.calls.exists())

    def test_existing_release_or_draft_and_api_error_block_publication(self):
        self.assert_no_publish(self.invoke(FGK_TEST_MODE="existing"), "already exists")
        self.assert_no_publish(self.invoke(FGK_TEST_MODE="list-error"))
        self.assertNotIn("/git/ref/tags/", self.calls.read_text())

    def test_missing_or_moved_tag_blocks_publication(self):
        self.assert_no_publish(self.invoke(FGK_TEST_MODE="missing-tag"))
        self.assert_no_publish(self.invoke(FGK_TEST_MODE="moved-tag"), "does not identify")

    def test_authorized_annotated_tag_passes_exact_assets_and_notes(self):
        result = self.invoke()
        self.assertEqual(result.returncode, 0, result.stderr)
        calls = [json.loads(line) for line in self.calls.read_text().splitlines()]
        self.assertEqual(len(calls), 4)
        self.assertEqual(calls[-1][:3], ["release", "create", "v0.3.1"])
        self.assertIn("--verify-tag", calls[-1])
        self.assertIn("--latest", calls[-1])
        self.assertEqual(calls[-1][-3:], [f"dist/{VERSIONED}", f"dist/{LATEST}", f"dist/{SUMS}"])
        self.assertIn("Fixture notes.", result.stdout)
        self.assertIn("Interface/AddOns", result.stdout)
        self.assertIn("/releases/latest/download/ForeverGearKeeper.zip", result.stdout)
        self.assertNotIn("Old.", result.stdout)
