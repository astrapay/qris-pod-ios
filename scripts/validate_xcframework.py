#!/usr/bin/env python3
"""Validate platform metadata and minimum OS for a built QRIS XCFramework."""
import plistlib
import re
import subprocess
from pathlib import Path

root = Path(__file__).resolve().parent.parent / 'AstraPayQrisSdk.xcframework'
with (root / 'Info.plist').open('rb') as file:
    libraries = plistlib.load(file)['AvailableLibraries']

expected = {'device': {'arm64'}, 'simulator': {'arm64', 'x86_64'}}
seen = set()
for library in libraries:
    if library.get('SupportedPlatform') != 'ios':
        continue
    variant = library.get('SupportedPlatformVariant')
    if variant not in (None, 'simulator'):
        continue
    platform = variant or 'device'
    if platform in seen:
        raise SystemExit(f'Duplicate {platform} slice')
    seen.add(platform)
    architectures = set(library['SupportedArchitectures'])
    if not expected[platform].issubset(architectures):
        raise SystemExit(f'{platform} missing architectures: {expected[platform] - architectures}')
    binary = root / library['LibraryIdentifier'] / library.get('BinaryPath', 'AstraPayQrisSdk.framework/AstraPayQrisSdk')
    framework = binary.parent
    required_resources = {
        'Assets.car', 'ToastView.nib',
        'Inter-Black.ttf', 'Inter-Bold.ttf', 'Inter-ExtraBold.ttf',
        'Inter-ExtraLight.ttf', 'Inter-Light.ttf', 'Inter-Medium.ttf',
        'Inter-Regular.ttf', 'Inter-SemiBold.ttf', 'Inter-Thin.ttf',
        'failedLottie.json', 'inProgressLottie.json', 'loadingLottie.json',
        'loadingSpinnerLottie.json', 'newLoadingLottie.json',
        'scanLottie.json', 'successLottie.json',
    }
    missing = sorted(name for name in required_resources if not (framework / name).exists())
    if missing:
        raise SystemExit(f'{platform} framework missing resources: {missing}')
    with (framework / 'Info.plist').open('rb') as info_file:
        if plistlib.load(info_file).get('CFBundleIdentifier') != 'com.astrapay.AstraPayQrisSdk':
            raise SystemExit(f'{platform} framework has an unexpected bundle identifier')
    for architecture in expected[platform]:
        result = subprocess.check_output(['xcrun', 'vtool', '-arch', architecture, '-show-build', str(binary)], text=True)
        version = re.search(r'^\s*minos\s+(\S+)', result, re.MULTILINE)
        if not version or tuple(map(int, version.group(1).split('.'))) not in ((15, 0), (15, 0, 0)):
            raise SystemExit(f'{platform} {architecture} minimum iOS is not 15.0: {result}')
        links = subprocess.check_output(['xcrun', 'otool', '-arch', architecture, '-L', str(binary)], text=True)
        foreign = [line.strip() for line in links.splitlines()[1:]
                   if '@rpath/' in line and '@rpath/AstraPayQrisSdk.framework/' not in line
                   and '@rpath/libswift' not in line]
        if foreign:
            raise SystemExit(f'{platform} {architecture} has external runtime frameworks: {foreign}')
if seen != set(expected):
    raise SystemExit(f'Missing platform slices: {set(expected) - seen}')
print('Validated iOS 15 slices, architectures, framework resources, identifier, and dynamic links')
