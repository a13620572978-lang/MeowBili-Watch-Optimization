#!/usr/bin/env bash
set -euo pipefail
if [[ $# -ne 2 ]]; then
  echo "Usage: $0 /path/to/patched/Darock-Bili /absolute/output.ipa" >&2
  exit 2
fi
repo="$(cd "$1" && pwd)"
output="$(cd "$(dirname "$2")" && pwd)/$(basename "$2")"
[[ "$output" == *.ipa ]] || { echo 'Output must end in .ipa' >&2; exit 2; }
command -v xcodebuild >/dev/null || { echo 'macOS with Xcode and iOS/watchOS SDKs required.' >&2; exit 2; }
[[ -f "$repo/DarockBili.xcodeproj/project.pbxproj" ]] || exit 2
[[ ! -e "$output" ]] || { echo 'Output already exists; choose a new filename.' >&2; exit 2; }
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
xcodebuild -project "$repo/DarockBili.xcodeproj" -scheme MeowBili -configuration Release \
  -destination 'generic/platform=iOS' -derivedDataPath "$work/DerivedData" \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" COMPILER_INDEX_STORE_ENABLE=NO build
app="$work/DerivedData/Build/Products/Release-iphoneos/MeowBili.app"
[[ -d "$app" ]] || { echo 'iOS app missing from build products.' >&2; exit 1; }
companion="$(find "$app/Watch" -maxdepth 1 -name '*.app' -type d -print -quit 2>/dev/null || true)"
[[ -n "$companion" ]] || { echo 'Embedded watchOS app missing; refusing to package.' >&2; exit 1; }
mkdir "$work/Payload"
ditto "$app" "$work/Payload/MeowBili.app"
(cd "$work" && zip -qry "$output" Payload)
unzip -tq "$output"
echo "Unsigned IPA: $output"
