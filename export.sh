#!/usr/bin/env bash
# Package SlapTalk.app into a distributable DMG that friends can mount and
# drag into /Applications.
#
# IMPORTANT: this is ad-hoc signed, NOT notarized by Apple. First launch
# will hit Gatekeeper. Recipients should:
#   1. Mount the DMG, drag SlapTalk to /Applications
#   2. Right-click SlapTalk in /Applications → Open → "Open" again
#   3. After the first override, normal double-click works forever.
#
# To upgrade to a fully-notarized build (no Gatekeeper friction) you'd need:
#   - Apple Developer Program ($99/year)
#   - Real Developer ID signing cert
#   - notarytool submission step
# Optional — you can do that later when you're ready to ship publicly.

set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$DIR"

APP_BUNDLE="SlapTalk.app"
VERSION="$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' \
    "${APP_BUNDLE}/Contents/Info.plist" 2>/dev/null || echo "0.1")"
DMG_NAME="SlapTalk-${VERSION}.dmg"
STAGING="${DIR}/.dmg_staging"

# 1. Make sure the app is freshly built
echo "→ rebuilding ${APP_BUNDLE}…"
bash "${DIR}/build.sh" 2>&1 | tail -3

# 2. Strip quarantine + finder metadata so it doesn't ask "downloaded from
#    the internet" twice. Recipients still get the Gatekeeper prompt the
#    first time because we're ad-hoc signed, but at least it's clean.
xattr -cr "${APP_BUNDLE}" || true

# 3. Re-sign ad-hoc with --deep so every embedded framework / resource is
#    covered. macOS 14+ refuses to launch an unsigned app outright.
codesign --force --deep --sign - "${APP_BUNDLE}" 2>/dev/null || true

# 4. Stage a clean DMG layout: just the app + an /Applications symlink so
#    the user can drag-to-install in one motion.
rm -rf "${STAGING}"
mkdir -p "${STAGING}"
cp -R "${APP_BUNDLE}" "${STAGING}/"
ln -s /Applications "${STAGING}/Applications"

# 5. Build the DMG. UDZO = compressed, read-only — half the size.
echo "→ creating ${DMG_NAME}…"
rm -f "${DMG_NAME}"
hdiutil create \
    -volname "SlapTalk ${VERSION}" \
    -srcfolder "${STAGING}" \
    -ov -format UDZO \
    "${DMG_NAME}" >/dev/null

# 6. Sign the DMG itself (also ad-hoc) so macOS doesn't flag it on mount.
codesign --force --sign - "${DMG_NAME}" 2>/dev/null || true

rm -rf "${STAGING}"

SIZE="$(du -sh "${DMG_NAME}" | awk '{print $1}')"
echo
echo "✓ ${DMG_NAME}  (${SIZE})"
echo
echo "Share this DMG with friends. They:"
echo "  1. Double-click the DMG to mount it"
echo "  2. Drag SlapTalk → Applications"
echo "  3. First launch: right-click SlapTalk in Applications → Open → Open"
echo "     (Gatekeeper warning is normal — ad-hoc signed, not notarized)"
echo "  4. Mic permission prompt appears once. Camera prompt only if they"
echo "     opt into the camera-gate feature in Settings."
echo
echo "Note: talk-back is OFF by default and needs SMALLEST_API_KEY to work."
echo "      Everything else (slaps, blows, voice lines) is fully offline."
