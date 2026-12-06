#!/bin/bash
set -euo pipefail

APP_NAME="LocationTray"
BUNDLE_DIR="${APP_NAME}.app"
CONTENTS_DIR="${BUNDLE_DIR}/Contents"
MACOS_DIR="${CONTENTS_DIR}/MacOS"
STAGING_DIR="dmg_staging"
REPO_URL="https://github.com/gustavolcorreia/LocationTray"

# Read version metadata directly from Info.plist (Single Source of Truth)
VERSION=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" Info.plist)
BUILD=$(/usr/libexec/PlistBuddy -c "Print :CFBundleVersion" Info.plist)
DMG_NAME="${APP_NAME}-v${VERSION}.dmg"

# Optional: Set SIGN_IDENTITY="Developer ID Application: Your Name (TEAMID)" for public notarized releases
SIGN_IDENTITY="${SIGN_IDENTITY:--}"

SOURCES=(
  "Models/NetworkLocation.swift"
  "Models/AppSettings.swift"
  "Services/NetworkLocationManager.swift"
  "Services/UpdateChecker.swift"
  "Views/TrayView.swift"
  "Views/SettingsWindowController.swift"
  "Controllers/TrayController.swift"
  "main.swift"
)

echo "==> Building ${APP_NAME} v${VERSION} (Build ${BUILD})..."
rm -rf "${BUNDLE_DIR}" "${STAGING_DIR}" "${DMG_NAME}"
mkdir -p "${MACOS_DIR}"
cp Info.plist "${CONTENTS_DIR}/Info.plist"

SDK_PATH=$(xcrun --show-sdk-path)

# Build Universal Binary (Apple Silicon arm64 + Intel x86_64)
swiftc -sdk "${SDK_PATH}" -target arm64-apple-macos13.0 "${SOURCES[@]}" -o "${MACOS_DIR}/${APP_NAME}_arm64"
swiftc -sdk "${SDK_PATH}" -target x86_64-apple-macos13.0 "${SOURCES[@]}" -o "${MACOS_DIR}/${APP_NAME}_x86_64"
lipo -create -output "${MACOS_DIR}/${APP_NAME}" "${MACOS_DIR}/${APP_NAME}_arm64" "${MACOS_DIR}/${APP_NAME}_x86_64"
rm -f "${MACOS_DIR}/${APP_NAME}_arm64" "${MACOS_DIR}/${APP_NAME}_x86_64"

echo "==> Signing ${BUNDLE_DIR} with identity: ${SIGN_IDENTITY}..."
if [ "${SIGN_IDENTITY}" = "-" ]; then
  codesign --force --deep --sign - "${BUNDLE_DIR}"
else
  codesign --force --deep --options runtime --timestamp --sign "${SIGN_IDENTITY}" "${BUNDLE_DIR}"
fi

echo "==> Creating native DMG (${DMG_NAME}) via hdiutil..."
mkdir -p "${STAGING_DIR}"
cp -R "${BUNDLE_DIR}" "${STAGING_DIR}/"
ln -s /Applications "${STAGING_DIR}/Applications"

hdiutil create \
  -volname "${APP_NAME} v${VERSION}" \
  -srcfolder "${STAGING_DIR}" \
  -ov \
  -format UDZO \
  "${DMG_NAME}"

rm -rf "${STAGING_DIR}"

echo "==> Signing ${DMG_NAME}..."
if [ "${SIGN_IDENTITY}" = "-" ]; then
  codesign --force --sign - "${DMG_NAME}"
else
  codesign --force --timestamp --sign "${SIGN_IDENTITY}" "${DMG_NAME}"
  echo "==> Ready for notarization: xcrun notarytool submit ${DMG_NAME} --keychain-profile \"AC_PASSWORD\" --wait"
fi

echo "==> Done! Generated: ${DMG_NAME}"
echo "==> Upload ${DMG_NAME} to: ${REPO_URL}/releases/new?tag=v${VERSION}"
