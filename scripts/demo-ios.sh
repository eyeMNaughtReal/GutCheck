#!/bin/bash
# Installs a separate Debug simulator app. Reinstalling preserves the demo journal.
set -euo pipefail
cd "$(dirname "$0")/.."
device="${1:?Usage: bash scripts/demo-ios.sh SIMULATOR_UDID [instance]}"
instance="${2:-sample}"
[[ "$instance" =~ ^[a-zA-Z0-9-]+$ ]] || exit 2
bundle="com.MarkConley.GutCheck.Demo.$instance"
work=$(mktemp -d "${TMPDIR:-/tmp}/gutcheck-demo.XXXXXX")
xcrun simctl bootstatus "$device" -b
echo "Building $bundle"
if ! xcodebuild build -project GutCheck/GutCheck.xcodeproj -scheme GutCheck \
    -configuration Debug -destination "platform=iOS Simulator,id=$device" \
    -derivedDataPath "$work" CODE_SIGN_IDENTITY=- PRODUCT_BUNDLE_IDENTIFIER="$bundle" \
    'INFOPLIST_KEY_CFBundleDisplayName=GutCheck Demo' \
    'SWIFT_ACTIVE_COMPILATION_CONDITIONS=DEBUG GUTCHECK_DEMO' \
    2>&1 | grep -iv 'secret' > "$work/build.log"; then
    grep -E 'error:|BUILD FAILED' "$work/build.log" || true
    exit 1
fi
app="$work/Build/Products/Debug-iphonesimulator/GutCheck.app"
[[ "$(plutil -extract CFBundleIdentifier raw "$app/Info.plist")" == "$bundle" ]] || exit 1
xcrun simctl install "$device" "$app"
xcrun simctl launch "$device" "$bundle"
