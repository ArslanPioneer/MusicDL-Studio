#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
temp=$(mktemp -d)
trap 'rm -rf "$temp"' EXIT
curl --retry 3 -fsSL https://github.com/beeware/Python-Apple-support/releases/download/3.13-b20/Python-3.13-iOS-support.b20.tar.gz -o "$temp/python.tgz"
echo "817b564fc4cc89be39ae1b165c8e1840efcbbfa3dfdd4e66dc2937319ce229a5  $temp/python.tgz" | shasum -a 256 -c -
tar xzf "$temp/python.tgz" Python.xcframework
python3 -m pip download --only-binary=:all: --no-deps musicdl==2.14.2 pathvalidate==3.3.1 -d "$temp"
bash Scripts/extract.sh "$temp"
