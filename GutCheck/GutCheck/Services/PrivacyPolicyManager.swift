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
    var currentVersion = "2.5"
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
        } else {
            userDefaults.removeObject(forKey: "privacyPolicyAcceptedDate")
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
        GutCheck keeps journal records in its on-device database and protects additional private records with encrypted local storage. GutCheck requests exclusion of its health files from device backups and disables CloudKit synchronization. Do not rely on iCloud to recover your journal; existing backups or exported copies may remain. With your permission, Apple Health may provide date of birth, biological sex, height and weight, and receive eligible recorded nutrition and water data. Digestive symptom records stay in GutCheck. Apple Reminders and notifications are optional. Photos can be saved to your Photos library if you choose; Apple services are governed by their own settings and policies. GutCheck does not operate a remote journal account or journal synchronization server.

        3. Optional external lookups
        Online lookup services are disabled by default. In distributed builds, each provider must also be approved for that build before you can enable it. When available, you may separately enable USDA FoodData Central, Open Food Facts and DailyMed in Settings under Privacy & Security, Online lookup permissions. Manual logging does not require a provider. Enabled food services receive search terms, including names recognized from photos or speech; Open Food Facts also receives scanned barcodes when requested. DailyMed receives the medication name you submit and selected public label identifiers. Providers may retain request information such as IP addresses under their own privacy policies. Manual entry remains available without consent. You may disable any provider at any time; this stops new app lookup requests but cannot recall requests already sent or delete provider-held records. Local data deletion resets these choices. Opening an external website link is separate from app lookup consent. Avoid personal details in search terms.

        4. Sharing and deletion
        Healthcare reports are generated locally and require device-owner authentication. You choose the data categories, dates, format and whether to include private notes. Reports omit direct profile identifiers but may still contain identifying dates, names or health details. Once shared, a recipient or other service may retain a copy. Delete All Data removes records held by GutCheck; it cannot erase copies previously exported, backups, or information held by Apple Health or other services. You can revoke system permissions at any time.

        5. Your choices and contact
        Review your records, export selected information, or delete the local journal in Settings. Local records are kept until you edit or delete them or remove the app, subject to existing backups and external copies. For privacy requests or questions about information held by the developer, contact gutcheckapp@protonmail.com. Support email is used to handle your request; do not send medical records, journal exports or credentials. Applicable privacy rights may include access, correction, deletion, withdrawal of consent and appeal. The published policy should be reviewed whenever features or data handling change.

        6. Planned advertising
        Advertising is not enabled in this development build. Any future sponsored cards in the Free plan will be clearly labeled and will not use health or journal information for advertising or targeting. Plus is intended to be ad-free. Review this policy again before advertising is activated.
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
