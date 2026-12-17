#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

swiftc -version
cp "$ROOT/scripts/CoreModelSmokeTests.swift" "$TMP/main.swift"
swiftc -swift-version 5 \
  "$ROOT/GutCheck/GutCheck/Models/WellnessJournal.swift" \
  "$ROOT/GutCheck/GutCheck/Models/DigestiveTrendSummary.swift" \
  "$ROOT/GutCheck/GutCheck/Models/HealthcareReport.swift" \
  "$TMP/main.swift" -o "$TMP/core-smoke"
"$TMP/core-smoke"

cp "$ROOT/scripts/LookupConsentSmokeTests.swift" "$TMP/main.swift"
swiftc -swift-version 5 \
  "$ROOT/GutCheck/GutCheck/Services/Privacy/ExternalLookupConsent.swift" \
  "$TMP/main.swift" -o "$TMP/consent-smoke"
"$TMP/consent-smoke"

swiftc -swift-version 5 -D DEBUG \
  "$ROOT/GutCheck/GutCheck/Services/Privacy/ExternalLookupConsent.swift" \
  "$TMP/main.swift" -o "$TMP/consent-debug-smoke"
"$TMP/consent-debug-smoke"
