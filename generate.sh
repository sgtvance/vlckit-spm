#!/bin/bash
#
# Downloads the official VLCKit binaries from VideoLAN, merges them into a
# single xcframework, zips it, and updates Package.swift with the new checksum.
#
# Usage:
#   ./generate.sh
#
# Override the version/build via environment variables, e.g.:
#   TAG_VERSION=3.7.3 BUILD_HASH=319ed2c0-79128878 ./generate.sh
#
# Find available builds at https://download.videolan.org/pub/cocoapods/prod/
set -euo pipefail

TAG_VERSION="${TAG_VERSION:-3.7.3}"
BUILD_HASH="${BUILD_HASH:-319ed2c0-79128878}"
REPO_URL="${REPO_URL:-https://github.com/sgtvance/vlckit-spm}"
BASE_URL="https://download.videolan.org/pub/cocoapods/prod"

IOS_URL="$BASE_URL/MobileVLCKit-$TAG_VERSION-$BUILD_HASH.tar.xz"
MACOS_URL="$BASE_URL/VLCKit-$TAG_VERSION-$BUILD_HASH.tar.xz"
TVOS_URL="$BASE_URL/TVVLCKit-$TAG_VERSION-$BUILD_HASH.tar.xz"

rm -rf .tmp
mkdir .tmp

download() {
    # curl ships with macOS (wget does not); -f fails on HTTP errors instead
    # of saving the error page as the archive
    curl -fsSL --retry 3 -o "$1" "$2"
}

download .tmp/MobileVLCKit.tar.xz "$IOS_URL" &
download .tmp/VLCKit.tar.xz "$MACOS_URL" &
download .tmp/TVVLCKit.tar.xz "$TVOS_URL" &
wait

tar -xf .tmp/MobileVLCKit.tar.xz -C .tmp/
tar -xf .tmp/VLCKit.tar.xz -C .tmp/
tar -xf .tmp/TVVLCKit.tar.xz -C .tmp/

IOS_LOCATION=".tmp/MobileVLCKit-binary/MobileVLCKit.xcframework"
TVOS_LOCATION=".tmp/TVVLCKit-binary/TVVLCKit.xcframework"
MACOS_LOCATION=".tmp/VLCKit - binary package/VLCKit.xcframework"

# Merge into one xcframework. Debug symbols are packaged separately below —
# embedding them quadruples the download every package consumer has to make.
xcodebuild -create-xcframework \
    -framework "$MACOS_LOCATION/macos-arm64_x86_64/VLCKit.framework" \
    -framework "$TVOS_LOCATION/tvos-arm64_x86_64-simulator/TVVLCKit.framework" \
    -framework "$TVOS_LOCATION/tvos-arm64/TVVLCKit.framework" \
    -framework "$IOS_LOCATION/ios-arm64_i386_x86_64-simulator/MobileVLCKit.framework" \
    -framework "$IOS_LOCATION/ios-arm64_armv7_armv7s/MobileVLCKit.framework" \
    -output .tmp/VLCKit-all.xcframework

ditto -c -k --sequesterRsrc --keepParent ".tmp/VLCKit-all.xcframework" ".tmp/VLCKit-all.xcframework.zip"

# Collect debug symbols into a companion archive, grouped by slice
mkdir .tmp/VLCKit-all-dSYMs
for slice in "$MACOS_LOCATION/macos-arm64_x86_64" \
             "$TVOS_LOCATION/tvos-arm64_x86_64-simulator" \
             "$TVOS_LOCATION/tvos-arm64" \
             "$IOS_LOCATION/ios-arm64_i386_x86_64-simulator" \
             "$IOS_LOCATION/ios-arm64_armv7_armv7s"; do
    cp -R "$slice/dSYMs" ".tmp/VLCKit-all-dSYMs/$(basename "$slice")"
done
ditto -c -k --sequesterRsrc --keepParent ".tmp/VLCKit-all-dSYMs" ".tmp/VLCKit-all-dSYMs.zip"

# Update package file (shasum ships with macOS; sha256sum does not)
PACKAGE_HASH=$(shasum -a 256 ".tmp/VLCKit-all.xcframework.zip" | awk '{ print $1 }')
PACKAGE_STRING="Target.binaryTarget(name: \"VLCKit-all\", url: \"$REPO_URL/releases/download/$TAG_VERSION/VLCKit-all.xcframework.zip\", checksum: \"$PACKAGE_HASH\")"
echo "Changing package definition for xcframework with hash $PACKAGE_HASH"
sed -i '' -e "s|let vlcBinary.*|let vlcBinary = $PACKAGE_STRING|" Package.swift

cp -f .tmp/MobileVLCKit-binary/COPYING.txt ./LICENSE

echo ""
echo "Done. Upload .tmp/VLCKit-all.xcframework.zip (and optionally"
echo ".tmp/VLCKit-all-dSYMs.zip for crash symbolication) as assets of the"
echo "'$TAG_VERSION' release on $REPO_URL, then tag and push."
