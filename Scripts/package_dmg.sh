#!/bin/zsh
set -euo pipefail

PROJECT_DIR="${0:A:h:h}"
APP_SOURCE="${CODEUSAGE_APP_PATH:-$PROJECT_DIR/dist/CodeUsage.app}"
BACKGROUND_SOURCE="$PROJECT_DIR/Assets/dmg-background-final@2x.png"
OUTPUT_DIR="${CODEUSAGE_OUTPUT_DIR:-$PROJECT_DIR/dist}"
PLIST="$APP_SOURCE/Contents/Info.plist"
if [[ ! -d "$APP_SOURCE" ]]; then
  echo "Missing app bundle: $APP_SOURCE" >&2
  exit 1
fi
if [[ ! -f "$BACKGROUND_SOURCE" ]]; then
  echo "Missing DMG background: $BACKGROUND_SOURCE" >&2
  exit 1
fi

LAYOUT_DEPS="$PROJECT_DIR/.cache/dmg-layout-deps"
export PYTHONPATH="$LAYOUT_DEPS${PYTHONPATH:+:$PYTHONPATH}"
if ! python3 -c 'import ds_store, mac_alias' >/dev/null 2>&1; then
  python3 -m pip install --target "$LAYOUT_DEPS" \
    --requirement "$PROJECT_DIR/Scripts/dmg-layout-requirements.txt"
fi

VERSION=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$PLIST")
ARCHS=$(/usr/bin/lipo -archs "$APP_SOURCE/Contents/MacOS/CodeUsage")
if [[ "$ARCHS" == *arm64* && "$ARCHS" == *x86_64* ]]; then
  PACKAGE_ARCH="universal"
elif [[ "$ARCHS" == *arm64* ]]; then
  PACKAGE_ARCH="arm64"
elif [[ "$ARCHS" == *x86_64* ]]; then
  PACKAGE_ARCH="x86_64"
else
  echo "Unsupported app architecture: $ARCHS" >&2
  exit 1
fi
VOLUME_NAME="CodeUsage"
OUTPUT_DMG="$OUTPUT_DIR/CodeUsage-${VERSION}-macos-${PACKAGE_ARCH}.dmg"
WORK_DIR=$(mktemp -d "${TMPDIR%/}/CodeUsageDMG.XXXXXX")
STAGING_DIR="$WORK_DIR/root"
RW_DMG="$WORK_DIR/CodeUsage-rw.dmg"
DEVICE=""
VERIFY_DEVICE=""
VERIFY_MOUNT_POINT="$WORK_DIR/verify"

cleanup() {
  if [[ -n "$VERIFY_DEVICE" ]]; then
    /usr/bin/hdiutil detach "$VERIFY_MOUNT_POINT" >/dev/null 2>&1 || \
      /usr/bin/hdiutil detach "$VERIFY_DEVICE" >/dev/null 2>&1 || true
  fi
  if [[ -n "$DEVICE" ]]; then
    /usr/bin/hdiutil detach "$DEVICE" >/dev/null 2>&1 || true
  fi
  rm -rf "$WORK_DIR"
}
trap cleanup EXIT

mkdir -p "$STAGING_DIR" "$OUTPUT_DIR"
/usr/bin/ditto "$APP_SOURCE" "$STAGING_DIR/CodeUsage.app"
ln -s /Applications "$STAGING_DIR/Applications"

mkdir -p "$STAGING_DIR/.background"
cp "$BACKGROUND_SOURCE" "$STAGING_DIR/.background/installer-background@2x.png"
cp "$PROJECT_DIR/Assets/AppIcon.icns" "$STAGING_DIR/.VolumeIcon.icns"

/usr/bin/hdiutil create \
  -srcfolder "$STAGING_DIR" \
  -volname "$VOLUME_NAME" \
  -fs HFS+ \
  -format UDRW \
  -ov "$RW_DMG" >/dev/null

mkdir -p "$WORK_DIR/mount"
ATTACH_OUTPUT=$(/usr/bin/hdiutil attach -readwrite -noverify -noautoopen -nobrowse \
  -mountpoint "$WORK_DIR/mount" "$RW_DMG")
DEVICE=$(echo "$ATTACH_OUTPUT" | awk '/Apple_HFS/ { print $1; exit }')
MOUNT_POINT=$(echo "$ATTACH_OUTPUT" | awk '/Apple_HFS/ { $1=$2=""; sub(/^  */, ""); print; exit }')
if [[ -z "$DEVICE" || -z "$MOUNT_POINT" || ! -d "$MOUNT_POINT" ]]; then
  echo "Could not mount writable DMG" >&2
  exit 1
fi

/usr/bin/xcrun SetFile -a V "$MOUNT_POINT/.background"
/usr/bin/xcrun SetFile -a V "$MOUNT_POINT/.VolumeIcon.icns"
/usr/bin/xcrun SetFile -a C "$MOUNT_POINT"

python3 "$PROJECT_DIR/Scripts/dmg_layout.py" "$MOUNT_POINT" "$BACKGROUND_SOURCE"
/bin/sync
/usr/bin/hdiutil detach "$DEVICE" >/dev/null
DEVICE=""

/usr/bin/hdiutil convert "$RW_DMG" \
  -format UDZO \
  -imagekey zlib-level=9 \
  -ov \
  -o "$OUTPUT_DMG" >/dev/null
/usr/bin/hdiutil verify "$OUTPUT_DMG" >/dev/null

# Re-open the final read-only image and validate the files that recipients
# actually receive, rather than trusting only the writable staging volume.
mkdir -p "$VERIFY_MOUNT_POINT"
VERIFY_ATTACH_OUTPUT=$(/usr/bin/hdiutil attach \
  -readonly \
  -nobrowse \
  -mountpoint "$VERIFY_MOUNT_POINT" \
  "$OUTPUT_DMG")
VERIFY_DEVICE=$(echo "$VERIFY_ATTACH_OUTPUT" | awk '/Apple_HFS/ { print $1; exit }')
if [[ -z "$VERIFY_DEVICE" || ! -d "$VERIFY_MOUNT_POINT" ]]; then
  echo "Could not mount the final DMG for verification" >&2
  exit 1
fi

python3 "$PROJECT_DIR/Scripts/dmg_layout.py" \
  "$VERIFY_MOUNT_POINT" "$BACKGROUND_SOURCE" --verify
if [[ ! -d "$VERIFY_MOUNT_POINT/CodeUsage.app" ]] || \
   [[ "$(readlink "$VERIFY_MOUNT_POINT/Applications")" != "/Applications" ]]; then
  echo "Final DMG payload verification failed" >&2
  exit 1
fi
/usr/bin/codesign --verify --deep --strict --all-architectures \
  "$VERIFY_MOUNT_POINT/CodeUsage.app"

/usr/bin/hdiutil detach "$VERIFY_MOUNT_POINT" >/dev/null
VERIFY_DEVICE=""

echo "$OUTPUT_DMG"
