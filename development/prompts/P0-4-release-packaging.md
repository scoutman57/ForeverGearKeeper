# P0-4 — Release packaging and automation

Target: v0.3.1. Prerequisite: P0-3; review dependency reports. Assigned item: FGK-049 (moved forward from P7-2).

## Scope and acceptance criteria
- Create a reusable local packaging script (prefer Python standard library) and automated tests. Derive the version from ForeverGearKeeper.toc; validate every runtime file referenced by the TOC, including paths and required runtime assets. Reject missing files, unsafe paths, ambiguous versions and invalid Lua syntax using a verified client-compatible Lua parser/compiler. Fail closed if validation tools are unavailable.
- Produce `ForeverGearKeeper-v<version>.zip` with exactly one top-level `ForeverGearKeeper/` directory, correct TOC and runtime contents; exclude development files, tests, Git metadata, build outputs, secrets and SavedVariables. Produce SHA-256 checksum. Verify archive manifest and TOC load order; test invalid inputs and tag/version mismatch.
- Create `.github/workflows/release.yml`: validate and build on appropriate CI events; publish only for explicitly owner-authorized `v*` version tags matching the TOC exactly. Use minimal permissions (contents: write only for publishing), pinned/reviewed dependencies, and prevent publishing on failed validation. Attach the ZIP and checksum to the matching GitHub Release with release notes and installation instructions. Do not overwrite existing release assets or move tags automatically. Test non-publishing workflow paths; distinguish mocked checks from actual GitHub execution.
- Document local build commands, output paths, release procedure and installation into Interface/AddOns/. Do not tag, publish, upload or install on the live game in this milestone. An already existing tag/release is a blocker for automatic reuse; report it for owner decision.

## Verification and completion
Follow AGENTS.md. Run syntax and regression checks and packaging tests, inspect the ZIP contents and checksum, review workflow and `git diff --check`. Record exact commands, tools, outcomes and limitations. Mark FGK-049 complete only when its implementation and acceptance checks are evidenced; actual publication remains pending P0-5 owner approval. No Lua runtime changes unless explicitly authorized.

Save `development/reports/P0-4-completion-report.md` using the report template. Update checklist and relevant documentation, commit implementation and report separately, push only if requested, then stop.
