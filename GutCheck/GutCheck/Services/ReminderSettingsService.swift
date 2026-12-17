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
            RemindersKitService.shared.isEnabled = false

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
        await retireScheduledReminders()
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
    
    /// Compatibility entry point for callers that still hold old reminder settings.
    /// Never schedule calendar reminders again, or cancel unrelated insight alerts.
    private func scheduleNotifications(for settings: ReminderSettings) async {
        await retireScheduledReminders()
    }

    func retireScheduledReminders() async {
        RemindersKitService.shared.isEnabled = false
        let center = UNUserNotificationCenter.current()
        let legacyIDs: Set<String> = ["breakfastReminder", "lunchReminder", "dinnerReminder",
                                      "symptomReminder", "medicationReminder", "weeklyInsight",
                                      "newInsights", "patternAlert"]
        let pending = await center.pendingNotificationRequests()
        let delivered = await center.deliveredNotifications()
        func isLegacy(_ id: String) -> Bool {
            legacyIDs.contains(id) || id.hasPrefix("symptomReminder_")
        }
        center.removePendingNotificationRequests(withIdentifiers: pending.map(\.identifier).filter(isLegacy))
        center.removeDeliveredNotifications(withIdentifiers: delivered.map(\.request.identifier).filter(isLegacy))
    }
}
