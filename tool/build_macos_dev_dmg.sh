#!/usr/bin/env bash
# Build a local development DMG of Serlink, branded "Serlink (Dev)".
#
# Unlike tool/build_macos_direct.sh (the formal Developer ID release path),
# this script is for local development builds:
#   - the app is branded "Serlink (Dev)" (bundle file name + display name) so
#     it can coexist with an App Store install of Serlink;
#   - the app keeps its Xcode development provisioning profile and matching
#     entitlements so the system actually lets it launch (stripping the
#     profile or signing with production entitlements gets the app killed at
#     launch with amfid error -413 "No matching profile found");
#   - after the DMG is created, intermediate .app copies are deleted so
#     LaunchServices/Spotlight do not index duplicate Serlink apps, and the
#     branded app is installed into /Applications.
#
# Notes:
#   - Signs with SERLINK_MACOS_CODE_SIGN_IDENTITY (default "Apple Development")
#     because local dev builds cannot be Developer ID signed here; such DMGs
#     are for the machine they are built on and are not notarized.
#   - CloudKit in this build talks to the Production environment (set via
#     com.apple.developer.icloud-container-environment in Direct.entitlements)
#     so it shares the same vault data as App Store / Developer ID builds.
#   - Defaults to ARCHS=arm64: the macOS 26 beta Command Line Tools ship a
#     lipo whose -verify_arch accepts only one architecture, which breaks
#     universal (arm64+x86_64) Flutter framework thinning. Override with
#     ARCHS="arm64 x86_64" once the toolchain is fixed.
#   - Set SERLINK_INSTALL_DEV_APP=0 to only build the DMG without replacing
#     the development app already installed on this Mac.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

DISPLAY_NAME="${SERLINK_APP_DISPLAY_NAME:-Serlink (Dev)}"
CODE_SIGN_IDENTITY="${SERLINK_MACOS_CODE_SIGN_IDENTITY:-Apple Development}"
ARCHS="${ARCHS:-arm64}"
INSTALL_APP="${SERLINK_INSTALL_DEV_APP:-1}"
if [[ "$INSTALL_APP" != 0 && "$INSTALL_APP" != 1 ]]; then
  echo "error: SERLINK_INSTALL_DEV_APP must be 0 or 1" >&2
  exit 1
fi
case "$ARCHS" in
  arm64) ARCH_SUFFIX=arm64 ;;
  x86_64) ARCH_SUFFIX=x86_64 ;;
  *) ARCH_SUFFIX=universal ;;
esac

BUILD_PATH="$ROOT_DIR/build/dev/xcode"
WORK_DIR="$ROOT_DIR/build/dev/dmg-staging"
BUNDLE_NAME="$DISPLAY_NAME.app"
STAGED_APP="$WORK_DIR/$BUNDLE_NAME"
HELPER_ENTITLEMENTS="$ROOT_DIR/macos/Runner/SerlinkMcp.entitlements"

echo "== flutter config (direct, release) =="
flutter build macos \
  --release \
  --dart-define=SERLINK_DISTRIBUTION=direct \
  --config-only

echo "== xcodebuild build for this Mac (ARCHS=$ARCHS) =="
rm -rf "$BUILD_PATH"
# Use the build action with a concrete destination: archive can reuse a
# development profile that excludes this Mac, even with a destination set.
xcodebuild build \
  -workspace macos/Runner.xcworkspace \
  -scheme Runner \
  -configuration Release \
  -destination "platform=macOS,arch=$(uname -m)" \
  -derivedDataPath "$BUILD_PATH" \
  SERLINK_MACOS_ENTITLEMENTS=Runner/Direct.entitlements \
  SERLINK_APP_DISPLAY_NAME="$DISPLAY_NAME" \
  SERLINK_DMG_INSTALLER_ENABLED=YES \
  ARCHS="$ARCHS" \
  -allowProvisioningUpdates \
  -allowProvisioningDeviceRegistration

BUILT_APP="$BUILD_PATH/Build/Products/Release/serlink.app"
if [[ ! -d "$BUILT_APP" ]]; then
  echo "error: built app not found at $BUILT_APP" >&2
  exit 1
fi

# Reuse the entitlements Xcode actually signed with: they match the embedded
# development provisioning profile (aps-environment=development etc.).
ENTITLEMENTS_PLIST="$WORK_DIR/built-entitlements.plist"
rm -rf "$WORK_DIR"
mkdir -p "$WORK_DIR"
codesign -d --entitlements "$ENTITLEMENTS_PLIST.raw" --xml "$BUILT_APP"
# codesign prepends an "Executable=..." line; keep only the XML plist.
sed -n '/<?xml/,$p' "$ENTITLEMENTS_PLIST.raw" > "$ENTITLEMENTS_PLIST"
rm "$ENTITLEMENTS_PLIST.raw"

echo "== stage $BUNDLE_NAME (keeping embedded provisioning profile) =="
cp -R "$BUILT_APP" "$STAGED_APP"

echo "== compile and sign serlink-mcp helper =="
VERSION=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" "$STAGED_APP/Contents/Info.plist")
dart compile exe "-DSERLINK_APP_VERSION=$VERSION" "$ROOT_DIR/cli/serlink_mcp.dart" \
  -o "$STAGED_APP/Contents/MacOS/serlink-mcp"
codesign \
  --force \
  --sign "$CODE_SIGN_IDENTITY" \
  --options runtime \
  --timestamp \
  --entitlements "$HELPER_ENTITLEMENTS" \
  --identifier com.alkinum.serlink.mcp \
  "$STAGED_APP/Contents/MacOS/serlink-mcp"

echo "== reseal app (identity: $CODE_SIGN_IDENTITY) =="
codesign \
  --force \
  --sign "$CODE_SIGN_IDENTITY" \
  --options runtime \
  --timestamp \
  --entitlements "$ENTITLEMENTS_PLIST" \
  "$STAGED_APP"
codesign --verify --deep --strict "$STAGED_APP"

BUILD_NUMBER=$(/usr/libexec/PlistBuddy -c "Print CFBundleVersion" "$STAGED_APP/Contents/Info.plist")
DMG_PATH="$ROOT_DIR/build/Serlink-$VERSION+$BUILD_NUMBER-$ARCH_SUFFIX-dev.dmg"

echo "== create $DMG_PATH =="
"$ROOT_DIR/tool/package_macos_dmg.sh" "$STAGED_APP" "$DMG_PATH"

if [[ "$INSTALL_APP" == 1 ]]; then
  echo "== install to /Applications/$BUNDLE_NAME =="
  # pgrep takes a regular expression; the default app name contains parentheses.
  RUNNING_PATTERN="$(printf '%s' "/Applications/$BUNDLE_NAME/Contents/MacOS/" | sed 's/[][(){}.^$*+?|\\]/\\&/g')"
  if pgrep -f "$RUNNING_PATTERN" > /dev/null; then
    echo "error: /Applications/$BUNDLE_NAME is currently running; quit it first" >&2
    exit 1
  fi
  rm -rf "/Applications/$BUNDLE_NAME"
  ditto "$STAGED_APP" "/Applications/$BUNDLE_NAME"
fi

echo "== remove intermediate .app copies =="
rm -rf "$WORK_DIR" "$BUILD_PATH"

echo "done: $DMG_PATH"
if [[ "$INSTALL_APP" == 1 ]]; then
  echo "installed: /Applications/$BUNDLE_NAME"
fi
