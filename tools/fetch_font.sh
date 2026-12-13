#!/usr/bin/env bash
# يحمّل خط Cairo (ترخيص OFL) إلى assets/fonts/Cairo.ttf
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p assets/fonts
URL='https://github.com/google/fonts/raw/main/ofl/cairo/Cairo%5Bslnt%2Cwght%5D.ttf'
if [ -f assets/fonts/Cairo.ttf ]; then echo "الخط موجود مسبقاً"; exit 0; fi
if command -v curl >/dev/null; then curl -fL "$URL" -o assets/fonts/Cairo.ttf
else wget -O assets/fonts/Cairo.ttf "$URL"; fi
echo "تم تحميل الخط."
