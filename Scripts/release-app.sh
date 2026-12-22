#!/usr/bin/env bash
set -euo pipefail

# Credentials stay in Keychain. This script prepares artifacts, not GitHub releases.
ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
: "${CODE_SIGN_IDENTITY:?Set a Developer ID Application signing identity}"
: "${NOTARY_PROFILE:?Set an existing notarytool Keychain profile name}"
case "$CODE_SIGN_IDENTITY" in
    "Developer ID Application:"*) ;;
    *) echo 'error: distribution requires Developer ID Application' >&2; exit 1 ;;
esac
VERSION=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$ROOT_DIR/Support/Info.plist")
BUILD=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "$ROOT_DIR/Support/Info.plist")
ARCH="$(uname -m)"
OUTPUT="$ROOT_DIR/dist/releases/$VERSION-$BUILD-$ARCH"
mkdir -p "$(dirname "$OUTPUT")"
# Refuse to overwrite an existing notarization run or its immutable artifacts.
mkdir "$OUTPUT"
APP="$OUTPUT/EyesCaller.app"
APP_OUTPUT_PATH="$APP" "$ROOT_DIR/Scripts/build-app.sh" release

/usr/bin/ditto -c -k --sequesterRsrc --keepParent "$APP" "$OUTPUT/submission.zip"
xcrun notarytool submit "$OUTPUT/submission.zip" --keychain-profile "$NOTARY_PROFILE" --wait --output-format json > "$OUTPUT/app-submission.json"
/usr/bin/plutil -extract status raw -o - "$OUTPUT/app-submission.json" | /usr/bin/grep -qx Accepted
xcrun stapler staple "$APP"
xcrun stapler validate "$APP"
/usr/bin/codesign --verify --deep --strict "$APP"
/usr/sbin/spctl --assess --type execute --verbose=2 "$APP"

NAME="EyesCaller-$VERSION-$BUILD-$ARCH"
/usr/bin/ditto -c -k --sequesterRsrc --keepParent "$APP" "$OUTPUT/$NAME.zip"
DMG_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/eyes-caller-dmg.XXXXXXXX")"
trap 'rm -rf "$DMG_ROOT"' EXIT
/usr/bin/ditto "$APP" "$DMG_ROOT/EyesCaller.app"
ln -s /Applications "$DMG_ROOT/Applications"
/usr/bin/hdiutil create -volname '眺眺 Eyes Caller' -srcfolder "$DMG_ROOT" -ov -format UDZO "$OUTPUT/$NAME.dmg"
/usr/bin/codesign --sign "$CODE_SIGN_IDENTITY" --timestamp "$OUTPUT/$NAME.dmg"
xcrun notarytool submit "$OUTPUT/$NAME.dmg" --keychain-profile "$NOTARY_PROFILE" --wait --output-format json > "$OUTPUT/dmg-submission.json"
/usr/bin/plutil -extract status raw -o - "$OUTPUT/dmg-submission.json" | /usr/bin/grep -qx Accepted
xcrun stapler staple "$OUTPUT/$NAME.dmg"
xcrun stapler validate "$OUTPUT/$NAME.dmg"
/usr/sbin/spctl --assess --type open --context context:primary-signature --verbose=2 "$OUTPUT/$NAME.dmg"
cd "$OUTPUT"
/usr/bin/shasum -a 256 "$NAME.zip" "$NAME.dmg" > SHA256SUMS.txt
echo "Verified release artifacts: $OUTPUT"
