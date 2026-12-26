# Development workflow

AGENTS.md defines permanent instructions. PROJECT_PLAN.md is the master checklist. AGENT_PROMPTS.md indexes scoped tasks in prompts/. Each assigned task creates a completion report in reports/ using REPORT_TEMPLATE.md. Review evidence before advancing. Development files are not addon runtime files and must not be included in install packages.

The runtime starts at `source/ForeverGearKeeper.toc`. For a manual install, place the contents of `source/` directly inside the client's `Interface/AddOns/ForeverGearKeeper/` folder. Keep the TOC, Lua modules and `Media/` in their existing relative locations. Keep the client's SavedVariables in `WTF/`.

`scripts/` is reserved for build and packaging tools, `.github/workflows/` for GitHub Actions, and `dist/` for generated release artifacts. Git ignores the root `dist/` directory. P0-4 defines the packaging work.

Run the current offline checks from the repository root:

```sh
for file in source/*.lua development/tests/*.lua; do luac -p "$file" || exit; done
lua development/tests/p0-1.lua
lua development/tests/p0-2.lua
lua development/tests/p0-3.lua
```
