#!/usr/bin/env bash
#
# Build this OS's release package on this machine and upload it to the GitHub
# release. Run it once on a Mac and once on a Windows PC (Git Bash).
#
#   scripts/package.sh                    build into dist/ only (build check)
#   scripts/package.sh --upload vX.Y.Z    build, then upload to release vX.Y.Z
#   scripts/package.sh --check            list what this machine is missing
#
# The checkout must be the tagged commit. If the release does not exist yet it
# is created as a DRAFT: publish it once every OS has uploaded.
#
#   macOS    dist/<FileName>-<version>-macos-universal.dmg (signed, notarized)
#            needs: create-dmg, a "Developer ID Application" certificate in the
#            keychain, and notarytool credentials stored once with
#              xcrun notarytool store-credentials daylight-notary \
#                --apple-id <Apple ID> --team-id <Team ID>
#            (SIGN_IDENTITY and NOTARY_PROFILE override the defaults)
#   Windows  dist/<FileName>-<version>-windows-x64-setup.exe
#            needs: Inno Setup 6 (ISCC env var overrides the location)
#
# The GitHub Actions build (.github/workflows/release.yml) is the alternative:
# it is started by hand and does the same packaging for both OSes.

set -euo pipefail

die() { echo "error: $*" >&2; exit 1; }
step() { printf '\n==> %s\n' "$*"; }
usage() { grep '^#   scripts/package.sh' "$0" | sed 's/^# *//'; exit 1; }

TAG=
CHECK=
case "${1:-}" in
  --check) [ $# -eq 1 ] || usage; CHECK=yes ;;
  "") [ $# -eq 0 ] || usage ;;
  --upload) [ $# -eq 2 ] || usage; TAG="$2" ;;
  *) usage ;;
esac

cd "$(git rev-parse --show-toplevel)"
# GUI apps start without a locale, which CocoaPods rejects.
export LANG="${LANG:-en_US.UTF-8}"

case "$(uname -s)" in
  Darwin) OS=macos ;;
  MINGW* | MSYS* | CYGWIN*) OS=windows ;;
  *) die "packages are built on macOS or Windows only" ;;
esac

# --- what this machine needs ------------------------------------------------

# One line per item, read by --check and by Daylight Taskbench:
#   [ok|missing|warn] <id> | <command that fixes it>
MISSING=0
item() {
  printf '[%s] %s%s\n' "$1" "$2" "${3:+ | $3}"
  if [ "$1" = missing ]; then MISSING=$((MISSING + 1)); fi
}

# $1 = yes when the package will be uploaded (needs gh).
check_tools() {
  case "$OS" in macos) GH_INSTALL="brew install gh" ;; *) GH_INSTALL="winget install GitHub.cli" ;; esac

  if command -v flutter >/dev/null; then item ok flutter; else item missing flutter; fi
  if [ "$1" = yes ]; then
    if ! command -v gh >/dev/null; then item missing gh "$GH_INSTALL"
    elif ! gh auth status >/dev/null 2>&1; then item missing gh-auth "gh auth login"
    else item ok gh; fi
  fi
  if [ -f tool/readme/check_readme.py ]; then
    # Windows has `python3`/`python` stubs that only open the Store, and a real
    # install may provide only `python` — take the first one that runs.
    PYTHON=
    for candidate in python3 python; do
      if "$candidate" -c '' >/dev/null 2>&1; then PYTHON=$candidate; break; fi
    done
    [ -n "$PYTHON" ] || item warn python
  fi

  if [ "$OS" = macos ]; then
    if xcodebuild -version >/dev/null 2>&1; then item ok xcode
    else item missing xcode "sudo xcode-select -s /Applications/Xcode.app && sudo xcodebuild -license accept"; fi
    if [ -f macos/Podfile ]; then
      if command -v pod >/dev/null; then item ok cocoapods; else item missing cocoapods "brew install cocoapods"; fi
    fi
    if command -v create-dmg >/dev/null; then item ok create-dmg; else item missing create-dmg "brew install create-dmg"; fi
    SIGN_IDENTITY="${SIGN_IDENTITY:-$(security find-identity -v -p codesigning \
      | grep -m1 "Developer ID Application" | sed -E 's/.*"(.*)"/\1/' || true)}"
    if [ -n "$SIGN_IDENTITY" ]; then item ok developer-id; else item missing developer-id; fi
    NOTARY_PROFILE="${NOTARY_PROFILE:-daylight-notary}"
    if xcrun notarytool history --keychain-profile "$NOTARY_PROFILE" >/dev/null 2>&1; then item ok notary
    else item missing notary "xcrun notarytool store-credentials $NOTARY_PROFILE --apple-id <Apple ID> --team-id <Team ID>"; fi
  else
    VSWHERE="/c/Program Files (x86)/Microsoft Visual Studio/Installer/vswhere.exe"
    if [ -f "$VSWHERE" ] && [ -n "$("$VSWHERE" -latest -products '*' \
      -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath)" ]; then
      item ok visual-studio
    else
      item missing visual-studio 'winget install Microsoft.VisualStudio.2022.Community --override "--add Microsoft.VisualStudio.Workload.NativeDesktop --includeRecommended"'
    fi
    if [ -z "${ISCC:-}" ]; then
      # Not cygpath: another one on PATH (Anaconda's) answers /cygdrive/c/...,
      # which this shell cannot open. C:/... works as it is.
      local_app_data="${LOCALAPPDATA:-}"
      for candidate in \
        "/c/Program Files (x86)/Inno Setup 6/ISCC.exe" \
        "/c/Program Files/Inno Setup 6/ISCC.exe" \
        "${local_app_data//\\//}/Programs/Inno Setup 6/ISCC.exe"; do
        [ -f "$candidate" ] && ISCC="$candidate" && break
      done
    fi
    if [ -n "${ISCC:-}" ]; then item ok inno-setup; else item missing inno-setup "winget install JRSoftware.InnoSetup"; fi
  fi
}

if [ -n "$CHECK" ]; then
  check_tools yes
  [ "$MISSING" -eq 0 ] || exit 1
  exit 0
fi

# --- version and names (same rules as the workflow's check job) -----------

VERSION=$(grep -m1 '^version:' pubspec.yaml | tr -d '\r' | sed -E 's/^version:[[:space:]]*([^+[:space:]]+).*/\1/')
[ -n "$VERSION" ] || die "no version in pubspec.yaml"
DISPLAY_NAME=$(grep -m1 '^PRODUCT_NAME' macos/Runner/Configs/AppInfo.xcconfig | tr -d '\r' | sed -E 's/^PRODUCT_NAME[[:space:]]*=[[:space:]]*//')
[ -n "$DISPLAY_NAME" ] || die "no PRODUCT_NAME in AppInfo.xcconfig"
FILE_NAME=$(printf '%s' "$DISPLAY_NAME" | tr -cd '[:alnum:]')
case "$VERSION" in *-*) PRERELEASE=true ;; *) PRERELEASE=false ;; esac

if [ -f lib/app_identity.dart ] && ! grep -qF "displayName = '$DISPLAY_NAME'" lib/app_identity.dart; then
  die "lib/app_identity.dart displayName does not match PRODUCT_NAME \"$DISPLAY_NAME\""
fi

# --- release checks, before the long build ---------------------------------

step "Checking this machine"
check_tools "${TAG:+yes}"
[ "$MISSING" -eq 0 ] || die "$MISSING item(s) missing — see the [missing] lines above"

if [ -n "$TAG" ]; then
  [ "$TAG" = "v$VERSION" ] || die "tag $TAG does not match pubspec.yaml version $VERSION — switch to the tagged commit: git switch --detach $TAG"
  git rev-parse -q --verify "refs/tags/$TAG" >/dev/null || git fetch -q origin "refs/tags/$TAG:refs/tags/$TAG" \
    || die "tag $TAG does not exist"
  [ "$(git rev-parse 'HEAD^{tree}')" = "$(git rev-parse "$TAG^{tree}")" ] \
    || die "the checkout differs from $TAG — switch to it: git switch --detach $TAG"
  [ -z "$(git status --porcelain --untracked-files=no)" ] || die "tracked files have uncommitted changes"
  [ -n "$(git ls-remote --tags origin "refs/tags/$TAG")" ] || die "tag $TAG is not pushed to origin"
fi

PINNED=$(grep -m1 'FLUTTER_VERSION:' .github/workflows/release.yml 2>/dev/null | sed -E 's/.*"(.*)".*/\1/' | tr -d '\r' || true)
ACTUAL=$(flutter --version 2>/dev/null | sed -n -E '1s/^Flutter ([^[:space:]]+).*/\1/p' || true)
if [ -n "$PINNED" ] && [ -n "$ACTUAL" ] && [ "$PINNED" != "$ACTUAL" ]; then
  echo "warning: building with Flutter $ACTUAL; release.yml pins $PINNED" >&2
fi

step "Checking README and translations"
if [ -f tool/readme/check_readme.py ]; then
  if [ -z "${PYTHON:-}" ]; then
    echo "warning: no Python — README check skipped" >&2
  elif [ "$PRERELEASE" = true ]; then
    "$PYTHON" tool/readme/check_readme.py --stage bootstrap
  else
    "$PYTHON" tool/readme/check_readme.py
  fi
fi

flutter pub get
if [ -f l10n.yaml ]; then
  mkdir -p build
  flutter gen-l10n
  if [ -s build/untranslated.json ] && [ "$(tr -d '[:space:]' < build/untranslated.json)" != "{}" ]; then
    cat build/untranslated.json >&2
    die "untranslated messages"
  fi
fi

# --- build and package ------------------------------------------------------

step "Building $DISPLAY_NAME $VERSION for $OS"
flutter build "$OS" --release "--dart-define=APP_VERSION=$VERSION"
mkdir -p dist

if [ "$OS" = macos ]; then
  APP_PATH="build/macos/Build/Products/Release/$DISPLAY_NAME.app"
  [ -d "$APP_PATH" ] || die "$APP_PATH was not built"

  step "Signing with $SIGN_IDENTITY"
  codesign --force --deep --options runtime --timestamp \
    --entitlements macos/Runner/Release.entitlements \
    --sign "$SIGN_IDENTITY" "$APP_PATH"
  codesign --verify --deep --strict "$APP_PATH"

  step "Packaging DMG"
  ASSET="dist/$FILE_NAME-$VERSION-macos-universal.dmg"
  rm -f "$ASSET"
  # create-dmg can exit non-zero over warnings after writing a working DMG.
  create-dmg --volname "$DISPLAY_NAME" --window-size 500 300 --icon-size 100 \
    --app-drop-link 380 120 "$ASSET" "$APP_PATH" || true
  [ -f "$ASSET" ] || die "create-dmg did not produce $ASSET"

  step "Notarizing (this can take several minutes)"
  xcrun notarytool submit "$ASSET" --keychain-profile "$NOTARY_PROFILE" --wait
  # Fails when notarization was rejected: there is no ticket to staple.
  xcrun stapler staple "$ASSET"
else
  BINARY_NAME=$(grep -oE 'set\(BINARY_NAME "[^"]+"\)' windows/CMakeLists.txt | sed -E 's/.*"(.*)".*/\1/' | tr -d '\r')
  [ -n "$BINARY_NAME" ] || die "no BINARY_NAME in windows/CMakeLists.txt"

  step "Packaging installer"
  ASSET="dist/$FILE_NAME-$VERSION-windows-x64-setup.exe"
  rm -f "$ASSET"
  # Keep Git Bash from rewriting ISCC's /D switches into Windows paths.
  MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL='*' "$ISCC" \
    "/DMyAppName=$DISPLAY_NAME" \
    "/DMyFileName=$FILE_NAME" \
    "/DMyAppVersion=$VERSION" \
    "/DMyAppNumericVersion=${VERSION%%-*}" \
    "/DMyAppExeName=$BINARY_NAME.exe" \
    installer/windows/app.iss
  [ -f "$ASSET" ] || die "Inno Setup did not produce $ASSET"
fi

echo "Package: $ASSET"
[ -n "$TAG" ] || exit 0

# --- upload -----------------------------------------------------------------

step "Uploading to release $TAG"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

if ! gh release view "$TAG" >/dev/null 2>&1; then
  REPO=$(gh repo view --json nameWithOwner --jq .nameWithOwner)
  gh api -X POST "repos/$REPO/releases/generate-notes" -f tag_name="$TAG" --jq .body > "$TMP/notes.md"
  if [ -f .github/release-notes-header.md ]; then
    printf '\n\n---\n\n' >> "$TMP/notes.md"
    cat .github/release-notes-header.md >> "$TMP/notes.md"
  fi
  ARGS=(--draft --verify-tag --title "$DISPLAY_NAME $TAG" --notes-file "$TMP/notes.md")
  [ "$PRERELEASE" = true ] && ARGS+=(--prerelease)
  gh release create "$TAG" "${ARGS[@]}"
fi

gh release upload "$TAG" "$ASSET" --clobber

# One SHA256SUMS.txt for all OSes: replace only this package's line.
NAME=$(basename "$ASSET")
if command -v sha256sum >/dev/null; then
  HASH=$(sha256sum "$ASSET" | awk '{print $1}')
else
  HASH=$(shasum -a 256 "$ASSET" | awk '{print $1}')
fi
ASSETS=$(gh release view "$TAG" --json assets --jq '.assets[].name' | tr -d '\r')
: > "$TMP/old"
if printf '%s\n' "$ASSETS" | grep -qx 'SHA256SUMS.txt'; then
  # A failed download must stop here, or the other OS's line would be lost.
  gh release download "$TAG" --pattern SHA256SUMS.txt --dir "$TMP"
  tr -d '\r' < "$TMP/SHA256SUMS.txt" > "$TMP/old"
fi
{
  awk -v name="$NAME" '{ file = $2; sub(/^\*/, "", file) } NF == 2 && file != name' "$TMP/old"
  printf '%s  %s\n' "$HASH" "$NAME"
} | sort -k2 > "$TMP/SHA256SUMS.txt"
gh release upload "$TAG" "$TMP/SHA256SUMS.txt" --clobber

step "Uploaded $NAME"
cat "$TMP/SHA256SUMS.txt"
if [ "$(gh release view "$TAG" --json isDraft --jq .isDraft | tr -d '\r')" = true ]; then
  echo "The release is still a draft. Publish it when every OS has uploaded."
fi
