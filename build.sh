#!/usr/bin/env bash
# Build script for SlapTalk — compiles via SwiftPM and assembles a proper
# macOS .app bundle with Info.plist + audio resources.
#
# Output: SlapTalk.app  (launch with `open SlapTalk.app`)

set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$DIR"

APP_NAME="SlapTalk"
APP_BUNDLE="${APP_NAME}.app"
BUILD_CONFIG="${1:-release}"

echo "→ swift build -c ${BUILD_CONFIG}"
swift build -c "${BUILD_CONFIG}" --arch arm64 --arch x86_64 2>&1 | tail -5

# Universal builds land under .build/apple/Products/<config>/<exe>
EXE="${DIR}/.build/apple/Products/$(echo ${BUILD_CONFIG} | tr '[:lower:]' '[:upper:]' | head -c1)$(echo ${BUILD_CONFIG} | cut -c2-)/${APP_NAME}"
if [ ! -f "${EXE}" ]; then
  # Single-arch fallback
  EXE="$(swift build -c "${BUILD_CONFIG}" --show-bin-path 2>/dev/null | tail -1)/${APP_NAME}"
fi
if [ ! -f "${EXE}" ]; then
  echo "ERROR: executable not found"
  exit 1
fi
echo "→ exe at ${EXE}"

echo "→ assembling ${APP_BUNDLE}"
rm -rf "${APP_BUNDLE}"
mkdir -p "${APP_BUNDLE}/Contents/MacOS"
mkdir -p "${APP_BUNDLE}/Contents/Resources/audio"

cp "${EXE}" "${APP_BUNDLE}/Contents/MacOS/${APP_NAME}"
cp "${DIR}/SlapTalk/Info.plist" "${APP_BUNDLE}/Contents/Info.plist"
cp "${DIR}/manifest.json" "${APP_BUNDLE}/Contents/Resources/manifest.json"
cp "${DIR}/audio/"*.wav "${APP_BUNDLE}/Contents/Resources/audio/"
# include SFX subfolder
if [ -d "${DIR}/audio/sfx" ]; then
  cp -R "${DIR}/audio/sfx" "${APP_BUNDLE}/Contents/Resources/audio/sfx"
fi

# Sign ad-hoc so macOS lets us run it locally without "developer can't be verified"
codesign --force --deep --sign - "${APP_BUNDLE}" 2>/dev/null || true

# Reset TCC if previously prompted (optional helper for re-runs during dev)
echo "→ done"
echo
echo "Run with:  open ${APP_BUNDLE}"
echo "First launch will ask for microphone permission."
