# P0-4 — Release packaging and automation completion report

- Date: 2026-12-26
- Target version: 0.3.1
- Branch / starting HEAD: `main` / `4020b7c6090a137f5ca41f8a42ea727111530bcb`
- Prerequisites reviewed: AGENTS.md, PROJECT_PLAN.md, AGENT_PROMPTS.md, ROADMAP.md, CHANGELOG.md, the P0-4 prompt, the P0-0 and P0-3 reports, and the runtime TOC, Lua and asset references.
- Status: implementation, local packaging and GitHub branch validation complete. Owner live acceptance and publication remain pending.

## Scope and decisions

FGK-049 adds the local package builder and a guarded GitHub Actions release path. The builder derives the version and Lua load order from `source/ForeverGearKeeper.toc` and includes `source/Media/Lock.tga` as an explicitly declared runtime asset. The builder compiles the exact archived Lua bytes in parse-only mode with PUC-Rio Lua 5.1 and preserves the TOC and other runtime files byte for byte. WoW uses Lua 5.1 syntax. WoW Forever API behavior remains a live check. [WoW Lua language reference](https://warcraft.wiki.gg/wiki/Lua), [Lua source archives and digests](https://www.lua.org/ftp/).

The publish job requires successful validation, a newly created matching tag pushed by the repository owner, and the owner's exact `AUTHORIZED_RELEASE_TAG` variable. It verifies the remote tag's commit and checks for existing releases or drafts before invoking the verified-tag release command. The two ZIPs and checksum go on the release with the matching changelog and installation instructions. The GitHub CLI stages asset uploads in a draft before publication. [GitHub CLI release creation](https://cli.github.com/manual/gh_release_create).

## Files changed

- `scripts/package_release.py` validates the runtime manifest, parses Lua, builds and verifies the ZIP and writes both names and checksums.
- `scripts/publish_release.sh` verifies downloaded artifacts, authorization, tag target and release state before invoking GitHub CLI.
- `.github/workflows/release.yml` runs read-only CI and gates publishing in a separate job with `contents: write`.
- `development/tests/test_release_packaging.py` covers the real compiler and archive builder plus mocked release operations.
- `development/README.md`, `README.txt` and `CHANGELOG.md` document the build, install and publication paths.
- `.gitignore` also excludes generated Python bytecode caches. The existing `dist/` rule excludes the two ZIPs and the checksum file.
- `PROJECT_PLAN.md` and this report record the verified acceptance criteria.

## Acceptance criteria

| FGK-049 criterion | Result | Evidence |
|---|---|---|
| Produce both install-ready ZIPs and SHA-256 entries | Pass | Each ZIP is 45,518 bytes. `cmp`, `shasum` and `unzip -tq` passed. |
| Package only runtime files under one addon root | Pass | Nine entries match the TOC, the seven Lua files in TOC order, and `Media/Lock.tga`. All are directly under the `ForeverGearKeeper/` root or its `Media/` subdirectory. |
| Validate version, Lua, archive integrity and failure paths | Pass | Lua 5.1.5 parses every runtime Lua file. Negative tests cover a newer Lua construct, missing or incompatible compiler, missing files, bad or ambiguous TOC version, tag mismatch, unsafe paths and symlinks, altered or corrupt ZIPs, and incorrect checksums. |
| Implement and validate gated GitHub Actions | Pass | `actionlint` and the publishing shell syntax check passed. Mocked publishing tests exercised authorization, existing release, failed lookup, changed tag and the exact release arguments. GitHub branch CI passed and skipped artifact transfer and publishing. |
| Document build, installation and permanent download URL | Pass | See the development guide and installation README. |
| Owner live acceptance and real tag-triggered publication | Pending | No tag or release was created. The already existing `v0.3.1` tag blocks automatic publication from this revision. |

## Verification

Tools: Python 3.11.8, PUC-Rio luac 5.1.5 and Lua/luac 5.4.8, Git 2.98.0, GitHub CLI 2.108.0, actionlint 1.7.9, Bash 3.2.57, shasum 6.02, and UnZip 6.00. Lua sources were downloaded from lua.org and checked against the pinned digests in the workflow before compiling with `make -s -C <source>/src generic`.

Run from the repository root, with `tools` set to the temporary build tools directory containing both Lua source builds and `bin/actionlint`:

```sh
for file in source/*.lua; do "$tools/lua-5.1.5/src/luac" -p "$file" || exit; done
for file in development/tests/*.lua; do "$tools/lua-5.4.8/src/luac" -p "$file" || exit; done
for test in development/tests/p0-*.lua; do "$tools/lua-5.4.8/src/lua" "$test" || exit; done
baseline=$(mktemp /tmp/fgk-p0-4-tooltip.XXXXXX)
git show 7f2baea:Protection.lua > "$baseline"
"$tools/lua-5.4.8/src/lua" development/tests/p0-1.lua "$baseline"
FGK_LUAC51="$tools/lua-5.1.5/src/luac" python3 -m unittest discover -s development/tests -p 'test_*.py' -v
python3 scripts/package_release.py --luac "$tools/lua-5.1.5/src/luac" --tag v0.3.1
(cd dist && cmp ForeverGearKeeper-v0.3.1.zip ForeverGearKeeper.zip && shasum -a 256 -c SHA256SUMS)
(cd dist && unzip -tq ForeverGearKeeper-v0.3.1.zip && unzip -tq ForeverGearKeeper.zip && unzip -l ForeverGearKeeper-v0.3.1.zip)
"$tools/bin/actionlint" -color .github/workflows/release.yml
bash -n scripts/publish_release.sh
git check-ignore -v dist/ForeverGearKeeper-v0.3.1.zip dist/ForeverGearKeeper.zip dist/SHA256SUMS
git diff --check
git diff --cached --check
git diff --exit-code 4020b7c HEAD -- source/
```

Results: 10 syntax checks passed, 0 failed. P0-1, P0-2 and P0-3 passed 20, 17 and 16 cases respectively. The P0-1 historical comparator passed all 20 cases again. Packaging and mocked publishing passed 17 tests with zero failures. Both ZIPs have SHA-256 digest `d099e67a5f6b4a5388dffde03e14b11b83882e80ad5f8a31b9d17ee71590ba6b`.

GitHub branch CI completed successfully. The validation job built both pinned Lua versions, ran the regression and packaging suites, built both archives and checked their checksums. It skipped artifact transfer and the entire publish job. Verified with `gh run view 52051765948 --repo scoutman57/ForeverGearKeeper --json status,conclusion,url,jobs`. Publishing tests used a fake `gh` binary and made no release API calls. No live-client install or tag-triggered publishing path was run. [GitHub Actions run](https://github.com/scoutman57/ForeverGearKeeper/actions/runs/52051765948).

## Compatibility and safety

`source/` is unchanged from the starting commit, including Interface 16001, version 0.3.1, the TOC load order and per-character SavedVariables. Each ZIP installs as `Interface/AddOns/ForeverGearKeeper/`. Existing settings remain in `WTF/`; rollback restores the previous addon folder. Actions are pinned to reviewed commit IDs. The runtime and artifact checks run before a write-capable publish job can start.

## Remaining work / blockers

A read-only `git ls-remote origin 'refs/tags/v0.3.1*'` confirmed the existing annotated tag points to `b102528d229fb9f65f51e469a1caf3104c89ce89`, the initial addon commit. `gh release view v0.3.1 --repo scoutman57/ForeverGearKeeper` found no release, and the paginated release listing returned no entries. The owner must resolve the tag collision before an authorized publication. The existing tag was preserved. The local ZIPs are ready for P0-5 verification.

## Git and handoff

Implementation commit: `02bb93a67c3e0138377f86dd72beb089d3f6b21e`. This report and the plan status are committed separately. Next milestone: P0-5 (FGK-009), pending owner direction.
