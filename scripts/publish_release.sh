#!/usr/bin/env bash
set -euo pipefail

fail() {
  printf '%s\n' "$*" >&2
  exit 1
}

: "${GH_REPO:?Missing GitHub repository}"
: "${RELEASE_TAG:?Missing release tag}"
: "${VALIDATED_COMMIT:?Missing tested commit}"
: "${GH_TOKEN:?Missing release token}"
[[ $RELEASE_TAG =~ ^v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]] || fail "Invalid version tag."
[[ ${AUTHORIZED_RELEASE_TAG:-} == "$RELEASE_TAG" ]] || fail "The owner has not authorized $RELEASE_TAG."
[[ $VALIDATED_COMMIT =~ ^[0-9a-f]{40}$ ]] || fail "Invalid tested commit."

versioned="ForeverGearKeeper-$RELEASE_TAG.zip"
latest=ForeverGearKeeper.zip
(
  cd dist
  cmp -s "$versioned" "$latest" || fail "Release ZIPs are missing or differ."
  expected=$(shasum -a 256 "$versioned" "$latest")
  [[ $expected == "$(cat SHA256SUMS)" ]] || fail "SHA256SUMS must match both release ZIPs."
  unzip -tq "$versioned"
)

notes=$(mktemp)
trap 'rm -f "$notes"' EXIT
awk -v version="${RELEASE_TAG#v}" '
  /^## / {
    if (found) exit
    found = ($2 == version)
  }
  found { print }
  END { if (!found) exit 1 }
' CHANGELOG.md > "$notes" || fail "No changelog section for $RELEASE_TAG."
cat >> "$notes" <<'NOTES'

## Installation

Exit WoW Forever. Back up the existing ForeverGearKeeper addon and its character SavedVariables. Extract either ZIP and put its single ForeverGearKeeper folder inside the WoW Forever Interface/AddOns directory. Confirm ForeverGearKeeper.toc is directly inside that folder. Keep the client's WTF directory in place. Enable Forever Gear Keeper on the AddOns screen after restarting.
NOTES
printf '\n[Permanent latest-release download](https://github.com/%s/releases/latest/download/ForeverGearKeeper.zip)\n' "$GH_REPO" >> "$notes"

# List releases with the write-capable token so existing drafts also block publication.
existing=$(gh api --paginate "repos/$GH_REPO/releases?per_page=100" --jq '.[].tag_name')
if grep -Fxq -- "$RELEASE_TAG" <<< "$existing"; then
  fail "A release or draft already exists for $RELEASE_TAG. Resolve it with the owner."
fi

# Pin the server-side tag to the commit verified by CI, including annotated tags.
object=$(gh api "repos/$GH_REPO/git/ref/tags/$RELEASE_TAG" --jq '.object | [.type, .sha] | @tsv')
read -r kind sha <<< "$object"
if [[ $kind == tag ]]; then
  object=$(gh api "repos/$GH_REPO/git/tags/$sha" --jq '.object | [.type, .sha] | @tsv')
  read -r kind sha <<< "$object"
fi
[[ $kind == commit && $sha == "$VALIDATED_COMMIT" ]] || fail "Remote tag does not identify the tested commit."

# With assets, gh creates a draft, uploads all files and then publishes it.
gh release create "$RELEASE_TAG" --repo "$GH_REPO" --verify-tag --latest \
  --title "Forever Gear Keeper $RELEASE_TAG" --notes-file "$notes" \
  "dist/$versioned" "dist/$latest" dist/SHA256SUMS
