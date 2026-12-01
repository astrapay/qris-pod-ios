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

Stable releases are initiated from the `qris-sdk-ios` CD workflow on `master`. Enter the new semantic version there; the workflow sends the source commit and version to this repository's `Build and release QRIS XCFramework` workflow, which publishes to `master` after validation. Pushes to `daily/ap-spm` build and publish a uniquely versioned prerelease to `daily/apri` for CD testing. These test versions use the `0.0.0-test.<run>.<attempt>` format and do not update the production branch.

Use the same `QRIS_SOURCE_READ_TOKEN` value in both repositories. Its fine-grained token needs `Contents: read` on `astrapay/qris-sdk-ios` and `Contents: write` on `astrapay/qris-pod-ios` (the latter is required to send the release dispatch). The `qris-pod-ios` workflow token needs permission to write this repository's release branch and tags. The dispatch workflow must be merged to this repository's default branch (`master`) before it can receive release events. Branch protection may require a different release procedure.

The source-triggered workflow builds and validates the framework, uploads it with both dSYMs and release metadata, updates the CocoaPods version, commits the binary and metadata, and atomically pushes the commit and new tag after checks pass. A manual run from this repository is validation-only and uploads an artifact without publishing a tag. Uploaded artifacts are retained for 90 days; retain the dSYMs longer if needed for the app's support period.

CD validates platform slices, the iOS 15 minimum in the binaries, exposed imports, dynamic framework links, and an app build for device and simulator. It does not run the app: perform device runtime checks, including iOS 15 startup and QRIS flows, before releasing to consumers. CD and CI run the QRIS unit tests on an available iPhone simulator.
