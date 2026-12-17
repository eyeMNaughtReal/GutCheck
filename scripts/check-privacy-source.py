#!/usr/bin/env python3
"""Non-destructive source preflight, NOT a compliance or archive validator."""
import pathlib
import plistlib
import re
import sys
from html.parser import HTMLParser
from urllib.parse import urlsplit

ROOT = pathlib.Path(__file__).resolve().parents[1]
APP = ROOT / "GutCheck" / "GutCheck"
DOCS = ROOT / "docs"
errors = []
pending = []

def require(ok, message):
    if not ok:
        errors.append(message)

class SiteLinks(HTMLParser):
    def __init__(self):
        super().__init__()
        self.links = []
        self.active = []
    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        if tag in ("script", "iframe", "form"):
            self.active.append(tag)
        if tag in ("a", "link") and attrs.get("href"):
            self.links.append(attrs["href"])

try:
    with (APP / "PrivacyInfo.xcprivacy").open("rb") as f:
        manifest = plistlib.load(f)
    require(manifest.get("NSPrivacyTracking") is False, "Review tracking declaration")
    require(manifest.get("NSPrivacyTrackingDomains") == [], "Review tracking domains")
    reasons = {row["NSPrivacyAccessedAPIType"]: set(row["NSPrivacyAccessedAPITypeReasons"])
               for row in manifest.get("NSPrivacyAccessedAPITypes", [])}
    require("CA92.1" in reasons.get("NSPrivacyAccessedAPICategoryUserDefaults", set()),
            "Review app preference reason")
    require("C617.1" in reasons.get("NSPrivacyAccessedAPICategoryFileTimestamp", set()),
            "Review app-container file timestamp reason")
    if "NSPrivacyCollectedDataTypes" not in manifest:
        pending.append("Collection declarations unfinished; provider review required")
    else:
        pending.append("Manually review collection declarations against actual release traffic")
    # Check the actual app target's Release settings, not its Debug/test targets.
    project = (ROOT / "GutCheck" / "GutCheck.xcodeproj" / "project.pbxproj").read_text(encoding="utf-8")
    release_blocks = re.findall(
        r'/\* Release \*/\s*=\s*\{\s*isa = XCBuildConfiguration;\s*buildSettings = \{(.*?)\};',
        project, re.DOTALL)
    app_release = [block for block in release_blocks
                   if "INFOPLIST_FILE = GutCheck/Info.plist;" in block]
    require(len(app_release) == 1, "Cannot uniquely identify app Release configuration")
    if len(app_release) == 1:
        require("CODE_SIGN_ENTITLEMENTS = GutCheck/GutCheck.entitlements;" in app_release[0],
                "Release must use the dedicated minimal HealthKit entitlements")
    with (APP / "GutCheck.entitlements").open("rb") as f:
        entitlements = plistlib.load(f)
    require(entitlements == {"com.apple.developer.healthkit": True},
            "Review unexpected or missing Release entitlement declarations")
    pending.append("Verify actual signed archive entitlements and provisioning; source settings alone are insufficient")
    manager = (APP / "Services" / "PrivacyPolicyManager.swift").read_text(encoding="utf-8")
    version = re.search(r'var currentVersion = "([^"]+)"', manager)
    require(version is not None, "Cannot determine policy version")
    if version:
        for file in (DOCS / "privacy.html", ROOT / "GutCheck" / "privacy_policy.txt"):
            require("Version " + version[1] in file.read_text(encoding="utf-8"),
                    "Policy version mismatch: " + str(file.relative_to(ROOT)))
    for name in ("index.html", "privacy.html", "support.html", "terms.html", "methodology.html", "partners.html"):
        file = DOCS / name
        page = SiteLinks()
        page.feed(file.read_text(encoding="utf-8"))
        require(not page.active, "Review active elements: " + name)
        for link in page.links:
            parts = urlsplit(link)
            if not parts.scheme and not parts.netloc and parts.path:
                target = (file.parent / parts.path).resolve()
                require(target.is_relative_to(DOCS.resolve()) and target.is_file(),
                        "Missing or invalid local link: " + name + " -> " + link)
        for required in ("privacy.html", "support.html"):
            require(required in page.links, "Missing " + required + " link in " + name)
except (OSError, ValueError, KeyError, TypeError, plistlib.InvalidFileException) as error:
    errors.append("Could not complete source inspection: " + type(error).__name__)

for item in errors:
    print("FAIL:", item)
for item in pending:
    print("REVIEW:", item)
if errors:
    sys.exit(1)
print("PASS: limited source checks. Not a release approval.")
print("Still required: final name, published HTTPS pages, signed archive privacy report, device/traffic tests and human review.")
