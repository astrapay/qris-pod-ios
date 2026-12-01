#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
QRIS_SOURCE_DIR="${QRIS_SOURCE_DIR:-${SCRIPT_DIR}/../qris-sdk-ios}"
WORKSPACE_PATH="${QRIS_SOURCE_DIR}/TuistProject/AstraPayQrisSdk.xcworkspace"
SCHEME="${QRIS_SCHEME:-AstraPayQrisSdk}"
BUILD_ROOT="${SCRIPT_DIR}/.build"
OUTPUT_PATH="${SCRIPT_DIR}/AstraPayQrisSdk.xcframework"
MIN_IOS_VERSION="15.0"
DEBUG_SYMBOLS_DIR="${DEBUG_SYMBOLS_DIR:-${BUILD_ROOT}/dSYMs}"
PACKAGE_CACHE_DIR="${PACKAGE_CACHE_DIR:-${BUILD_ROOT}/SourcePackages}"

if [[ ! -d "${WORKSPACE_PATH}" ]]; then
  echo "Generated QRIS workspace not found: ${WORKSPACE_PATH}" >&2
  echo "Generate the workspace in QRIS_SOURCE_DIR/TuistProject first." >&2
  exit 1
fi

mkdir -p "${BUILD_ROOT}"
TEMP_DIR="$(mktemp -d "${BUILD_ROOT}/qris-build.XXXXXX")"
trap 'rm -rf "${TEMP_DIR}"' EXIT

archive_platform() {
  local destination="$1"
  local archive_name="$2"
  xcodebuild archive \
    -workspace "${WORKSPACE_PATH}" \
    -scheme "${SCHEME}" \
    -destination "${destination}" \
    -archivePath "${TEMP_DIR}/${archive_name}.xcarchive" \
    -derivedDataPath "${TEMP_DIR}/DerivedData-${archive_name}" \
    -clonedSourcePackagesDirPath "${PACKAGE_CACHE_DIR}" \
    -disableAutomaticPackageResolution \
    CODE_SIGNING_ALLOWED=NO \
    DEBUG_INFORMATION_FORMAT=dwarf-with-dsym \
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
  shopt -s nullglob
  interfaces=("${framework}"/Modules/AstraPayQrisSdk.swiftmodule/*.swiftinterface)
  shopt -u nullglob
  if (( ${#interfaces[@]} == 0 )); then
    echo "No Swift module interfaces found in ${framework}" >&2
    exit 1
  fi
  if grep -Eq '^import (Alamofire|Factory|Kingfisher|Lottie|RxSwift|SnapKit)$' "${interfaces[@]}"; then
    echo "A Swift interface exposes an SDK implementation dependency." >&2
    exit 1
  fi
done

DEVICE_DSYM="${TEMP_DIR}/iOS.xcarchive/dSYMs/AstraPayQrisSdk.framework.dSYM"
SIMULATOR_DSYM="${TEMP_DIR}/iOS-Simulator.xcarchive/dSYMs/AstraPayQrisSdk.framework.dSYM"
for dsym in "${DEVICE_DSYM}" "${SIMULATOR_DSYM}"; do
  if [[ ! -d "${dsym}" ]]; then
    echo "Expected debug symbols were not produced: ${dsym}" >&2
    exit 1
  fi
done

xcodebuild -create-xcframework \
  -framework "${DEVICE_FRAMEWORK}" -debug-symbols "${DEVICE_DSYM}" \
  -framework "${SIMULATOR_FRAMEWORK}" -debug-symbols "${SIMULATOR_DSYM}" \
  -output "${TEMP_DIR}/AstraPayQrisSdk.xcframework"

mkdir -p "${DEBUG_SYMBOLS_DIR}/ios" "${DEBUG_SYMBOLS_DIR}/simulator"
cp -R "${DEVICE_DSYM}" "${DEBUG_SYMBOLS_DIR}/ios/"
cp -R "${SIMULATOR_DSYM}" "${DEBUG_SYMBOLS_DIR}/simulator/"

# Replace the tracked artifact only after both archives and packaging succeed.
rm -rf "${OUTPUT_PATH}"
mv "${TEMP_DIR}/AstraPayQrisSdk.xcframework" "${OUTPUT_PATH}"
echo "Created ${OUTPUT_PATH}"
