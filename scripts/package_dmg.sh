#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$ROOT/dist/Milestones.app"
DMG="$ROOT/dist/Milestones.dmg"
STAGE="$(mktemp -d "${TMPDIR:-/tmp}/milestones-dmg.XXXXXX")"
VOLUME_NAME="Milestones"

cleanup() {
  rm -rf "$STAGE"
}
trap cleanup EXIT

if [[ ! -d "$APP" ]]; then
  echo "Missing $APP. Run make build first." >&2
  exit 1
fi

ditto "$APP" "$STAGE/Milestones.app"
ln -s /Applications "$STAGE/Applications"

if [[ -f "$APP/Contents/Resources/AppIcon.icns" ]]; then
  cp "$APP/Contents/Resources/AppIcon.icns" "$STAGE/.VolumeIcon.icns"
fi

rm -f "$DMG"
hdiutil create \
  -volname "$VOLUME_NAME" \
  -srcfolder "$STAGE" \
  -ov \
  -format UDZO \
  "$DMG"

echo "Packaged $DMG"
