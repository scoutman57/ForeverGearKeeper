# Development workflow

AGENTS.md defines permanent instructions. PROJECT_PLAN.md is the master checklist. AGENT_PROMPTS.md indexes scoped tasks in prompts/. Each assigned task creates a completion report in reports/ using REPORT_TEMPLATE.md. Review evidence before advancing. Development files are not addon runtime files and must not be included in install packages.

The runtime starts at `source/ForeverGearKeeper.toc`. For a manual install, place the contents of `source/` directly inside the client's `Interface/AddOns/ForeverGearKeeper/` folder. Keep the TOC, Lua modules and `Media/` in their existing relative locations. Keep the client's SavedVariables in `WTF/`.

`scripts/` contains the build and packaging tools, `.github/workflows/` contains GitHub Actions, and `dist/` contains generated release artifacts. Git ignores the root `dist/` directory.

Run the current offline checks from the repository root:

```sh
for file in source/*.lua development/tests/*.lua; do luac -p "$file" || exit; done
lua development/tests/p0-1.lua
lua development/tests/p0-2.lua
lua development/tests/p0-3.lua
lua development/tests/p0-6.lua
python3 development/bis/build.py --check
```

## Build and verify release assets

Use Python 3.10 or newer and a PUC-Rio Lua 5.1 compiler for the release syntax check. The builder defaults to `luac5.1`. Pass `--luac /path/to/luac` if the compiler uses a different name. GitHub Actions compiles Lua 5.1.5 for packaging and Lua 5.4.8 for the mock tests from official source archives with pinned SHA-256 digests. The Lua 5.1 parse checks the addon language syntax. Live WoW Forever API and rendering checks belong to P0-5. [Lua downloads and digests](https://www.lua.org/ftp/), [WoW Lua language reference](https://warcraft.wiki.gg/wiki/Lua).

From the repository root:

```sh
python3 scripts/package_release.py --luac luac5.1 --tag v0.3.2
FGK_LUAC51=luac5.1 python3 -m unittest discover -s development/tests -p 'test_*.py' -v
(cd dist && shasum -a 256 -c SHA256SUMS && cmp ForeverGearKeeper-v0.3.2.zip ForeverGearKeeper.zip)
```

Omit `--tag` for an untagged build. The TOC supplies the version. The builder writes `dist/ForeverGearKeeper-v0.3.2.zip`, `dist/ForeverGearKeeper.zip` and `dist/SHA256SUMS`. It archives the TOC, its Lua entries in load order, and the declared runtime assets from `source/`. Update the asset list in `scripts/package_release.py` when adding a runtime asset outside the TOC.

To install, exit WoW Forever and back up the existing addon and its character SavedVariables. Extract either verified ZIP into `Interface/AddOns/` so the TOC lands at `Interface/AddOns/ForeverGearKeeper/ForeverGearKeeper.toc`. Keep `WTF/` in place. To roll back, exit the game and restore the previous addon folder. The fixed ZIP name is served by the [permanent latest-release download](https://github.com/scoutman57/ForeverGearKeeper/releases/latest/download/ForeverGearKeeper.zip) once a release with the asset is published and marked Latest.

## Owner-authorized publication

Pull requests, pushes to `main` and manual workflow runs validate and build locally on the runner. A publication candidate must be a newly created `vMAJOR.MINOR.PATCH` tag pushed by the repository owner, match the TOC and pass validation. The owner must also set the repository Actions variable `AUTHORIZED_RELEASE_TAG` to that exact tag. The workflow transfers validated assets only for a qualifying run. [GitHub Actions push events](https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows#push).

1. Complete the P0-5 owner live checks and explicitly approve the exact commit and version for publication. Confirm the release changelog section is ready and the remote tag and any release or draft for it are absent.
2. In GitHub **Settings → Secrets and variables → Actions → Variables**, set `AUTHORIZED_RELEASE_TAG` to the approved tag. Create an annotated tag at the approved commit and push just that tag using the owner's account.

   ```sh
   git tag -a "$tag" "$approved_commit" -m "Forever Gear Keeper $tag"
   git push origin "refs/tags/$tag"
   ```

3. Inspect the validation and publish jobs. The publisher checks the remote tag's commit and stops if a release or draft already exists. GitHub CLI stages the release, uploads both ZIPs and `SHA256SUMS`, then publishes it as Latest with the changelog and installation instructions. Verify both downloads and their checksums, then clear the authorization variable. A draft left by an interrupted upload is a blocker for an automatic rerun. The owner decides how to resolve it. [GitHub CLI release creation](https://cli.github.com/manual/gh_release_create).

The existing `v0.3.1` tag points to the initial addon commit. It does not identify the packaged P0 source. The tag collision must be resolved by the owner before publication. The local v0.3.1 ZIPs can be used for verification independently of that decision.
