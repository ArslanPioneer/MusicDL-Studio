#!/bin/bash
set -euo pipefail
archive="${1:-out/Studio.xcarchive}"
output="${2:-out}"
mkdir -p "$output"
output=$(cd "$output" && pwd)
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
app=MusicDLStudio.app
source_app="$archive/Products/Applications/$app"
version=$(plutil -extract CFBundleShortVersionString raw "$source_app/Info.plist")
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
ipa="MusicDL-Studio-iOS-v${version}-unsigned.ipa"
mkdir "$stage/Payload"
ditto --norsrc "$source_app" "$stage/Payload/$app"
(
  cd "$stage"
  zip -qry "$ipa" Payload
  unzip -tq "$ipa"
  unzip -q "$ipa" -d check
  bundle="check/Payload/$app"
  executable="$bundle/$(plutil -extract CFBundleExecutable raw "$bundle/Info.plist")"
  test -x "$executable"
  test "$(plutil -extract DTPlatformName raw "$bundle/Info.plist")" = iphoneos
  test "$(lipo -archs "$executable")" = arm64
  test ! -e "$bundle/embedded.mobileprovision"
  test ! -e "$bundle/_CodeSignature"
  test -x "$bundle/Frameworks/Python.framework/Python"
  test ! -d "$bundle/python/lib/python3.13/test"
  packages="$bundle/python/lib/python3.13/site-packages"
  for module in studio_core.py musicdl/modules/utils/{hosts,data}.py pathvalidate/__init__.py; do
    test -s "$packages/$module"
  done
  cmp "$executable" "Payload/$app/$(basename "$executable")"
  echo "Verified $ipa: iPhoneOS arm64, executable intact"
  mv "$ipa" "$output/"
)
cd "$output"
shasum -a 256 "$ipa" | tee "$ipa.sha256"
