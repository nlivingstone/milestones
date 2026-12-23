#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP_PLIST="$ROOT/Milestones/Info.plist"
WIDGET_PLIST="$ROOT/Widgets/Info.plist"
REQUESTED_VERSION="${1:-}"

cd "$ROOT"

fail() {
  echo "$1" >&2
  exit 1
}

plist_get() {
  /usr/libexec/PlistBuddy -c "Print :$2" "$1"
}

plist_set() {
  /usr/libexec/PlistBuddy -c "Set :$2 $3" "$1"
}

current_version="$(plist_get "$APP_PLIST" CFBundleShortVersionString)"
current_build="$(plist_get "$APP_PLIST" CFBundleVersion)"

if [[ -n "$REQUESTED_VERSION" ]]; then
  version="$REQUESTED_VERSION"
elif git rev-parse -q --verify "refs/tags/v$current_version" >/dev/null; then
  IFS=. read -r major minor patch <<<"$current_version"
  version="$major.$minor.$((patch + 1))"
else
  version="$current_version"
fi

[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || fail "Version must look like 1.0.0"

tag="v$version"
build="$((current_build + 1))"

[[ -z "$(git status --porcelain)" ]] || fail "Working tree is dirty. Commit or stash changes before releasing."
[[ "$(git rev-parse --abbrev-ref HEAD)" == "main" ]] || fail "Releases must be created from main."
git rev-parse -q --verify "refs/tags/$tag" >/dev/null && fail "Tag $tag already exists."
if git ls-remote --tags origin "refs/tags/$tag" | grep -q .; then
  fail "Remote tag $tag already exists."
fi

echo "Releasing $tag (build $build)"

make test

plist_set "$APP_PLIST" CFBundleShortVersionString "$version"
plist_set "$APP_PLIST" CFBundleVersion "$build"
plist_set "$WIDGET_PLIST" CFBundleShortVersionString "$version"
plist_set "$WIDGET_PLIST" CFBundleVersion "$build"

git add "$APP_PLIST" "$WIDGET_PLIST"
if ! git diff --cached --quiet; then
  git commit -m "$(cat <<EOF
Release $tag

EOF
)"
fi

git tag -a "$tag" -m "Milestones $version"
git push origin HEAD
git push origin "$tag"

echo "Pushed $tag"
echo "GitHub Actions will build the DMG and publish the release."
echo "Watch with: gh run list --workflow=release.yml"
