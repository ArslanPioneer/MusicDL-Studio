#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
wheel="$1/musicdl-2.14.2-py3-none-any.whl"
dep="$1/pathvalidate-3.3.1-py3-none-any.whl"
echo "cc373ca485d03271f0960eeb5ff99102c6008121fd670497e2d87589ac583838  $wheel" | shasum -a 256 -c -
echo "5263baab691f8e1af96092fa5137ee17df5bdfbd6cff1fcac4d6ef4bc2e1735f  $dep" | shasum -a 256 -c -
mkdir -p packages
# Namespace packages avoid importing the desktop clients at startup.
unzip -qo "$wheel" musicdl/__init__.py musicdl/modules/utils/{data,hosts}.py '*/licenses/LICENSE' -d packages
unzip -qo "$dep" 'pathvalidate/*' '*/licenses/LICENSE' -d packages
