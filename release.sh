#!/bin/bash
set -euo pipefail

APP_NAME="LocationTray"
BUNDLE_DIR="${APP_NAME}.app"
CONTENTS_DIR="${BUNDLE_DIR}/Contents"
MACOS_DIR="${CONTENTS_DIR}/MacOS"
RESOURCES_DIR="${CONTENTS_DIR}/Resources"
STAGING_DIR="dmg_staging"
REPO_URL="https://github.com/gustavolcorreia/LocationTray"

VERSION=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" Info.plist)
BUILD=$(/usr/libexec/PlistBuddy -c "Print :CFBundleVersion" Info.plist)
DMG_NAME="${APP_NAME}-v${VERSION}.dmg"
SIGN_IDENTITY="${SIGN_IDENTITY:--}"

SOURCES=(
  "Models/NetworkLocation.swift"
  "Models/AppSettings.swift"
  "Services/NetworkLocationManager.swift"
  "Services/UpdateChecker.swift"
  "Services/GlobalHotkeyManager.swift"
  "Views/TrayView.swift"
  "Views/SettingsWindowController.swift"
  "Views/AboutWindowController.swift"
  "Controllers/TrayController.swift"
  "main.swift"
)

echo "==> Building ${APP_NAME} v${VERSION} (Build ${BUILD})..."
rm -rf "${BUNDLE_DIR}" "${STAGING_DIR}" "${DMG_NAME}"
mkdir -p "${MACOS_DIR}" "${RESOURCES_DIR}"
cp Info.plist "${CONTENTS_DIR}/Info.plist"cp Info.plist AppIccp Info.plist "${CONTEIRcp Info.plist "${CONTENTS=$(xcp Info.plist "${CONTENTS_DIR}/Info.${cp Info.plist "${CONTENTS_DIR}-maccp Info.plist "${CONTENTS_DIR}/Info.pR}/${cp Info.plist "${CONTEc -scp Info.plist "$ -target x86_64cp Info.plist "${CONTENTS_DIR}/Info.plist"cp Info.plist AppIccp Info.plist "${CONTE-output "${MACOS_DIR}/${APP_NAME}" "${MACOS_DIR}/${APP_NAME}_arm64" "${MACcp Info.plist "${CONTENTS_DIR}/Info.pMACOS_DIR}/${APP_NAME}_arm64" "${MACOS_DIR}/${APP_NAME}_x86_64"

echo "==> Signingecho "==> Signingecho "==>ty:echo "==> Signingecho "==[ "${SIGN_IDENTITY}" = "-" ]; then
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
fi

echo "==> Done! Generated: ${DMG_NAME}"
echo "==> Upload ${DMG_NAME} to: ${REPO_URL}/releases/new?tag=v${VERSION}"
