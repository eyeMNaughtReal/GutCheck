import Foundation

enum DigestiveSymptomKind: String, Codable, CaseIterable, Identifiable {
    case abdominalPain = "Abdominal pain"
    case bloating = "Bloating"
    case nausea = "Nausea"
    case reflux = "Heartburn or reflux"
    case fullness = "Early or prolonged fullness"
    case gas = "Gas"
    case vomiting = "Vomiting"
    case urgency = "Urgency"
    case other = "Other"
    var id: String { rawValue }
}

struct GeneralSymptomEntry: Codable, Equatable, Identifiable {
    var id = UUID()
    var date: Date
    var kind: DigestiveSymptomKind
    var severity: Int
    var notes: String

    var isValid: Bool {
        date.timeIntervalSinceReferenceDate.isFinite && (1...10).contains(severity)
    }
}

enum DailyMood: String, Codable, CaseIterable {
    case awful = "Very bad", low = "Bad", neutral = "Okay", good = "Good", great = "Great"

    var face: String {
        switch self {
        case .awful: "😣"
        case .low: "🙁"
        case .neutral: "😐"
        case .good: "🙂"
        case .great: "😊"
        }
    }
}

struct DailyWellnessEntry: Codable, Equatable, Identifiable {
    var id = UUID()
    var date: Date
    var discomfort: Int
    var notes: String
    var mood: DailyMood? = nil

    var isValid: Bool {
        date.timeIntervalSinceReferenceDate.isFinite && (0...10).contains(discomfort)
    }
}

struct WellnessJournal: Codable, Equatable {
    var symptoms: [GeneralSymptomEntry] = []
    var checkIns: [DailyWellnessEntry] = []

    mutating func upsert(_ entry: GeneralSymptomEntry) -> Bool {
        guard entry.isValid else { return false }
        symptoms.removeAll { $0.id == entry.id }
        symptoms.append(entry)
        return true
    }

    mutating func upsert(_ entry: DailyWellnessEntry, calendar: Calendar = .current) -> Bool {
        guard entry.isValid else { return false }
        checkIns.removeAll { $0.id == entry.id || calendar.isDate($0.date, inSameDayAs: entry.date) }
        checkIns.append(entry)
        return true
    }

    func checkIn(on date: Date, calendar: Calendar = .current) -> DailyWellnessEntry? {
        checkIns.filter { calendar.isDate($0.date, inSameDayAs: date) }
            .max { $0.date < $1.date }
    }
}
