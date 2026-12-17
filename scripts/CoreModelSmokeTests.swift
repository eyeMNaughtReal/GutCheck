import Foundation

let now = Date(timeIntervalSince1970: 1767268800)
var cal = Calendar(identifier: .gregorian)
cal.timeZone = TimeZone(secondsFromGMT: 0)!
let prev = now.addingTimeInterval(-86400)
let event = GeneralSymptomEntry(date: prev, kind: .nausea, severity: 5, notes: "")
let journal = WellnessJournal(symptoms: [event, event], checkIns: [
    DailyWellnessEntry(date: prev, discomfort: 9, notes: ""),
    DailyWellnessEntry(date: prev.addingTimeInterval(1), discomfort: 0, notes: ""),
    DailyWellnessEntry(date: now, discomfort: 4, notes: ""),
    DailyWellnessEntry(date: now.addingTimeInterval(1), discomfort: 10, notes: "")
])
let s = DigestiveTrendSummary.calculate(journal: journal, through: now, days: 7, calendar: cal)
precondition(s.checkInCount == 2 && s.zeroDays == 1 && s.meanDiscomfort == 2 && s.symptoms.first?.count == 1)
precondition(DigestiveTrendSummary.calculate(journal: WellnessJournal(), through: now, days: 7, calendar: cal).meanDiscomfort == nil)
precondition(HealthcareReport.csvField("=1+1") == "\"'=1+1\"")
precondition(HealthcareReport.csvField("  @SUM(A1)") == "\"'  @SUM(A1)\"")
precondition(HealthcareReport.csvField("a,\"b\"") == "\"a,\"\"b\"\"\"")
let report = HealthcareReport(periodStart: prev, periodEnd: now, scope: ["Meals"], limitations: ["Missing entries are not zero"], rows: [.init(date: now, category: "Meal", details: "a, b", notes: nil)])
let encoded = try JSONEncoder().encode(report)
let decoded = try JSONDecoder().decode(HealthcareReport.self, from: encoded)
precondition(decoded == report)
let json = String(decoding: encoded, as: UTF8.self)
precondition(!json.contains("\"notes\""))
precondition(String(decoding: report.csv(), as: UTF8.self).contains("\"a, b\""))
print("PASS: daily deduplication, explicit zero, missing ratings, future exclusion, event deduplication, CSV formula protection and quoting, report JSON round-trip and nil note omission")
