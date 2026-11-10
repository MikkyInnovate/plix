#!/bin/sh
# Rebuild every alternate-icon file: SVG layers, 768 px renders (temp), PNG previews and sheets.
set -e
cd "$(dirname "$0")"
python3 build.py
CACHE="$(mktemp -d)"
for v in v1-flat v3-tag; do node render.mjs "$CACHE/$v" 768 ../$v/svg/*-composite.svg; done
cp ../../../03_Brand_Identity/shared/brand/logo/app-icon/android/plix-app-icon-composite.svg "$CACHE/main-composite.svg"
node render.mjs "$CACHE" 768 "$CACHE/main-composite.svg"
python3 sheets.py "$CACHE"
rm -rf "$CACHE"
