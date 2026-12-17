//
//  ReminderSettingsService.swift
//  GutCheck
//
//  Service for managing reminder settings and the local notifications they drive.
//

import Foundation
import UserNotifications

@MainActor
@Observable class ReminderSettingsService {
    static let shared = ReminderSettingsService()
    
    var reminderSettings: ReminderSettings?
    var isLoading = false
    var errorMessage: String?
    private var eraseGeneration = UUID()
    
    private let reminderRepository = ReminderSettingsRepository.shared
    
    private init() {}
    
    // MARK: - Public Methods
    
    func loadReminderSettings() async {
        guard !LocalUserService.shared.isLoading else { return }
        let generation = eraseGeneration
        let userId = LocalUserService.currentProfileId
        
        isLoading = true
        errorMessage = nil
        
        do {
            let settings = try await reminderRepository.fetch(forUser: userId)
            guard generation == eraseGeneration, !LocalUserService.shared.isLoading else { return }
            self.reminderSettings = settings
            
            // Sync loaded settings with local storage
            syncToLocalStorage(settings)
            
        } catch {
            #if DEBUG
            #endif
            errorMessage = error.localizedDescription
            
            guard generation == eraseGeneration, !LocalUserService.shared.isLoading else { return }
            // If no settings found, create default settings
            if case RepositoryError.recordNotFound = error {
                await createDefaultSettings()
            }
        }
        
        isLoading = false
    }
    
    func saveReminderSettings(_ settings: ReminderSettings) async {
        guard !LocalUserService.shared.isLoading else { return }
        let generation = eraseGeneration
        let userId = LocalUserService.currentProfileId
        
        isLoading = true
        errorMessage = nil
        
        var updatedSettings = settings
        updatedSettings.createdBy = userId
        updatedSettings.lastUpdated = Date.now
        
        do {
            try await reminderRepository.save(updatedSettings)
            guard generation == eraseGeneration, !LocalUserService.shared.isLoading else { return }
            self.reminderSettings = updatedSettings
            
            // Sync to local storage
            syncToLocalStorage(updatedSettings)

            // Schedule local push notifications
            await scheduleNotifications(for: updatedSettings)

            // Sync to Apple Reminders app (opt-in, no-op if not enabled/authorized)
            guard generation == eraseGeneration, !LocalUserService.shared.isLoading else { return }
            await RemindersKitService.shared.syncReminders(from: updatedSettings)

            #if DEBUG
            #endif
            
        } catch {
            #if DEBUG
            #endif
            errorMessage = error.localizedDescription
        }
        
        isLoading = false
    }
    
    /// Re-schedules notifications using current settings and Focus Filter state.
    /// Called by GutCheckFocusFilter.perform() when a Focus activates or deactivates.
    func rescheduleNotificationsForFocusChange() async {
        guard let settings = reminderSettings else {
            await loadReminderSettings()
            guard let settings = reminderSettings else { return }
            await scheduleNotifications(for: settings)
            return
        }
        await scheduleNotifications(for: settings)
    }

    func updateReminderSettings(update: @escaping (inout ReminderSettings) -> Void) async {
        guard var settings = reminderSettings else {
            await createDefaultSettings()
            return
        }
        
        update(&settings)
        await saveReminderSettings(settings)
    }
    
    /// Clears only this app's notifications and local reminder preferences.
    /// Existing Apple Reminders are external copies and are not erased here.
    func clearLocalStateForErase() {
        eraseGeneration = UUID()
        reminderSettings = nil
        isLoading = false
        errorMessage = nil
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        center.removeAllDeliveredNotifications()
        for key in ["breakfastReminderEnabled", "breakfastReminderTime", "lunchReminderEnabled", "lunchReminderTime", "dinnerReminderEnabled", "dinnerReminderTime", "symptomReminderEnabled", "symptomReminderTime", "medicationReminderEnabled", "medicationReminderTime", "remindMeLaterInterval", "weeklyInsightEnabled", "weeklyInsightTime", "newInsightsEnabled", "patternAlertEnabled"] {
            UserDefaults.standard.removeObject(forKey: key)
        }
        RemindersKitService.shared.isEnabled = false
    }

    // MARK: - Private Methods
    
    private func createDefaultSettings() async {
        let userId = LocalUserService.currentProfileId
        
        let defaultSettings = ReminderSettings(createdBy: userId)
        await saveReminderSettings(defaultSettings)
    }
    
    private func syncToLocalStorage(_ settings: ReminderSettings) {
        // Meal reminders
        UserDefaults.standard.set(settings.breakfastReminderEnabled, forKey: "breakfastReminderEnabled")
        UserDefaults.standard.set(settings.breakfastReminderTime, forKey: "breakfastReminderTime")
        UserDefaults.standard.set(settings.lunchReminderEnabled, forKey: "lunchReminderEnabled")
        UserDefaults.standard.set(settings.lunchReminderTime, forKey: "lunchReminderTime")
        UserDefaults.standard.set(settings.dinnerReminderEnabled, forKey: "dinnerReminderEnabled")
        UserDefaults.standard.set(settings.dinnerReminderTime, forKey: "dinnerReminderTime")
        // Other daily reminders
        UserDefaults.standard.set(settings.symptomReminderEnabled, forKey: "symptomReminderEnabled")
        UserDefaults.standard.set(settings.symptomReminderTime, forKey: "symptomReminderTime")
        UserDefaults.standard.set(settings.medicationReminderEnabled, forKey: "medicationReminderEnabled")
        UserDefaults.standard.set(settings.medicationReminderTime, forKey: "medicationReminderTime")
        UserDefaults.standard.set(settings.remindMeLaterInterval, forKey: "remindMeLaterInterval")
        // Weekly reports
        UserDefaults.standard.set(settings.weeklyInsightEnabled, forKey: "weeklyInsightEnabled")
        UserDefaults.standard.set(settings.weeklyInsightTime, forKey: "weeklyInsightTime")
        // Smart notifications
        UserDefaults.standard.set(settings.newInsightsEnabled, forKey: "newInsightsEnabled")
        UserDefaults.standard.set(settings.patternAlertEnabled, forKey: "patternAlertEnabled")
    }
    
    private func scheduleNotifications(for settings: ReminderSettings) async {
        let generation = eraseGeneration
        guard !LocalUserService.shared.isLoading else { return }
        let center = UNUserNotificationCenter.current()

        // Query the live authorization status directly — the cached value on
        // PermissionManager is populated asynchronously and may still be
        // .notDetermined the first time this runs, causing all scheduling to
        // be silently skipped.
        let authSettings = await center.notificationSettings()
        let isAuthorized = authSettings.authorizationStatus == .authorized
                        || authSettings.authorizationStatus == .provisional
                        || authSettings.authorizationStatus == .ephemeral

        guard isAuthorized, generation == eraseGeneration, !LocalUserService.shared.isLoading else {
            #if DEBUG
            #endif
            // Don't request here - should be handled by proper UI flow
            return
        }
        
        // Remove existing notifications
        center.removeAllPendingNotificationRequests()
        
        // Schedule meal reminders — each fires 15 min after the user's typical meal time
        let mealReminders: [(enabled: Bool, time: Date, identifier: String, title: String)] = [
            (settings.breakfastReminderEnabled, settings.breakfastReminderTime,
             "breakfastReminder", "Time to Log Your Breakfast"),
            (settings.lunchReminderEnabled,     settings.lunchReminderTime,
             "lunchReminder",     "Time to Log Your Lunch"),
            (settings.dinnerReminderEnabled,    settings.dinnerReminderTime,
             "dinnerReminder",    "Time to Log Your Dinner")
        ]

        for meal in mealReminders where meal.enabled && !FocusFilterState.mealRemindersSuppressed {
            let content = UNMutableNotificationContent()
            content.title = meal.title
            content.body  = "Don't forget to track what you ate. Consistent logging leads to better insights."
            content.sound = .default

            // Fire 15 minutes after the stored meal time
            let fireTime = Calendar.current.date(byAdding: .minute, value: 15, to: meal.time) ?? meal.time
            let trigger  = calendarTrigger(for: fireTime)
            let request  = UNNotificationRequest(identifier: meal.identifier, content: content, trigger: trigger)

            do {
                guard generation == eraseGeneration, !LocalUserService.shared.isLoading else { return }
                try await center.add(request)
                if generation != eraseGeneration {
                    center.removePendingNotificationRequests(withIdentifiers: [request.identifier])
                    return
                }
                #if DEBUG
                #endif
            } catch {
                #if DEBUG
                #endif
            }
        }

        // Schedule symptom reminders
        if settings.symptomReminderEnabled && !FocusFilterState.symptomRemindersSuppressed {
            let content = UNMutableNotificationContent()
            content.title = "Symptom Check-In"
            content.body = "How's your gut feeling today? Tap to log your symptoms."
            content.sound = .default

            let trigger = calendarTrigger(for: settings.symptomReminderTime)
            let request = UNNotificationRequest(identifier: "symptomReminder", content: content, trigger: trigger)

            do {
                guard generation == eraseGeneration, !LocalUserService.shared.isLoading else { return }
                try await center.add(request)
                if generation != eraseGeneration {
                    center.removePendingNotificationRequests(withIdentifiers: [request.identifier])
                    return
                }
                #if DEBUG
                #endif
            } catch {
                #if DEBUG
                #endif
            }
        }

        // Schedule medication reminders
        if settings.medicationReminderEnabled && !FocusFilterState.medicationRemindersSuppressed {
            let content = UNMutableNotificationContent()
            content.title = "Medication Reminder"
            content.body = "Time to take your medication. Tap to log your dose."
            content.sound = .default

            let trigger = calendarTrigger(for: settings.medicationReminderTime)
            let request = UNNotificationRequest(identifier: "medicationReminder", content: content, trigger: trigger)

            do {
                guard generation == eraseGeneration, !LocalUserService.shared.isLoading else { return }
                try await center.add(request)
                if generation != eraseGeneration {
                    center.removePendingNotificationRequests(withIdentifiers: [request.identifier])
                    return
                }
                #if DEBUG
                #endif
            } catch {
                #if DEBUG
                #endif
            }
        }

        // Schedule weekly summary reminders
        if settings.weeklyInsightEnabled && !FocusFilterState.weeklyInsightsSuppressed {
            let content = UNMutableNotificationContent()
            content.title = "Your Weekly Gut Health Summary"
            content.body = "Your report for the past 7 days is ready. See your trends and patterns."
            content.sound = .default

            let trigger = calendarTrigger(for: settings.weeklyInsightTime, weekday: 2) // Monday
            let request = UNNotificationRequest(identifier: "weeklyInsight", content: content, trigger: trigger)

            do {
                guard generation == eraseGeneration, !LocalUserService.shared.isLoading else { return }
                try await center.add(request)
                if generation != eraseGeneration {
                    center.removePendingNotificationRequests(withIdentifiers: [request.identifier])
                    return
                }
                #if DEBUG
                #endif
            } catch {
                #if DEBUG
                #endif
            }
        }
    }
    
    private func calendarTrigger(for date: Date, weekday: Int? = nil) -> UNCalendarNotificationTrigger {
        let calendar = Calendar.current
        var dateComponents = calendar.dateComponents([.hour, .minute], from: date)
        if let weekday = weekday {
            dateComponents.weekday = weekday
        }
        return UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
    }
}
