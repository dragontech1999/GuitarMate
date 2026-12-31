#!/bin/bash
set -euo pipefail

project_dir="$(cd "$(dirname "$0")" && pwd)"
build_dir="$project_dir/build"
mkdir -p "$build_dir"

if [[ ! -f "$project_dir/Resources/Artwork/hero-studio.png" ]]; then
  python3 "$project_dir/Scripts/render_4k_art.py"
fi

stage="$(mktemp -d "$build_dir/.package.XXXXXX")"
trap 'rm -rf "$stage"' EXIT
bundle="$stage/Guitar Mate.app"
mkdir -p "$bundle/Contents/MacOS" "$bundle/Contents/Resources/Artwork"
cp "$project_dir/Resources/Info.plist" "$bundle/Contents/Info.plist"
cp "$project_dir/Resources/Artwork/"*.png "$bundle/Contents/Resources/Artwork/"

export MACOSX_DEPLOYMENT_TARGET=14.0
/usr/bin/xcrun swiftc -swift-version 6 -O -parse-as-library -module-name GuitarMate \
  -module-cache-path "$build_dir/ModuleCache" \
  "$project_dir"/Sources/*.swift -o "$bundle/Contents/MacOS/GuitarMate"

/usr/bin/xcrun swift -module-cache-path "$build_dir/ModuleCache" \
  "$project_dir/Resources/MakeIcon.swift" \
  "$project_dir/Resources/Artwork/icon-1024.png" \
  "$bundle/Contents/Resources/AppIcon.icns" \
  "$project_dir/Resources/Assets.xcassets/AppIcon.appiconset"

asset_out="$stage/AssetCatalog"
mkdir -p "$asset_out"
/usr/bin/xcrun actool "$project_dir/Resources/Assets.xcassets" \
  --compile "$asset_out" \
  --platform macosx \
  --minimum-deployment-target 14.0 \
  --app-icon AppIcon \
  --output-partial-info-plist "$stage/asset-info.plist" \
  --enable-on-demand-resources NO
cp "$asset_out/Assets.car" "$bundle/Contents/Resources/Assets.car"


/usr/bin/codesign --force --sign - "$bundle"
if [[ -e "$build_dir/Guitar Mate.app" ]]; then
  mv "$build_dir/Guitar Mate.app" "$stage/Previous.app"
fi
if ! mv "$bundle" "$build_dir/Guitar Mate.app"; then
  if [[ -e "$stage/Previous.app" ]]; then
    mv "$stage/Previous.app" "$build_dir/Guitar Mate.app"
  fi
  exit 1
fi
echo "$build_dir/Guitar Mate.app"
