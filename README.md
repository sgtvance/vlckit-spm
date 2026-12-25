# VLCKit SPM

This is a Swift Package Manager compatible version of [VLCKit](https://code.videolan.org/videolan/VLCKit). 
It distributes and bundles VLCKit for iOS as a Swift Package.

VideoLAN has published 3.7.5 for iOS only. For macOS and tvOS, use the exact version 3.7.3 of this package.

### Installation
Add this repo to as a Swift Package dependency to your project
```
https://github.com/sgtvance/vlckit-spm
```

If using this in a swift package, add this repo as a dependency.
```
.package(url: "https://github.com/sgtvance/vlckit-spm/", .upToNextMajor(from: "3.7.5"))
```

### Usage

To get started, import this library: `import VLCKitSPM`

See the [VLCKit documentation](https://videolan.videolan.me/VLCKit/) for more info on integration and usage for VLCKit.

### Building
If you would like to bundle your own VLCKit binaries run the `generate.sh` script.
It downloads the official VideoLAN binaries, packs them into an xcframework,
and updates `Package.swift` with the new checksum. To build a different version, pass
the version and build hash from https://download.videolan.org/pub/cocoapods/prod/:

```
TAG_VERSION=3.7.5 BUILD_HASH=a213fd11-6de05adc ./generate.sh
```

Then upload `.tmp/VLCKit-all.xcframework.zip` as an asset of a GitHub release whose
tag matches `TAG_VERSION`. The script also produces `.tmp/VLCKit-all-dSYMs.zip`
containing the debug symbols for every slice — upload it alongside the framework
if you want crash symbolication available to consumers.
