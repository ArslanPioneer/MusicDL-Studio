#!/bin/bash
set -eo pipefail
cd "$PROJECT_DIR"
source Python.xcframework/build/utils.sh
export EXPANDED_CODE_SIGN_IDENTITY="${EXPANDED_CODE_SIGN_IDENTITY:--}"
install_python Python.xcframework
dest="$CODESIGNING_FOLDER_PATH/python/lib/python3.13/site-packages"
mkdir -p "$dest"
rsync -a --delete --exclude '__pycache__' packages/ "$dest/"
cp Python/studio_core.py "$dest/"
