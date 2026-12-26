# P0-0 — Project Organization

Target version is v0.3.1. This repository milestone has no functional prerequisites. Review the existing P0-1 report for regression evidence.

## Scope and acceptance criteria

- Use `git mv` to move the addon TOC, Lua modules and required runtime assets into root-level `source/`. Preserve relative runtime paths, file contents, TOC load order, metadata and SavedVariables.
- Keep documentation at the repository root or under `development/`. Update development and installation instructions, milestone prompts and existing tests to use the new paths.
- Reserve `scripts/` for build and packaging tools and `.github/workflows/` for GitHub Actions. Reserve `dist/` for generated release artifacts and ignore it in Git.
- Update P0-4 to build both install-ready release ZIPs from `source/`, placing its contents directly under a single `ForeverGearKeeper/` directory in each archive. Packaging tools, workflows and publication belong to later milestones.

## Verification and completion

Compare the moved runtime files with the starting revision, check TOC references and Lua asset paths, run Lua syntax and existing mocked regression checks, and review `git diff --check`. Record the results and live-test status in `development/reports/P0-0-completion-report.md` using `development/REPORT_TEMPLATE.md`. Commit the restructuring separately from the report and plan status per AGENTS.md. Stop after P0-0.
