#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

if ! command -v xcodebuild >/dev/null || ! command -v xcrun >/dev/null; then
  echo "Run this on a Mac with a compatible Xcode installation." >&2
  exit 1
fi
xcodebuild -version
SDK="$(xcrun --sdk iphonesimulator --show-sdk-version)"
if [[ "${SDK%%.*}" -lt 27 ]]; then
  echo "iOS 27 or newer simulator SDK required; installed SDK: $SDK." >&2
  exit 1
fi
if [[ ! -f GutCheck/GutCheck/Secrets.swift ]]; then
  echo "Local Secrets.swift is missing. Configure it as described in README.md; never commit it." >&2
  exit 1
fi
python3 scripts/check-privacy-source.py
bash scripts/test-core-models.sh

if [[ $# -eq 1 ]]; then
  UDID="$1"
else
  echo "Available simulators:"
  xcrun simctl list devices available
  echo "Run: bash scripts/test-ios.sh SIMULATOR_UDID (choose an iOS 27+ iPhone simulator with disposable test data)."
  exit 0
fi
# Do not reset or erase any simulator. Use only a simulator dedicated to testing.
OUT="$(mktemp -d "${TMPDIR:-/tmp}/gutcheck-ios-tests.XXXXXX")"
echo "Test results: $OUT"
# Ad hoc signing lets the simulator host use its local Keychain during tests.
xcodebuild test -project GutCheck/GutCheck.xcodeproj -scheme GutCheck \
  -destination "platform=iOS Simulator,id=$UDID" \
  -only-testing:GutCheckTests -parallel-testing-enabled NO \
  -derivedDataPath "$OUT/DerivedData" -resultBundlePath "$OUT/GutCheckTests.xcresult" \
  CODE_SIGN_IDENTITY=- 2>&1 | tee "$OUT/test.log"
echo "Unit tests passed. Review the manual device and migration checklist next."
