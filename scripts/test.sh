#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SDK="$(xcrun --show-sdk-path)"
OUT="$ROOT/dist/ElapsedTimeTests"

mkdir -p "$ROOT/dist"

swiftc \
  -parse-as-library \
  -sdk "$SDK" \
  -target arm64-apple-macosx14.0 \
  -o "$OUT" \
  "$ROOT/Milestones/ElapsedTime.swift" \
  "$ROOT/Milestones/DisplayFormat.swift" \
  "$ROOT/Milestones/Milestone.swift" \
  "$ROOT/Tests/ElapsedTimeTests.swift"

"$OUT"
