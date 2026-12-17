import Foundation

enum MedicationAmount {
    static func parse(_ text: String, locale: Locale = .current) -> Double? {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let separator = locale.decimalSeparator ?? "."
        // No grouping separators; the decimal mark follows the device locale.
        guard separator == "." || !value.contains(".") else { return nil }
        let normalized = value.replacingOccurrences(of: separator, with: ".")
        guard let amount = Double(normalized), amount.isFinite, amount > 0 else { return nil }
        return amount
    }

    static func format(_ amount: Double, locale: Locale = .current) -> String {
        guard amount.isFinite, amount >= 0 else { return "Unknown" }
        let value = Int(exactly: amount).map { String($0) } ?? String(amount)
        return value.replacingOccurrences(of: ".", with: locale.decimalSeparator ?? ".")
    }
}
