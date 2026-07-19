# VLCKit SPM

This is a Swift Package Manager compatible version of [VLCKit](https://code.videolan.org/videolan/VLCKit). 
It distributes and bundles VLCKit for iOS, macOS and tvOS as a single Swift Package. 

### Installation
Add this repo to as a Swift Package dependency to your project
```
https://github.com/sgtvance/vlckit-spm
```

If using this in a swift package, add this repo as a dependency.
```
.package(url: "https://github.com/sgtvance/vlckit-spm/", .upToNextMajor(from: "3.7.3"))
```

### Usage

To get started, import this library: `import VLCKitSPM`

See the [VLCKit documentation](https://videolan.videolan.me/VLCKit/) for more info on integration and usage for VLCKit.

### Building
If you would like to bundle your own VLCKit binaries run the `generate.sh` script.
It downloads the official VideoLAN binaries, merges them into a single xcframework,
and updates `Package.swift` with the new checksum. To build a different version, pass
the version and build hash from https://download.videolan.org/pub/cocoapods/prod/:

```
TAG_VERSION=3.7.3 BUILD_HASH=319ed2c0-79128878 ./generate.sh
```

Then upload `.tmp/VLCKit-all.xcframework.zip` as an asset of a GitHub release whose
tag matches `TAG_VERSION`. The script also produces `.tmp/VLCKit-all-dSYMs.zip`
containing the debug symbols for every slice — upload it alongside the framework
if you want crash symbolication available to consumers.
