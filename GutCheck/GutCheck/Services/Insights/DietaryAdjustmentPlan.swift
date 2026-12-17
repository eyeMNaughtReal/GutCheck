import Foundation

enum AdjustmentPhase: String, Codable, CaseIterable {
    case baseline = "Baseline"
    case observation = "After adjustment"
}

struct AdjustmentCheckIn: Codable, Identifiable, Equatable {
    let day: Date
    var severity: Int
    var id: Date { day }
}

struct AdjustmentSummary: Equatable {
    let recordedDays: Int
    let expectedDays: Int
    let meanSeverity: Double?
}

struct DietaryAdjustmentPlan: Codable, Equatable, Identifiable {
    var id = UUID()
    let description: String
    let startDay: Date
    let observationDays: Int
    let calendarTimeZone: String
    var checkIns: [AdjustmentCheckIn] = []
    var ended = false
    var stoppedAt: Date? = nil
    var observationStartDay: Date? = nil

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: calendarTimeZone) ?? .current
        return calendar
    }
    static let baselineDays = 7

    init(description: String, start: Date, observationDays: Int, timeZone: TimeZone = .current) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        self.description = description
        self.startDay = calendar.startOfDay(for: start)
        self.observationDays = max(1, min(28, observationDays))
        self.calendarTimeZone = timeZone.identifier
    }

    func dayIndex(for date: Date) -> Int {
        calendar.dateComponents([.day], from: startDay, to: calendar.startOfDay(for: date)).day ?? -1
    }

    func isActive(on date: Date) -> Bool {
        guard !ended, dayIndex(for: date) >= 0 else { return false }
        guard let observationStartDay else { return true }
        return dayIndex(for: date) - dayIndex(for: observationStartDay) < observationDays
    }

    func phase(for date: Date) -> AdjustmentPhase? {
        let index = dayIndex(for: date)
        guard index >= 0 else { return nil }
        if index < Self.baselineDays { return .baseline }
        guard let observationStartDay else { return nil }
        let offset = index - dayIndex(for: observationStartDay)
        return (0..<observationDays).contains(offset) ? .observation : nil
    }

    /// The user confirms the change actually started; no automatic transition.
    mutating func beginObservation(on date: Date) {
        guard !ended, observationStartDay == nil, dayIndex(for: date) >= Self.baselineDays else { return }
        observationStartDay = calendar.startOfDay(for: date)
    }

    func severity(for date: Date) -> Int? {
        checkIns.first { dayIndex(for: $0.day) == dayIndex(for: date) }?.severity
    }

    mutating func record(severity: Int, on date: Date) {
        guard !ended, (0...10).contains(severity), phase(for: date) != nil else { return }
        let day = calendar.startOfDay(for: date)
        let calendar = self.calendar
        checkIns.removeAll { calendar.isDate($0.day, inSameDayAs: day) }
        checkIns.append(AdjustmentCheckIn(day: day, severity: severity))
    }

    mutating func stop(on date: Date) {
        ended = true
        stoppedAt = date
    }

    func summary(for phase: AdjustmentPhase, through date: Date) -> AdjustmentSummary {
        let cutoff = min(date, stoppedAt ?? date)
        let elapsed = max(0, dayIndex(for: cutoff) + 1)
        let followUpElapsed = observationStartDay.map {
            max(0, dayIndex(for: cutoff) - dayIndex(for: $0) + 1)
        } ?? 0
        let expected = phase == .baseline ? min(Self.baselineDays, elapsed)
            : min(observationDays, followUpElapsed)
        let valid = checkIns.filter { self.phase(for: $0.day) == phase && dayIndex(for: $0.day) <= dayIndex(for: cutoff) }
        let unique = Dictionary(grouping: valid, by: { dayIndex(for: $0.day) }).compactMap { $0.value.last }
        let average = unique.isEmpty ? nil : Double(unique.map(\.severity).reduce(0, +)) / Double(unique.count)
        return AdjustmentSummary(recordedDays: unique.count, expectedDays: expected, meanSeverity: average)
    }
}
