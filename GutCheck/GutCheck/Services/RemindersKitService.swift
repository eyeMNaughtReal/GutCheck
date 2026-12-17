//
//  RemindersKitService.swift
//  GutCheck
//
//  Bridges GutCheck reminder settings to the native Apple Reminders app
//  via Apple's EventKit framework (EKReminder / EKEventStore).
//
//  Design notes:
//  - This is a completely optional, opt-in feature that supplements the existing
//    UNUserNotificationCenter local-notification system; it does not replace it.
//  - All EventKit operations run on the main actor so state is always UI-safe.
//  - A dedicated "GutCheck" Reminders list is created (or reused) so user-created
//    lists stay uncluttered.
//  - On each sync the existing GutCheck reminders are deleted and recreated, which
//    keeps things simple and avoids stale entries when settings change.
//

import EventKit
import Foundation

@MainActor
@Observable final class RemindersKitService {

    // MARK: - Singleton

    static let shared = RemindersKitService()

    // MARK: - Published State

    /// Whether the user has opted in to Apple Reminders sync.
    var isEnabled: Bool {
        didSet { UserDefaults.standard.set(isEnabled, forKey: Keys.isEnabled) }
    }

    /// Current EventKit authorization status, kept in sync with the system.
    var authorizationStatus: EKAuthorizationStatus = .notDetermined

    // MARK: - Private

    private let store = EKEventStore()
    private let gutCheckListName = "GutCheck"
    private let ownershipMarker = URL(string: "gutcheck://managed-reminder")!
    private var isSyncing = false

    private enum Keys {
        static let isEnabled = "remindersKit_isEnabled"
        static let listID = "remindersKit_managedListID"
    }

    // MARK: - Init

    private init() {
        self.isEnabled = UserDefaults.standard.bool(forKey: Keys.isEnabled)
        self.authorizationStatus = EKEventStore.authorizationStatus(for: .reminder)
    }

    // MARK: - Authorization

    /// Computed: does the app currently hold full Reminders access?
    var isAuthorized: Bool {
        authorizationStatus == .fullAccess
    }

    /// Refreshes the cached authorization status from the system.
    func refreshAuthorizationStatus() {
        authorizationStatus = EKEventStore.authorizationStatus(for: .reminder)
    }

    /// Requests Reminders access from the user.
    /// Returns `true` if access was granted.
    func requestAccess() async -> Bool {
        do {
            let granted = try await store.requestFullAccessToReminders()
            refreshAuthorizationStatus()
            return granted
        } catch {
            #if DEBUG
            #endif
            refreshAuthorizationStatus()
            return false
        }
    }

    // MARK: - Sync

    /// Creates (or recreates) Apple Reminders from the user's current ReminderSettings.
    /// Exits if the user isn't authorized or has opted out.
    func syncReminders(from settings: ReminderSettings) async {
        refreshAuthorizationStatus()
        guard isEnabled, isAuthorized, !isSyncing, !LocalUserService.shared.isLoading else { return }
        isSyncing = true
        defer { isSyncing = false }

        do {
            let calendar = try getOrCreateGutCheckCalendar()
            let existing = await fetchReminders(matching: store.predicateForReminders(in: [calendar]))
            guard isEnabled, !LocalUserService.shared.isLoading else { return }
            for reminder in existing where reminder.url == ownershipMarker {
                try store.remove(reminder, commit: false)
            }

            // Meal reminders — each fires 15 min after the user's typical meal time
            let mealReminders: [(enabled: Bool, time: Date, title: String)] = [
                (settings.breakfastReminderEnabled, settings.breakfastReminderTime, "Log your breakfast 🍳"),
                (settings.lunchReminderEnabled,     settings.lunchReminderTime,     "Log your lunch 🥗"),
                (settings.dinnerReminderEnabled,    settings.dinnerReminderTime,     "Log your dinner 🍽️")
            ]
            for meal in mealReminders where meal.enabled {
                let fireTime = Calendar.current.date(byAdding: .minute, value: 15, to: meal.time) ?? meal.time
                try addReminder(
                    title: meal.title,
                    notes: "Open GutCheck to log what you ate.",
                    time: fireTime,
                    recurrence: .daily,
                    calendar: calendar
                )
            }

            if settings.symptomReminderEnabled {
                try addReminder(
                    title: "Log your symptoms 📋",
                    notes: "Open GutCheck to record how you're feeling.",
                    time: settings.symptomReminderTime,
                    recurrence: .daily,
                    calendar: calendar
                )
            }

            if settings.weeklyInsightEnabled {
                try addReminder(
                    title: "Check your weekly GutCheck insights 📊",
                    notes: "Open GutCheck to review your weekly health trends.",
                    time: settings.weeklyInsightTime,
                    recurrence: .weekly,
                    calendar: calendar
                )
            }

            try store.commit()
            #if DEBUG
            #endif
        } catch {
            #if DEBUG
            #endif
        }
    }

    /// Removes only marked reminders in the identified app-managed list.
    /// Called when the user disables the feature.
    func removeAllGutCheckReminders() async {
        refreshAuthorizationStatus()
        guard isAuthorized, !isSyncing else { return }
        isSyncing = true
        defer { isSyncing = false }
        do {
            guard let id = UserDefaults.standard.string(forKey: Keys.listID),
                  let calendar = store.calendar(withIdentifier: id), calendar.allowsContentModifications else {
                return
            }
            try await removeExistingGutCheckReminders(in: calendar)
            try store.commit()
            #if DEBUG
            #endif
        } catch {
            #if DEBUG
            #endif
        }
    }

    // MARK: - Private Helpers

    private func getOrCreateGutCheckCalendar() throws -> EKCalendar {
        if let id = UserDefaults.standard.string(forKey: Keys.listID),
           let existing = store.calendar(withIdentifier: id), existing.allowsContentModifications {
            return existing
        }
        // A matching list title does not establish app ownership. Do not adopt
        // or delete a legacy list or a user's own list by name.
        let cal = EKCalendar(for: .reminder, eventStore: store)
        cal.title = gutCheckListName
        cal.source = store.defaultCalendarForNewReminders()?.source
        try store.saveCalendar(cal, commit: true)
        UserDefaults.standard.set(cal.calendarIdentifier, forKey: Keys.listID)
        return cal
    }

    private func removeExistingGutCheckReminders(in calendar: EKCalendar) async throws {
        let predicate = store.predicateForReminders(in: [calendar])
        let reminders = await fetchReminders(matching: predicate)
        for reminder in reminders where reminder.url == ownershipMarker {
            try store.remove(reminder, commit: false)
        }
    }

    /// Bridges EKEventStore's callback-based fetchReminders to async/await.
    ///
    /// This previously blocked on a DispatchSemaphore. Because the whole service is
    /// `@MainActor`, that stalled the main thread until EventKit called back — and it
    /// also mutated a captured `var` from EventKit's arbitrary callback queue. The
    /// continuation suspends instead of blocking, and hands the array back as a value.
    private func fetchReminders(matching predicate: NSPredicate) async -> [EKReminder] {
        await withCheckedContinuation { continuation in
            store.fetchReminders(matching: predicate) { reminders in
                continuation.resume(returning: reminders ?? [])
            }
        }
    }

    private func addReminder(
        title: String,
        notes: String,
        time: Date,
        recurrence: EKRecurrenceFrequency,
        calendar: EKCalendar
    ) throws {
        let reminder = EKReminder(eventStore: store)
        reminder.title = title
        reminder.notes = notes
        reminder.url = ownershipMarker
        reminder.calendar = calendar

        // EKReminder.dueDateComponents requires at minimum year, month, and day in
        // addition to hour/minute — otherwise EventKit throws NSInvalidArgumentException.
        // We use today's date as the anchor; the recurrence rule handles repeating.
        let cal = Calendar.current
        let timeComponents = cal.dateComponents([.hour, .minute], from: time)
        var components = cal.dateComponents([.year, .month, .day], from: Date.now)
        components.hour = timeComponents.hour
        components.minute = timeComponents.minute
        components.second = 0
        reminder.dueDateComponents = components

        // Recurrence rule
        let rule = EKRecurrenceRule(
            recurrenceWith: recurrence,
            interval: 1,
            end: nil
        )
        reminder.addRecurrenceRule(rule)

        try store.save(reminder, commit: false)
    }
}
