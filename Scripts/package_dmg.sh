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
DMG_PATH="${OUT_DIR}/PrintCraftStudio-macOS-arm64.dmg"
WORK_DIR="$(mktemp -d /tmp/printcraft-pkg.XXXXXX)"
STAGED_APP="${WORK_DIR}/${APP_NAME}.app"
DMG_STAGING="${WORK_DIR}/dmg-staging"
DMG_TMP="${WORK_DIR}/PrintCraftStudio-macOS-arm64.tmp.dmg"

SKIP_BUILD=false
APP_ONLY=false
DISABLE_SWIFTPM_SANDBOX=false

cleanup() {
  rm -rf "$WORK_DIR"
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

mkdir -p "${STAGED_APP}/Contents/MacOS" "${STAGED_APP}/Contents/Resources"

cp -X "$BINARY" "${STAGED_APP}/Contents/MacOS/${EXECUTABLE_NAME}"
chmod +x "${STAGED_APP}/Contents/MacOS/${EXECUTABLE_NAME}"

# Copy SwiftPM resource bundles (50 seasonal frames + vi/en Localizable strings), never optional AI weights.
shopt -s nullglob
for bundle in "${BIN_PATH}"/*.bundle; do
  echo "Copying resource bundle: $(basename "$bundle")"
  cp -R -X "$bundle" "${STAGED_APP}/Contents/Resources/"
done
shopt -u nullglob

for required_bundle in GRDB_GRDB.bundle PrintCraftStudio_PrintCraft2DEngine.bundle PrintCraftStudio_PrintCraftApp.bundle; do
  if [ ! -d "${STAGED_APP}/Contents/Resources/${required_bundle}" ]; then
    echo "ERROR: Missing required resource bundle: ${required_bundle}" >&2
    exit 1
  fi
done

cat > "${STAGED_APP}/Contents/Info.plist" <<PLIST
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

plutil -lint "${STAGED_APP}/Contents/Info.plist" >/dev/null

echo "Signing ${STAGED_APP}..."
xattr -cr "${STAGED_APP}"
SIGN_IDENTITY="${CODESIGN_IDENTITY:--}"
SIGN_ARGS=(--force --deep --sign "${SIGN_IDENTITY}")
if [ "$SIGN_IDENTITY" != "-" ]; then
  SIGN_ARGS+=(--options runtime)
fi
codesign "${SIGN_ARGS[@]}" "${STAGED_APP}"
codesign --verify --deep --strict "${STAGED_APP}"
echo "Verified signed bundle: ${STAGED_APP}"

mkdir -p "$OUT_DIR"
rm -rf "$APP_BUNDLE"

if [ "$APP_ONLY" = true ]; then
  ditto --norsrc "$STAGED_APP" "$APP_BUNDLE"
  exit 0
fi

rm -f "$DMG_PATH" "$DMG_TMP"
mkdir -p "$DMG_STAGING"
ditto --norsrc "$STAGED_APP" "${DMG_STAGING}/${APP_NAME}.app"
ln -s /Applications "${DMG_STAGING}/Applications"

echo "Creating ${DMG_PATH}..."
hdiutil create -volname "${APP_NAME}" -srcfolder "${DMG_STAGING}" -ov -format UDZO "$DMG_TMP"
hdiutil verify "$DMG_TMP"
cp -f "$DMG_TMP" "$DMG_PATH"
hdiutil verify "$DMG_PATH"
echo "Created & verified DMG: ${DMG_PATH}"
