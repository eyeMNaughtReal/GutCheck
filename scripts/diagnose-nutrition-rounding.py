#!/usr/bin/env python3
"""Opt-in diagnostic of current source, NOT full app regression or CI gate.

Uses synthetic inputs and extracts two actual Swift methods into minimal
Foundation-only test types. No network, credentials, app data or SDK required.
Known discrepancies intentionally return 1 until addressed; source refactors
may require updating extraction/stubs. Run from any directory with Swift installed.
"""
import pathlib
import subprocess
import tempfile
import sys

root = pathlib.Path(__file__).resolve().parents[1]
services = root / "GutCheck" / "GutCheck" / "Services"

def extract(path, start, end):
    source = path.read_text(encoding="utf-8")
    if source.count(start) != 1:
        raise ValueError("Expected exactly one source method: " + start)
    offset = source.index(start)
    stop = source.index(end, offset)
    return source[offset:stop].rstrip()

try:
    info = extract(services / "FoodSearchModels.swift",
                   "func nutritionInfo(scaledBy factor: Double = 1) -> NutritionInfo {",
                   "/// Convert to FoodItem for logging meals.")
    scaling = extract(services / "NutritionScaling.swift",
                      "static func scaled(_ nutrition: NutritionInfo, by factor: Double) -> NutritionInfo {",
                      '/// Scales every')
    harness = """
import Foundation
struct NutritionInfo {
    let calories: Int?
    let protein: Double?
    let carbs: Double?
    let fat: Double?
    let fiber: Double?
    let sugar: Double?
    let sodium: Double?
}
enum NutritionScaling {
""" + scaling + """
}
struct FoodSearchResult {
    let calories: Double?
    var protein: Double? = nil
    var carbs: Double? = nil
    var fat: Double? = nil
    var fiber: Double? = nil
    var sugar: Double? = nil
    var sodiumMilligrams: Double? = nil
""" + info + """
}
let fixtures: [(Double, Double, Int)] = [
    (10.9, 2, 22),
    (0.9, 10, 9),
    (26.15, 2.05, 54),
    (400, 0.25, 100),
    (5.75, 0.5, 3),
    (0, 2, 0)
]
var failures = 0
for (base, factor, expected) in fixtures {
    let actual = FoodSearchResult(calories: base).nutritionInfo(scaledBy: factor).calories
    let pass = actual == expected
    if !pass { failures += 1 }
    print("\\(pass ? "PASS" : "FAIL") base=\\(base), factor=\\(factor), expected=\\(expected), actual=\\(String(describing: actual))")
}
let missing = FoodSearchResult(calories: nil).nutritionInfo(scaledBy: 2).calories
if missing != nil { failures += 1 }
print("\\(missing == nil ? "PASS" : "FAIL") missing calories remain unknown")
print("Synthetic source diagnostic: \\(failures) of \\(fixtures.count + 1) cases failed.")
exit(failures == 0 ? 0 : 1)
"""
    with tempfile.TemporaryDirectory(prefix="gutcheck-nutrition-") as temp:
        source = pathlib.Path(temp) / "main.swift"
        executable = pathlib.Path(temp) / "diagnostic"
        source.write_text(harness, encoding="utf-8")
        subprocess.run(["swiftc", "-version"], check=True)
        subprocess.run(["swiftc", "-swift-version", "5", str(source), "-o", str(executable)], check=True)
        result = subprocess.run([str(executable)])
        sys.exit(result.returncode)
except (OSError, ValueError, subprocess.CalledProcessError) as error:
    print("BLOCKED: source extraction or Swift compilation failed:", error, file=sys.stderr)
    sys.exit(2)
