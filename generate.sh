#!/bin/bash
#
# Downloads the official iOS binaries of VLCKit from VideoLAN, packs them into
# an xcframework without debug symbols, and updates Package.swift with the new
# checksum.
#
# Usage:
#   ./generate.sh
#
# Override the version/build via environment variables, e.g.:
#   TAG_VERSION=3.7.5 BUILD_HASH=a213fd11-6de05adc ./generate.sh
#
# Find available builds at https://download.videolan.org/pub/cocoapods/prod/
set -euo pipefail

TAG_VERSION="${TAG_VERSION:-3.7.5}"
BUILD_HASH="${BUILD_HASH:-a213fd11-6de05adc}"
REPO_URL="${REPO_URL:-https://github.com/sgtvance/vlckit-spm}"
BASE_URL="https://download.videolan.org/pub/cocoapods/prod"

IOS_URL="$BASE_URL/MobileVLCKit-$TAG_VERSION-$BUILD_HASH.tar.xz"

rm -rf .tmp
mkdir .tmp

download() {
    # curl ships with macOS (wget does not); -f fails on HTTP errors instead
    # of saving the error page as the archive
    curl -fsSL --retry 3 -o "$1" "$2"
}

download .tmp/MobileVLCKit.tar.xz "$IOS_URL"
tar -xf .tmp/MobileVLCKit.tar.xz -C .tmp/

IOS_LOCATION=".tmp/MobileVLCKit-binary/MobileVLCKit.xcframework"
SLICES=("$IOS_LOCATION/ios-arm64_x86_64-simulator" "$IOS_LOCATION/ios-arm64_armv7_armv7s")

# Debug symbols are packaged separately below: embedding them quadruples the
# download every package consumer has to make.
xcodebuild -create-xcframework \
    -framework "${SLICES[0]}/MobileVLCKit.framework" \
    -framework "${SLICES[1]}/MobileVLCKit.framework" \
    -output .tmp/VLCKit-all.xcframework

ditto -c -k --sequesterRsrc --keepParent ".tmp/VLCKit-all.xcframework" ".tmp/VLCKit-all.xcframework.zip"

# Collect debug symbols into a companion archive, grouped by slice
mkdir .tmp/VLCKit-all-dSYMs
for slice in "${SLICES[@]}"; do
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
