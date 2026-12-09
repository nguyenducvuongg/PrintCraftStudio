#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="PrintCraft Studio"
EXECUTABLE_NAME="PrintCraftApp"
BUNDLE_ID="com.printcraft.studio"
VERSION="${PRINTCRAFT_VERSION:-1.0.0}"
BUILD_NUMBER="${PRINTCRAFT_BUILD:-1}"
OUT_DIR="${ROOT_DIR}/release"
APP_BUNDLE="${OUT_DIR}/${APP_NAME}.app"
DMG_STAGING="${OUT_DIR}/dmg-staging"
DMG_PATH="${OUT_DIR}/PrintCraftStudio-macOS-arm64.dmg"

SKIP_BUILD=false
APP_ONLY=false
DISABLE_SWIFTPM_SANDBOX=false
DMG_TMP="${DMG_PATH}.tmp.dmg"

cleanup() {
  rm -rf "$DMG_STAGING" "$DMG_TMP"
}
trap cleanup EXIT INT TERM

for arg in "$@"; do
  case "$arg" in
    --skip-build) SKIP_BUILD=true ;;
    --app-only) APP_ONLY=true ;;
    --disable-sandbox) DISABLE_SWIFTPM_SANDBOX=true ;;
    -h|--help)
      echo "Usage: $0 [--skip-build] [--app-only] [--disable-sandbox]"
      exit 0
      ;;
    *)
      echo "Unknown option: $arg" >&2
      echo "Usage: $0 [--skip-build] [--app-only] [--disable-sandbox]" >&2
      exit 2
      ;;
  esac
done

cd "$ROOT_DIR"

BUILD_ARGS=(build -c release --arch arm64)
if [ "$DISABLE_SWIFTPM_SANDBOX" = true ]; then
  BUILD_ARGS+=(--disable-sandbox)
fi

if [ "$SKIP_BUILD" = false ]; then
  echo "Building ${EXECUTABLE_NAME} (arm64 Release)..."
  swift "${BUILD_ARGS[@]}"
fi

BIN_PATH="$(swift "${BUILD_ARGS[@]}" --show-bin-path 2>/dev/null || true)"
if [ -z "$BIN_PATH" ] || [ ! -f "${BIN_PATH}/${EXECUTABLE_NAME}" ]; then
  if [ -f "${ROOT_DIR}/.build/out/Products/Release/${EXECUTABLE_NAME}" ]; then
    BIN_PATH="${ROOT_DIR}/.build/out/Products/Release"
  else
    BIN_PATH="${ROOT_DIR}/.build/arm64-apple-macosx/release"
  fi
fi
BINARY="${BIN_PATH}/${EXECUTABLE_NAME}"
if [ ! -f "$BINARY" ]; then
  echo "ERROR: Release binary not found at $BINARY" >&2
  exit 1
fi
if ! lipo -archs "$BINARY" | grep -qw arm64; then
  echo "ERROR: Expected arm64 architecture in $BINARY" >&2
  exit 1
fi

rm -rf "$APP_BUNDLE" "$DMG_STAGING" "$DMG_TMP"
mkdir -p "${APP_BUNDLE}/Contents/MacOS" "${APP_BUNDLE}/Contents/Resources"

cp "$BINARY" "${APP_BUNDLE}/Contents/MacOS/${EXECUTABLE_NAME}"
chmod +x "${APP_BUNDLE}/Contents/MacOS/${EXECUTABLE_NAME}"

# Copy SwiftPM resource bundles (50 seasonal frames + vi/en Localizable strings), never optional AI weights.
shopt -s nullglob
for bundle in "${BIN_PATH}"/*.bundle; do
  echo "Copying resource bundle: $(basename "$bundle")"
  cp -R "$bundle" "${APP_BUNDLE}/Contents/Resources/"
done
shopt -u nullglob

for required_bundle in GRDB_GRDB.bundle PrintCraftStudio_PrintCraft2DEngine.bundle PrintCraftStudio_PrintCraftApp.bundle; do
  if [ ! -d "${APP_BUNDLE}/Contents/Resources/${required_bundle}" ]; then
    echo "ERROR: Missing required resource bundle: ${required_bundle}" >&2
    exit 1
  fi
done

cat > "${APP_BUNDLE}/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleDevelopmentRegion</key>
  <string>vi</string>
  <key>CFBundleDisplayName</key>
  <string>${APP_NAME}</string>
  <key>CFBundleExecutable</key>
  <string>${EXECUTABLE_NAME}</string>
  <key>CFBundleIdentifier</key>
  <string>${BUNDLE_ID}</string>
  <key>CFBundleInfoDictionaryVersion</key>
  <string>6.0</string>
  <key>CFBundleLocalizations</key>
  <array>
    <string>vi</string>
    <string>en</string>
  </array>
  <key>CFBundleName</key>
  <string>${APP_NAME}</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>CFBundleShortVersionString</key>
  <string>${VERSION}</string>
  <key>CFBundleVersion</key>
  <string>${BUILD_NUMBER}</string>
  <key>LSMinimumSystemVersion</key>
  <string>15.0</string>
  <key>NSHighResolutionCapable</key>
  <true/>
  <key>NSPrincipalClass</key>
  <string>NSApplication</string>
</dict>
</plist>
PLIST

plutil -lint "${APP_BUNDLE}/Contents/Info.plist" >/dev/null

echo "Signing ${APP_BUNDLE}..."
xattr -cr "${APP_BUNDLE}"
SIGN_IDENTITY="${CODESIGN_IDENTITY:--}"
SIGN_ARGS=(--force --deep --sign "${SIGN_IDENTITY}")
if [ "$SIGN_IDENTITY" != "-" ]; then
  SIGN_ARGS+=(--options runtime)
fi
codesign "${SIGN_ARGS[@]}" "${APP_BUNDLE}"
codesign --verify --deep --strict "${APP_BUNDLE}"
echo "Verified signed bundle: ${APP_BUNDLE}"

if [ "$APP_ONLY" = true ]; then
  exit 0
fi

rm -f "$DMG_PATH" "$DMG_TMP"
mkdir -p "$DMG_STAGING"
ditto "$APP_BUNDLE" "${DMG_STAGING}/${APP_NAME}.app"
ln -s /Applications "${DMG_STAGING}/Applications"

echo "Creating ${DMG_PATH}..."
hdiutil create -volname "${APP_NAME}" -srcfolder "${DMG_STAGING}" -ov -format UDZO "$DMG_TMP"
mv "$DMG_TMP" "$DMG_PATH"
hdiutil verify "$DMG_PATH"
echo "Created & verified DMG: ${DMG_PATH}"
