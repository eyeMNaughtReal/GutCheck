//
//  HealthKitSyncManager.swift
//  GutCheck
//
//  Manages automatic HealthKit data sync on app launch.
//  Skips the fetch if data was pulled within the last 15 minutes,
//  and skips the update if none of the tracked metrics have changed.
//

import Foundation
import HealthKit

@MainActor
@Observable class HealthKitSyncManager {
    static let shared = HealthKitSyncManager()

    var latestHealthData: UserHealthData?
    private var generation = UUID()

    private let syncInterval: TimeInterval = 15 * 60 // 15 minutes
    private let authorizedKey   = "healthKitEverAuthorized"
    private let lastSyncKey     = "lastHealthKitSyncTimestamp"

    private static let legacySnapshotKeys = [
        "hkSnap_weight", "hkSnap_height", "hkSnap_systolic",
        "hkSnap_diastolic", "hkSnap_glucose", "hkSnap_heartRate", "hkSnap_digest"
    ]

    private init() {
        purgeLegacySnapshotIfNeeded()
    }

    /// Clears any plaintext health values written by earlier builds.
    private func purgeLegacySnapshotIfNeeded() {
        let defaults = UserDefaults.standard
        for key in Self.legacySnapshotKeys where defaults.object(forKey: key) != nil {
            defaults.removeObject(forKey: key)
        }
    }

    // Call this after the user successfully grants HealthKit authorization.
    func markAuthorized() {
        UserDefaults.standard.set(true, forKey: authorizedKey)
    }

    // Runs on every app-foreground event; skips quickly if not needed.
    func syncIfNeeded() async {
        guard UserDefaults.standard.bool(forKey: authorizedKey) else { return }
        guard UserDefaults.standard.bool(forKey: "healthKitSyncEnabled") else {
            return
        }
        guard HKHealthStore.isHealthDataAvailable() else { return }

        let now = Date.now.timeIntervalSince1970
        let lastSync = UserDefaults.standard.double(forKey: lastSyncKey)

        guard now - lastSync >= syncInterval else {
            return
        }

        let requestedGeneration = generation
        guard let data = await HealthKitManager.shared.fetchUserHealthData(),
              requestedGeneration == generation,
              UserDefaults.standard.bool(forKey: authorizedKey),
              UserDefaults.standard.bool(forKey: "healthKitSyncEnabled"),
              !LocalUserService.shared.isLoading else {
            return
        }

        // Always update the timestamp so we don't hammer HealthKit on failures
        UserDefaults.standard.set(now, forKey: lastSyncKey)

        latestHealthData = data
    }

    func clearLocalSnapshot() {
        generation = UUID()
        latestHealthData = nil
        purgeLegacySnapshotIfNeeded()
        UserDefaults.standard.removeObject(forKey: lastSyncKey)
        UserDefaults.standard.removeObject(forKey: authorizedKey)
        UserDefaults.standard.set(false, forKey: "healthKitSyncEnabled")
        UserDefaults.standard.set(false, forKey: "healthKitWriteMeals")
    }
}
