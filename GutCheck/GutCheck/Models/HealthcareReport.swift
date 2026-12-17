import Foundation

/// Exported fields are deliberately allowlisted. No raw persisted records,
/// profile identifiers, HealthKit UUIDs, tags or legacy risk snapshots leave
/// through this report. Dates and food/medicine names can still identify a person.
struct HealthcareReportRow: Codable, Equatable {
    let date: Date?
    let category: String
    let details: String
    let notes: String?
}

struct HealthcareReport: Codable, Equatable {
    let periodStart: Date
    let periodEnd: Date
    let scope: [String]
    let limitations: [String]
    let rows: [HealthcareReportRow]

    static func csvField(_ value: String) -> String {
        // Quoting alone does not stop spreadsheet formula execution.
        let leading = value.trimmingCharacters(in: .whitespacesAndNewlines).first
        let protected = leading.map { "=+-@".contains($0) } == true ||
            value.hasPrefix("\t") || value.hasPrefix("\r") || value.hasPrefix("\n")
            ? "'" + value : value
        return "\"" + protected.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }

    func csv() -> Data {
        let date = ISO8601DateFormatter()
        var lines = ["Date,Category,Details,Notes"]
        for limitation in limitations {
            lines.append(["", "Report limitation", limitation, ""].map(Self.csvField).joined(separator: ","))
        }
        for row in rows {
            lines.append([row.date.map { date.string(from: $0) } ?? "", row.category,
                row.details, row.notes ?? ""].map(Self.csvField).joined(separator: ","))
        }
        return Data((lines.joined(separator: "\r\n") + "\r\n").utf8)
    }
}

