#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
QRIS_SOURCE_DIR="${QRIS_SOURCE_DIR:-${SCRIPT_DIR}/../qris-sdk-ios}"
PROJECT_PATH="${QRIS_SOURCE_DIR}/AstraPayQrisSdk.xcodeproj"
SCHEME="${QRIS_SCHEME:-AstraPayQrisSdk}"
BUILD_ROOT="${SCRIPT_DIR}/.build"
OUTPUT_PATH="${SCRIPT_DIR}/AstraPayQrisSdk.xcframework"
MIN_IOS_VERSION="15.0"

if [[ ! -d "${PROJECT_PATH}" ]]; then
  echo "QRIS Xcode project not found: ${PROJECT_PATH}" >&2
  echo "Set QRIS_SOURCE_DIR to a checkout of astrapay/qris-sdk-ios." >&2
  exit 1
fi

mkdir -p "${BUILD_ROOT}"
TEMP_DIR="$(mktemp -d "${BUILD_ROOT}/qris-build.XXXXXX")"
trap 'rm -rf "${TEMP_DIR}"' EXIT

archive_platform() {
  local destination="$1"
  local archive_name="$2"
  xcodebuild archive \
    -project "${PROJECT_PATH}" \
    -scheme "${SCHEME}" \
    -destination "${destination}" \
    -archivePath "${TEMP_DIR}/${archive_name}.xcarchive" \
    -derivedDataPath "${TEMP_DIR}/DerivedData-${archive_name}" \
    SKIP_INSTALL=NO \
    BUILD_LIBRARY_FOR_DISTRIBUTION=YES \
    IPHONEOS_DEPLOYMENT_TARGET="${MIN_IOS_VERSION}"
}

archive_platform "generic/platform=iOS" "iOS"
archive_platform "generic/platform=iOS Simulator" "iOS-Simulator"

DEVICE_FRAMEWORK="${TEMP_DIR}/iOS.xcarchive/Products/Library/Frameworks/AstraPayQrisSdk.framework"
SIMULATOR_FRAMEWORK="${TEMP_DIR}/iOS-Simulator.xcarchive/Products/Library/Frameworks/AstraPayQrisSdk.framework"

for framework in "${DEVICE_FRAMEWORK}" "${SIMULATOR_FRAMEWORK}"; do
  if [[ ! -d "${framework}" ]]; then
    echo "Expected framework was not produced: ${framework}" >&2
    exit 1
  fi
  # The distributed SDK must not require consumers to import implementation dependencies.
  if grep -Eq '^import (Alamofire|Factory|Kingfisher|Lottie|RxSwift|SnapKit)$' "${framework}"/Modules/AstraPayQrisSdk.swiftmodule/*.swiftinterface; then
    echo "A Swift interface exposes an SDK implementation dependency." >&2
    exit 1
  fi
done

xcodebuild -create-xcframework \
  -framework "${DEVICE_FRAMEWORK}" \
  -framework "${SIMULATOR_FRAMEWORK}" \
  -output "${TEMP_DIR}/AstraPayQrisSdk.xcframework"

# Replace the tracked artifact only after both archives and packaging succeed.
rm -rf "${OUTPUT_PATH}"
mv "${TEMP_DIR}/AstraPayQrisSdk.xcframework" "${OUTPUT_PATH}"
echo "Created ${OUTPUT_PATH}"
