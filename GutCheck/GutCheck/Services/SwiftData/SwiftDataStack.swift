//
//  SwiftDataStack.swift
//  GutCheck
//
//  Owns the app's single SwiftData ModelContainer.
//
//  This replaces the previous Core Data stack and the Firestore hybrid that sat
//  on top of it. Everything the app records now lives in one on-device store —
//  there is no cloud tier, so there is no sync layer, no offline queue and no
//  privacy-based routing between two backends.
//

import Foundation
import SwiftData

@MainActor
@Observable final class SwiftDataStack {
    static let shared = SwiftDataStack()

    /// Every persisted entity in the app. Anything added here must also be added
    /// to `LegacyStoreMigrator` if old Core Data rows need to carry over.
    nonisolated static var schema: Schema {
        Schema([
            StoredMeal.self,
            StoredSymptom.self,
            StoredMedication.self,
            StoredMedicationDose.self,
            StoredReminderSettings.self,
            StoredUserProfile.self,
            StoredDataDeletionRequest.self
        ])
    }

    /// Directory holding the store file. Kept out of the Documents directory so
    /// it is not exposed via file sharing. Exclude app-owned personal health data
    /// from backup; a device restore is not a supported journal recovery path.
    nonisolated static var storeDirectory: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("GutCheck", isDirectory: true)
    }

    nonisolated static var storeURL: URL {
        storeDirectory.appendingPathComponent("GutCheck.store")
    }

    @ObservationIgnored let container: ModelContainer

    /// The main-actor context. Every repository in the app is `@MainActor`, so a
    /// single context keeps object identity consistent and avoids cross-context
    /// merge handling for what is a modestly sized personal dataset.
    var context: ModelContext { container.mainContext }

    private init() {
        do {
            try Self.createStoreDirectoryIfNeeded()
        } catch {
            fatalError("Could not prepare protected journal storage.")
        }

        let configuration = ModelConfiguration(
            schema: Self.schema,
            url: Self.storeURL,
            cloudKitDatabase: .none
        )

        do {
            container = try ModelContainer(for: Self.schema, configurations: configuration)
        } catch {
            // A container that cannot open means the app has nowhere to record
            // anything. Continuing would silently discard every entry the user
            // makes, so fail loudly here rather than corrupting their history.
            fatalError("SwiftData store failed to load: \(error.localizedDescription)")
        }

        do {
            try Self.applyFileProtection()
        } catch {
            fatalError("Could not protect journal storage.")
        }
    }

    /// Test/preview seam: an in-memory container with the same schema.
    nonisolated static func inMemoryContainer() throws -> ModelContainer {
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        return try ModelContainer(for: schema, configurations: configuration)
    }

    // MARK: - Saving

    /// Saves pending changes. SwiftData autosaves, but writes that must be
    /// durable before the next step (deletions, migrations) call this directly.
    func save() throws {
        guard context.hasChanges else { return }
        try context.save()
        try Self.applyFileProtection()
    }

    // MARK: - Store file protection

    /// Creates the store directory, and sets its protection class on every
    /// launch rather than only at creation.
    ///
    /// This is what actually protects the SQLite journal files. They are
    /// created lazily by the first write — after `applyFileProtection()` below
    /// has already run — so they can only be covered by inheriting the
    /// directory's class, not by being stamped individually at startup.
    nonisolated private static func createStoreDirectoryIfNeeded() throws {
        try HealthDataFileProtection.prepareDirectory(storeDirectory)
        try FileManager.default.setAttributes([.protectionKey: FileProtectionType.completeUnlessOpen],
            ofItemAtPath: storeDirectory.path)
        for url in storeFileURLs { try HealthDataFileProtection.excludeExistingFile(url) }
    }

    nonisolated private static func applyFileProtection() throws {
        try HealthDataFileProtection.excludeFromBackup(storeDirectory)
        for url in storeFileURLs where FileManager.default.fileExists(atPath: url.path) {
            try FileManager.default.setAttributes([.protectionKey: FileProtectionType.completeUnlessOpen],
                ofItemAtPath: url.path)
            try HealthDataFileProtection.excludeFromBackup(url)
        }
    }

    /// The store and its SQLite sidecar files.
    ///
    /// SQLite names the write-ahead log and shared-memory file by appending
    /// `-wal` and `-shm` to the full store filename — `GutCheck.store-wal`, not
    /// `GutCheck.store.wal`. `appendingPathExtension` produces the latter, so
    /// using it here silently protected nothing: the paths never existed, the
    /// existence check skipped them, and recent writes stayed readable in a WAL
    /// file with the default protection class.
    nonisolated static var storeFileURLs: [URL] {
        let directory = storeURL.deletingLastPathComponent()
        let name = storeURL.lastPathComponent
        return [
            storeURL,
            directory.appendingPathComponent("\(name)-wal"),
            directory.appendingPathComponent("\(name)-shm")
        ]
    }
}
