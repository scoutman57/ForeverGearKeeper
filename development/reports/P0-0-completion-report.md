# P0-0 — Project Organization completion report

- Date: 2026-12-26
- Target version: 0.3.1
- Branch / starting HEAD: `main` / `5a9299c587774702b469bcecf17676147ce48e95`
- Prerequisites reviewed: Project instructions, plan, milestone index, roadmap, changelog, P0-0 prompt, runtime files and the earlier P0-1 completion report.
- Status: complete for repository organization. Owner live verification remains pending.

## Scope and decisions

Moved the nine runtime files with `git mv`. `source/` is the repository location. The installed addon still uses `Interface/AddOns/ForeverGearKeeper/` with the TOC directly inside it. All runtime files kept their exact contents and relative paths. The existing P0-1 regression remains under `development/tests/` and now reads the TOC from `source/`.

P0-4 now requires both `ForeverGearKeeper-v0.3.1.zip` and `ForeverGearKeeper.zip` to be built from `source/` into `dist/`. Each archive must put the validated runtime directly under one `ForeverGearKeeper/` root. The packaging tool, workflow, archives and publication remain later milestones.

## Files changed

- `source/` contains the TOC, seven Lua files and `Media/Lock.tga`.
- `AGENTS.md`, `AGENT_PROMPTS.md`, `PROJECT_PLAN.md`, `ROADMAP.md`, `CHANGELOG.md`, `README.txt`, `TESTING.txt` and `development/README.md` document the layout, checks and installation path.
- Milestone prompts under `development/prompts/` add P0-0 and update runtime, testing and packaging references.
- `development/tests/p0-1.lua` resolves the TOC and Lua paths against `source/`.
- `scripts/.gitkeep` and `.github/workflows/.gitkeep` reserve those directories. `.gitignore` excludes root-level `dist/`.
- The P0-1 report links to the current checks while retaining the historical commands used at its recorded revision.

## Acceptance criteria

| Criterion | Result | Evidence |
|---|---|---|
| Move the entire runtime using Git | Pass | Git records nine 100% renames from the starting tree. Each moved file matched the original byte for byte. |
| Preserve TOC load order, metadata and SavedVariables | Pass offline | Seven TOC entries resolve in their original order. Interface 16001, version 0.3.1 and the per-character `ForeverGearKeeperDB` entry match the starting TOC. |
| Preserve runtime behavior and assets | Pass offline | All three references to the lock texture resolve in the installed layout. Both runs of the existing mock suite passed 20 cases each. |
| Keep documentation separate and reserve tooling and output paths | Pass | Documentation is at the root or under `development/`. Git tracks the two directory placeholders and ignores both planned ZIP paths. |
| Update P0-4 archive requirements | Pass documentation review | The prompt specifies both ZIPs and checksum entries, with input from `source/` and a single `ForeverGearKeeper/` root in each archive. FGK-049 remains open. |
| Live WoW Forever smoke test | Pending | No in-game test was performed and no owner results are available. |

## Verification

Tools used were Git 2.98.0, Python 3.11.8, and Lua and luac 5.5.1. Commands ran from the repository root.

```sh
git mv -- Baganator.lua Core.lua Data.lua ForeverGearKeeper.toc GearSets.lua Locks.lua Media Minimap.lua Protection.lua source/
git diff --cached --summary
luac -v && lua -v && git --version && python3 --version
for file in source/*.lua development/tests/*.lua; do luac -p "$file" || exit; done
lua development/tests/p0-1.lua
baseline=$(mktemp /tmp/fgk-p0-0-baseline.XXXXXX)
git show 7f2baea:Protection.lua > "$baseline"
lua development/tests/p0-1.lua "$baseline"
git check-ignore -v dist/ForeverGearKeeper-v0.3.1.zip dist/ForeverGearKeeper.zip
git diff --check
git diff --cached --check
git diff 5a9299c HEAD --check
```

The two mocked runs each passed 20 cases with zero failures. All eight Lua files passed syntax validation. Both archive paths matched `/dist/` in `.gitignore`. Whitespace checks passed and the diff showed runtime moves, test path changes and repository documentation.

The following integrity check verified nine files, seven ordered TOC entries and three asset references, all with zero failures:

```sh
python3 - <<'PY'
from pathlib import Path
import re
import subprocess

root = Path("source")
files = sorted(p.relative_to(root).as_posix() for p in root.rglob("*") if p.is_file())
assert len(files) == 9
for name in files:
    assert not Path(name).exists(), name
    before = subprocess.check_output(["git", "show", f"5a9299c:{name}"])
    assert (root / name).read_bytes() == before, name

toc = (root / "ForeverGearKeeper.toc").read_text().splitlines()
assert "## Interface: 16001" in toc
assert "## Version: 0.3.1" in toc
assert "## SavedVariablesPerCharacter: ForeverGearKeeperDB" in toc
modules = [line for line in toc if line and not line.startswith("#")]
assert modules == [f"{name}.lua" for name in
                   "Data GearSets Core Locks Protection Baganator Minimap".split()]
assert all((root / name).is_file() for name in modules)
references = []
for name in modules:
    references += re.findall(r"Interface\\\\AddOns\\\\ForeverGearKeeper\\\\([^'\"]+)",
                             (root / name).read_text())
assert references == [r"Media\\Lock.tga"] * 3
assert all((root / path.replace(chr(92) * 2, "/")).is_file() for path in references)
print("9 identical runtime files, 7 ordered TOC entries, 3 resolved asset references")
PY
```

### Owner live check pending

1. Exit WoW Forever and back up the existing addon folder and character SavedVariables. Copy the contents of `source/` into a fresh `Interface/AddOns/ForeverGearKeeper/` folder, then verify the TOC is directly inside that folder.
2. Log in on a character with existing FGK settings. Expect Forever Gear Keeper v0.3.1 to load. Open `/fgk` and check that saved settings and gear assignments are still present. Inspect a bag item that already displays an FGK lock marker and confirm the texture loads.
3. To roll back, exit the client and restore the backed-up addon folder. The source relocation itself requires no SavedVariables migration.

## Compatibility and safety

The installed addon name, TOC metadata, optional dependencies, GUID handling and runtime asset paths are identical to the starting revision. The offline checks used synthetic fixtures and Lua 5.5.1. No live-client or packaging checks ran.

## Remaining work / blockers

No blockers for P0-0. Owner live verification is pending. P0-4 is still responsible for implementing release packaging.

## Git and handoff

Restructuring commit: `16a7f91845494b841f5581b661b5e0b64e947b9b`. The separate report commit records P0-0 as verified and links the historical P0-1 report to the new layout. P0-2 awaits owner direction.
