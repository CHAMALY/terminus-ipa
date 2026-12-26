#!/bin/bash
# Terminus -> unsigned .ipa builder (works with ANY recent Xcode, not only iOS 27 SDK)
#
#   chmod +x build_ipa.sh
#   ./build_ipa.sh                 # Terminus-unsigned.ipa  (exploit app)
#   DEMO=1 ./build_ipa.sh          # Demo-unsigned.ipa      (SpringBoard RemoteCall demo)
#
# What changed vs the plain script:
#   1) no scheme needed  -> uses -target (projects without shared schemes still build)
#   2) SDK aware         -> if the installed Xcode SDK is older than the project target,
#                           the deployment target is lowered automatically at build time
#   3) arch fallback     -> arm64e, then arm64 if the toolchain refuses arm64e
#
# Output: <name>-unsigned.ipa in this folder. It is UNSIGNED: sign it with your Apple ID
# (Sideloadly / AltStore / SideStore) or any signing service before installing.

set -uo pipefail
cd "$(dirname "$0")" || exit 1

CONFIG="${CONFIG:-Release}"
ARCH_WANT="${ARCHS:-arm64e}"

if ! command -v xcodebuild >/dev/null 2>&1; then
  echo "ERROR: xcodebuild not found. You need macOS + Xcode,"
  echo "       or use .github/workflows/build-ipa.yml (GitHub Actions) / codemagic.yaml."
  exit 1
fi

if [ "${DEMO:-0}" = "1" ]; then
  PROJ="demo/Demo.xcodeproj"
  TARGET="Demo"
else
  PROJ="Terminus.xcodeproj"
  TARGET="Terminus"
fi

[ -d "$PROJ" ] || { echo "ERROR: project not found: $PROJ"; exit 1; }

SDK_VER="$(xcrun --sdk iphoneos --show-sdk-version 2>/dev/null || echo "")"
PROJ_DEPLOY="$(/usr/bin/grep -m1 'IPHONEOS_DEPLOYMENT_TARGET' "$PROJ/project.pbxproj" 2>/dev/null \
              | /usr/bin/sed -E 's/.*= *([0-9][0-9.]*);.*/\1/')"
[ -n "$PROJ_DEPLOY" ] || PROJ_DEPLOY="15.0"

DEPLOY="$PROJ_DEPLOY"
if [ -n "$SDK_VER" ]; then
  if ! /usr/bin/awk -v p="$PROJ_DEPLOY" -v s="$SDK_VER" 'BEGIN{exit !(p+0 <= s+0)}'; then
    echo "WARNING: project targets iOS $PROJ_DEPLOY but this Xcode only has SDK $SDK_VER."
    echo "         Lowering the build deployment target to $SDK_VER (the exploit offsets are"
    echo "         runtime data, they do not depend on the SDK version)."
    DEPLOY="$SDK_VER"
  fi
else
  SDK_VER="unknown"
fi

echo "== Xcode:        $(xcodebuild -version 2>/dev/null | /usr/bin/head -1)"
echo "== iPhoneOS SDK: $SDK_VER"
echo "== project:      $PROJ   target: $TARGET   deploy: $DEPLOY   config: $CONFIG"

OUT="build"
rm -rf "$OUT" "${TARGET}-unsigned.ipa"
mkdir -p "$OUT"

build_with_arch() {
  local arch="$1"
  echo "== xcodebuild (ARCHS=$arch)"
  xcodebuild \
    -project "$PROJ" \
    -target "$TARGET" \
    -configuration "$CONFIG" \
    -sdk iphoneos \
    SYMROOT="$PWD/$OUT/dd/Build/Products" \
    OBJROOT="$PWD/$OUT/dd/Build/Intermediates" \
    CODE_SIGNING_ALLOWED=NO \
    CODE_SIGNING_REQUIRED=NO \
    CODE_SIGN_IDENTITY="" \
    CODE_SIGN_ENTITLEMENTS="" \
    PROVISIONING_PROFILE_SPECIFIER="" \
    IPHONEOS_DEPLOYMENT_TARGET="$DEPLOY" \
    ARCHS="$arch" \
    ONLY_ACTIVE_ARCH=NO \
    build
}

if ! build_with_arch "$ARCH_WANT"; then
  if [ "$ARCH_WANT" != "arm64" ]; then
    echo "== retry with ARCHS=arm64"
    build_with_arch "arm64" || { echo "BUILD FAILED — see the log above."; exit 1; }
  else
    echo "BUILD FAILED — see the log above."
    exit 1
  fi
fi

APPDIR="$OUT/dd/Build/Products/${CONFIG}-iphoneos"
APP="$(/usr/bin/find "$APPDIR" -maxdepth 1 -name '*.app' -print -quit 2>/dev/null || true)"

if [ -z "${APP:-}" ] || [ ! -d "$APP" ]; then
  echo "Build produced no .app in $APPDIR"
  exit 1
fi

echo "== app: $APP"
/usr/bin/file "$APP/$(/usr/bin/basename "$APP" .app)" | /usr/bin/sed 's/^/   /'

rm -rf "$OUT/Payload"
mkdir -p "$OUT/Payload"
/usr/bin/ditto "$APP" "$OUT/Payload/$(/usr/bin/basename "$APP")"

( cd "$OUT" && /usr/bin/zip -qry "../${TARGET}-unsigned.ipa" Payload )

echo
echo "OK -> $(pwd)/${TARGET}-unsigned.ipa"
echo "Next: sign it with your Apple ID and enable Settings > Privacy & Security > Developer Mode."
