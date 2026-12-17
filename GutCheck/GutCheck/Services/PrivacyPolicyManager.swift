//
//  PrivacyPolicyManager.swift
//  GutCheck
//
//  Service for managing privacy policy versions and acceptance tracking
//
//  Created by Mark Conley on 8/18/25.
//

import Foundation

@MainActor
@Observable class PrivacyPolicyManager {
    static let shared = PrivacyPolicyManager()

    // Update to reflect local journals, explicit reference lookups and report controls.
    var currentVersion = "2.1"
    var lastUpdated = "December 17, 2026"
    var isPrivacyPolicyAccepted = false
    var privacyPolicyAcceptedDate: Date?

    private let userDefaults = UserDefaults.standard

    private init() {
        loadPrivacyPolicyStatus()
    }

    // MARK: - Privacy Policy Status

    /// Loads privacy policy acceptance status from UserDefaults
    private func loadPrivacyPolicyStatus() {
        isPrivacyPolicyAccepted = userDefaults.bool(forKey: "privacyPolicyAccepted")
        if let date = userDefaults.object(forKey: "privacyPolicyAcceptedDate") as? Date {
            privacyPolicyAcceptedDate = date
        }
    }

    /// Saves privacy policy acceptance status to UserDefaults
    private func savePrivacyPolicyStatus() {
        userDefaults.set(isPrivacyPolicyAccepted, forKey: "privacyPolicyAccepted")
        if let date = privacyPolicyAcceptedDate {
            userDefaults.set(date, forKey: "privacyPolicyAcceptedDate")
        }
    }

    // MARK: - Privacy Policy Acceptance

    /// Records acceptance of the current policy version.
    ///
    /// Written to the local profile as well as `UserDefaults` so it travels
    /// with the profile and shows up in the healthcare export.
    func acceptPrivacyPolicy() async throws {
        do {
            try await LocalUserService.shared.acceptPrivacyPolicy(version: currentVersion)
            isPrivacyPolicyAccepted = true
            privacyPolicyAcceptedDate = Date.now
            savePrivacyPolicyStatus()
        } catch {
            throw PrivacyPolicyError.updateFailed
        }
    }

    /// Checks whether the user has accepted the version currently shipping.
    func needsPrivacyPolicyUpdate() -> Bool {
        guard let acceptedVersion = LocalUserService.shared.currentUser?.privacyPolicyVersion else {
            return true
        }
        return !isPrivacyPolicyAccepted || acceptedVersion != currentVersion
    }

    /// Forces user to re-accept privacy policy (for updates)
    func forcePrivacyPolicyUpdate() {
        isPrivacyPolicyAccepted = false
        privacyPolicyAcceptedDate = nil
        savePrivacyPolicyStatus()
    }

    // MARK: - Privacy Policy Content

    /// Gets the current privacy policy content
    func getPrivacyPolicyContent() -> String {
        return """
        GutCheck Privacy Policy
        Version \(currentVersion) · \(lastUpdated)

        GutCheck is a local-first digestive-health journal. It does not require a GutCheck account.

        1. Information recorded
        The app can store meals, food ingredients, nutritional values, bowel records, digestive symptoms, daily discomfort ratings, medication lists and dose logs, dietary restrictions, reported conditions, dietary adjustments, and optional profile details. Health information is used to display your history and descriptive observations; it is not used for diagnosis.

        2. Storage and Apple services
        GutCheck keeps journal records in its on-device database and protects additional private records with encrypted local storage. Device protection and backups depend on iOS and your settings; some encrypted records may not restore to a different device because their key is device-bound. With your permission, Apple Health and Apple Reminders may exchange data with their respective services. System search and notifications may display information depending on your settings. GutCheck does not operate a remote journal account or journal synchronization server.

        3. Optional external lookups
        Food and barcode searches can send search terms, recognized food names or barcodes to Open Food Facts or USDA FoodData Central. Optional DailyMed searches send the medication name you submit and the selected public label identifier. These requests are separate from your journal; providers may receive ordinary network information such as IP addresses and apply their own privacy policies. Opening an external link also leaves the app. Avoid including personal information in lookup terms.

        4. Sharing and deletion
        Healthcare reports are generated locally and require device-owner authentication. You choose the data categories, dates, format and whether to include private notes. Reports omit direct profile identifiers but may still contain identifying dates, names or health details. Once shared, a recipient or other service may retain a copy. Delete All Data removes records held by GutCheck; it cannot erase copies previously exported, backups, or information held by Apple Health or other services. You can revoke system permissions at any time.

        5. Your choices and contact
        Review your records, export selected information, or delete the local journal in Settings. Contact: gutcheckapp@protonmail.com. The published policy should be reviewed whenever features or data handling change.
        """
    }
}

// MARK: - Privacy Policy Errors

enum PrivacyPolicyError: LocalizedError {
    case updateFailed

    var errorDescription: String? {
        switch self {
        case .updateFailed:
            return "Failed to update privacy policy acceptance"
        }
    }
}
