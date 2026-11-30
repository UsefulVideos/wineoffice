#!/bin/sh

set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
repo_root=$(CDPATH= cd -- "$script_dir/.." && pwd -P)

fail()
{
    printf 'wineoffice release: %s\n' "$*" >&2
    exit 1
}

for tool in git gh python3; do
    command -v "$tool" >/dev/null 2>&1 || fail "$tool is required"
done

if [ -n "$(git -C "$repo_root" status --porcelain --untracked-files=normal)" ]; then
    fail "commit and push all source changes before publishing a release"
fi

branch=$(git -C "$repo_root" branch --show-current)
[ -n "$branch" ] || fail "detached HEAD is not supported; check out the release branch"
upstream=$(git -C "$repo_root" rev-parse --abbrev-ref --symbolic-full-name '@{upstream}') ||
    fail "current branch has no upstream tracking branch"
tracking_remote=${upstream%%/*}
tracking_branch=${upstream#*/}
git -C "$repo_root" fetch --quiet "$tracking_remote" "$tracking_branch"
local_commit=$(git -C "$repo_root" rev-parse HEAD)
remote_commit=$(git -C "$repo_root" rev-parse "$upstream")
[ "$local_commit" = "$remote_commit" ] ||
    fail "push the current branch before publishing; HEAD differs from $upstream"

git -C "$repo_root" remote get-url origin >/dev/null 2>&1 ||
    fail "origin remote is not configured"
repo=$(cd "$repo_root" && gh repo view --json nameWithOwner --jq '.nameWithOwner') ||
    fail "could not identify the GitHub repository; check gh authentication"
version=$(sed -n 's/^Wine version //p' "$repo_root/VERSION" | head -n 1)
case "$version" in
    ''|*[!A-Za-z0-9._-]*) fail "VERSION must contain a safe release version" ;;
esac
short_commit=$(git -C "$repo_root" rev-parse --short=10 HEAD)
tag="wineoffice-$version-$short_commit"
title="WineOffice $version ($short_commit)"

if release_info=$(gh api "repos/$repo/releases/tags/$tag" 2>&1); then
    is_draft=$(printf '%s' "$release_info" | python3 -c \
        'import json,sys; print("true" if json.load(sys.stdin).get("draft") else "false")')
else
    case "$release_info" in
        *"HTTP 404"*) is_draft=missing ;;
        *) fail "could not inspect release $tag: $release_info" ;;
    esac
fi

before_run=$(gh run list --repo "$repo" --workflow release-packages.yml --limit 1 \
    --json databaseId --jq '.[0].databaseId // 0')

case "$is_draft" in
    missing)
        printf 'Creating and publishing %s at commit %s.\n' "$tag" "$local_commit"
        gh release create "$tag" --repo "$repo" --target "$local_commit" \
            --title "$title" \
            --notes "Automated WineOffice package release for Wine $version at commit $local_commit."
        ;;
    true)
        printf 'Publishing existing draft release %s and refreshing its packages.\n' "$tag"
        gh release edit "$tag" --repo "$repo" --draft=false
        ;;
    false)
        printf 'Refreshing package assets for published release %s.\n' "$tag"
        gh workflow run release-packages.yml --repo "$repo" --ref "$branch" \
            --field "release_tag=$tag" --field publish_release=true
        ;;
    *) fail "unexpected release state for $tag" ;;
esac

run_id=
attempt=0
while [ "$attempt" -lt 60 ]; do
    runs=$(gh run list --repo "$repo" --workflow release-packages.yml --limit 20 \
        --json databaseId,event,headBranch)
    run_id=$(printf '%s' "$runs" | python3 -c '
import json, sys
previous, tag, branch = int(sys.argv[1]), sys.argv[2], sys.argv[3]
runs = json.load(sys.stdin)
matches = [
    run for run in runs
    if int(run["databaseId"]) > previous
    and run.get("event") in ("release", "workflow_dispatch")
    and run.get("headBranch") in (tag, branch)
]
print(max(matches, key=lambda run: int(run["databaseId"]))["databaseId"] if matches else "")
' "$before_run" "$tag" "$branch")
    [ -z "$run_id" ] || break
    attempt=$((attempt + 1))
    sleep 10
done
[ -n "$run_id" ] || fail "package workflow did not start for $tag; inspect GitHub Actions"

printf 'Waiting for GitHub Actions run %s to build and publish packages.\n' "$run_id"
gh run watch "$run_id" --repo "$repo" --exit-status --interval 10

assets=$(gh release view "$tag" --repo "$repo" --json assets --jq '.assets[].name')
printf '%s\n' "$assets" | python3 -c '
import sys
names = [line.rstrip("\n") for line in sys.stdin if line.strip()]
required = (".deb", ".rpm", ".pkg.tar.zst", ".snap", ".flatpak", ".AppImage")
missing = [suffix for suffix in required if not any(name.endswith(suffix) for name in names)]
if not any(name.endswith("-binaries.tar.zst") for name in names):
    missing.append("pre-compiled Linux binaries (.tar.zst)")
if missing:
    raise SystemExit("Release is missing package formats: " + ", ".join(missing))
print("Verified release assets: " + ", ".join(required) + ", pre-compiled Linux binaries")
'
