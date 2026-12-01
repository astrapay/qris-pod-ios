# AstraPay QRIS SDK distribution

This repository contains the QRIS XCFramework for CocoaPods and Swift Package Manager. The SDK requires iOS 15 or later.

## Swift Package Manager

Add `https://github.com/astrapay/qris-pod-ios.git` in Xcode and select a release tag containing `Package.swift` and the matching XCFramework. Add the `AstraPayQrisSdk` product to the application target. Access to the private repository is required.

## Building the XCFramework

Check out `qris-sdk-ios` alongside this repository. Install the Tuist version pinned in `qris-sdk-ios/TuistProject/mise.toml`, then generate the workspace:

```sh
cd ../qris-sdk-ios/TuistProject
mise install
mise exec -- tuist generate --no-open
cd ../../qris-pod-ios
./build_xcframework.sh
```

For another location, set `QRIS_SOURCE_DIR` to the source checkout. The script archives device and simulator frameworks with an iOS 15 deployment target, then replaces the tracked `AstraPayQrisSdk.xcframework` after packaging succeeds. Commit the new framework and package manifest together and publish a new version tag. The existing artifact predates the SPM migration and must be rebuilt before publishing the package.

Before release, verify the binary's minimum OS and test the framework on a physical iOS 15 device and a simulator. Review Swift package resource bundles and the built framework's linked dependencies as part of release validation.

## CD release

The `Build and release QRIS XCFramework` workflow runs manually on a GitHub-hosted `macos-latest` runner. It uses the runner’s selected Xcode and SDK and records the Xcode version in the release metadata. It accepts a full source commit SHA, a new semantic version, and a `publish` flag. The source commit must already be pushed and include the Tuist project and lock file. The repository needs a `QRIS_SOURCE_READ_TOKEN` secret with read access to `astrapay/qris-sdk-ios`; the workflow's GitHub token needs permission to write this repository's branch and tags. Branch protection may require a different release procedure.

With `publish` off (the default), CD builds and validates the framework and uploads it with both dSYMs and release metadata without creating a tag. With `publish` on, the workflow additionally updates the CocoaPods version, commits the binary and metadata, and atomically pushes the commit and new tag after the checks pass. Uploaded artifacts are retained for 90 days; retain the dSYMs longer if needed for the app's support period.

CD validates platform slices, the iOS 15 minimum in the binaries, exposed imports, dynamic framework links, and an app build for device and simulator. It does not run the app: perform device runtime checks, including iOS 15 startup and QRIS flows, before releasing to consumers. CD and CI run the QRIS unit tests on an available iPhone simulator.
