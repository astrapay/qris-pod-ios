# AstraPay QRIS SDK distribution

This repository contains the QRIS XCFramework for CocoaPods and Swift Package Manager. The SDK requires iOS 15 or later.

## Swift Package Manager

Add `https://github.com/astrapay/qris-pod-ios.git` in Xcode and select a release tag containing `Package.swift` and the matching XCFramework. Add the `AstraPayQrisSdk` product to the application target. Access to the private repository is required.

## Building the XCFramework

Check out `qris-sdk-ios` alongside this repository, then run:

```sh
./build_xcframework.sh
```

For another location, set `QRIS_SOURCE_DIR` to the source checkout. The script archives device and simulator frameworks with an iOS 15 deployment target, then replaces the tracked `AstraPayQrisSdk.xcframework` after packaging succeeds. Commit the new framework and package manifest together and publish a new version tag. The existing artifact predates the SPM migration and must be rebuilt before publishing the package.

Before release, verify the binary's minimum OS and test the framework on a physical iOS 15 device and a simulator. Review Swift package resource bundles and the built framework's linked dependencies as part of release validation.
