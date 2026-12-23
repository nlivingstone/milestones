#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="Milestones"
BUILD_DIR="$ROOT/dist"
APP_DIR="$BUILD_DIR/${APP_NAME}.app"
MACOS_DIR="$APP_DIR/Contents/MacOS"
RES_DIR="$APP_DIR/Contents/Resources"
SDK="$(xcrun --show-sdk-path)"
TARGET="arm64-apple-macosx14.0"

mkdir -p "$MACOS_DIR" "$RES_DIR"

echo "Generating app icon..."
swift "$ROOT/scripts/generate_icon.swift" "$ROOT/Milestones/Resources"
iconutil -c icns "$ROOT/Milestones/Resources/AppIcon.iconset" -o "$RES_DIR/AppIcon.icns"
cp "$RES_DIR/AppIcon.icns" "$ROOT/Milestones/Resources/AppIcon.icns"

echo "Compiling ${APP_NAME}..."
SOURCES=(
  "$ROOT/Milestones/MilestonesApp.swift"
  "$ROOT/Milestones/AppModel.swift"
  "$ROOT/Milestones/ElapsedTime.swift"
  "$ROOT/Milestones/DisplayFormat.swift"
  "$ROOT/Milestones/Milestone.swift"
  "$ROOT/Milestones/TrackedMilestone.swift"
  "$ROOT/Milestones/Preferences.swift"
  "$ROOT/Milestones/TimeSinceImport.swift"
  "$ROOT/Milestones/LaunchAtLogin.swift"
  "$ROOT/Milestones/MilestoneNotifier.swift"
  "$ROOT/Milestones/WidgetSnapshot.swift"
  "$ROOT/Milestones/WindowPresenter.swift"
  "$ROOT/Milestones/Views/IconPicker.swift"
  "$ROOT/Milestones/Views/MilestoneDateTimePicker.swift"
  "$ROOT/Milestones/Views/MilestoneTimePicker.swift"
  "$ROOT/Milestones/Views/MilestoneIconImage.swift"
  "$ROOT/Milestones/Views/MenuBarLabel.swift"
  "$ROOT/Milestones/Views/MenuBarPanel.swift"
  "$ROOT/Milestones/Views/OnboardingView.swift"
  "$ROOT/Milestones/Views/SettingsView.swift"
)

swiftc \
  -parse-as-library \
  -O \
  -sdk "$SDK" \
  -target "$TARGET" \
  -framework SwiftUI \
  -framework AppKit \
  -framework ServiceManagement \
  -framework UserNotifications \
  -framework WidgetKit \
  -o "$MACOS_DIR/${APP_NAME}" \
  "${SOURCES[@]}"

cp "$ROOT/Milestones/Info.plist" "$APP_DIR/Contents/Info.plist"
echo -n "APPL????" > "$APP_DIR/Contents/PkgInfo"

echo "Compiling widgets..."
WIDGET_DIR="$APP_DIR/Contents/PlugIns/MilestonesWidgets.appex"
WIDGET_MACOS="$WIDGET_DIR/Contents/MacOS"
mkdir -p "$WIDGET_MACOS"

OVERLAY="$BUILD_DIR/WidgetKitOverlay"
python3 - "$SDK" "$OVERLAY" <<'PY'
import pathlib, shutil, sys
sdk, overlay = map(pathlib.Path, sys.argv[1:])
source = sdk / "System/Library/Frameworks/WidgetKit.framework/Modules/WidgetKit.swiftmodule"
destination = overlay / "WidgetKit.swiftmodule"
if destination.exists():
    shutil.rmtree(destination)
destination.parent.mkdir(parents=True, exist_ok=True)
shutil.copytree(source, destination)
declarations = """
@_weakLinked public enum WidgetBackgroundStyle {
    case transparent
    case blur
    case opaque
}
extension SwiftUI.WidgetConfiguration {
    @_weakLinked nonisolated public func preferredBackgroundStyle(_ style: WidgetKit.WidgetBackgroundStyle) -> some SwiftUI.WidgetConfiguration
}
"""
for interface in destination.glob("*.swiftinterface"):
    text = interface.read_text()
    if "preferredBackgroundStyle" not in text:
        interface.write_text(text + declarations)
PY

WIDGET_SOURCES=(
  "$ROOT/Widgets/MilestonesWidgets.swift"
  "$ROOT/Widgets/WidgetViews.swift"
  "$ROOT/Widgets/WidgetHostBackground.swift"
  "$ROOT/Milestones/WidgetSnapshot.swift"
  "$ROOT/Milestones/TrackedMilestone.swift"
  "$ROOT/Milestones/ElapsedTime.swift"
  "$ROOT/Milestones/DisplayFormat.swift"
  "$ROOT/Milestones/Milestone.swift"
  "$ROOT/Milestones/Views/MilestoneIconImage.swift"
)

swiftc \
  -parse-as-library \
  -application-extension \
  -O \
  -sdk "$SDK" \
  -target "$TARGET" \
  -I "$OVERLAY" \
  -framework SwiftUI \
  -framework WidgetKit \
  -Xlinker -e -Xlinker _NSExtensionMain \
  -o "$WIDGET_MACOS/MilestonesWidgets" \
  "${WIDGET_SOURCES[@]}"

cp "$ROOT/Widgets/Info.plist" "$WIDGET_DIR/Contents/Info.plist"
echo -n "XPC!????" > "$WIDGET_DIR/Contents/PkgInfo"

ENTITLEMENTS="$ROOT/Widgets/MilestonesWidgets.entitlements"
GENERATED_ENTITLEMENTS="$BUILD_DIR/MilestonesWidgets.entitlements"
HOME_SUPPORT="$HOME/Library/Application Support/Milestones/"
python3 - "$ENTITLEMENTS" "$GENERATED_ENTITLEMENTS" "$HOME_SUPPORT" <<'PY'
import pathlib, sys
src, dest, home_support = sys.argv[1:]
text = pathlib.Path(src).read_text()
text = text.replace("/Users/neil/Library/Application Support/Milestones/", home_support)
pathlib.Path(dest).write_text(text)
PY

codesign --force --sign - --entitlements "$GENERATED_ENTITLEMENTS" "$WIDGET_DIR" >/dev/null
codesign --force --sign - "$APP_DIR" >/dev/null
touch "$APP_DIR" "$APP_DIR/Contents/Info.plist" "$APP_DIR/Contents/Resources/AppIcon.icns"

echo "Built $APP_DIR"
echo "Run with: open \"$APP_DIR\""
