#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
export MACOSX_DEPLOYMENT_TARGET=13.0
version=0.1.0-beta.1
name=PointDrop-macOS-$version-universal.dmg
mkdir -p out
temp=$(mktemp -d)
trap 'rm -rf "$temp"' EXIT
stage="$temp/Volume"
app="$stage/Point Drop.app"
icons="$temp/PointDrop.iconset"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$icons"
flags=(-swift-version 5 -import-objc-header Sources/Bridge.h -lz)
xcrun swiftc -D TESTING "${flags[@]}" Sources/*.swift tests/Tests.swift -o "$temp/tests"
"$temp/tests"
for arch in arm64 x86_64; do
    xcrun swiftc -O -target "$arch-apple-macosx13.0" "${flags[@]}" Sources/*.swift -o "$temp/$arch"
done
binary="$app/Contents/MacOS/PointDrop"
lipo -create "$temp/arm64" "$temp/x86_64" -output "$binary"
lipo -verify_arch arm64 x86_64 "$binary"
cp packaging/Info.plist "$app/Contents/"
plutil -lint "$app/Contents/Info.plist"
for n in 16 32 128 256 512; do
    sips -z "$n" "$n" packaging/Icon.png --out "$icons/icon_${n}x${n}.png" >/dev/null
    sips -z "$((2*n))" "$((2*n))" packaging/Icon.png --out "$icons/icon_${n}x${n}@2x.png" >/dev/null
done
iconutil -c icns "$icons" -o "$app/Contents/Resources/PointDrop.icns"
cp LICENSE "$app/Contents/Resources/LICENSE.txt"
identity=${DEVELOPER_ID:--}
stamp=(--timestamp=none)
if [[ "$identity" != "-" ]]; then
    [[ "$identity" == "Developer ID Application: "* ]]
    stamp=(--timestamp)
fi
codesign --force --options runtime "${stamp[@]}" --entitlements packaging/Entitlements.plist --sign "$identity" "$app"
codesign --verify --strict --verbose=2 "$app"
if [[ "${CI:-}" == true ]]; then
    "$binary" &
    pid=$!
    sleep 5
    kill -0 "$pid"
    kill -TERM "$pid"
    wait "$pid" || [[ $? == 143 ]]
fi
ln -s /Applications "$stage/Applications"
hdiutil create -quiet -volname 'Point Drop' -srcfolder "$stage" -fs HFS+ -format UDZO "$temp/$name"
if [[ "$identity" != "-" ]]; then
    codesign --timestamp --sign "$identity" "$temp/$name"
    xcrun notarytool submit "$temp/$name" --keychain-profile "${NOTARY_PROFILE:?Missing keychain profile}" --wait
    xcrun stapler staple "$temp/$name"
    xcrun stapler validate "$temp/$name"
fi
hdiutil verify "$temp/$name"
cp "$temp/$name" out/
cd out
printf 'Source commit: %s\nArchitectures: arm64 x86_64\n' "$(git rev-parse HEAD)" > BUILDINFO.txt
shasum -a 256 "$name" BUILDINFO.txt > SHA256SUMS.txt
shasum -a 256 -c SHA256SUMS.txt
