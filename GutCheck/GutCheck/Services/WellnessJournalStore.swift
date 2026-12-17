import Foundation

@MainActor
@Observable final class WellnessJournalStore {
    static let shared = WellnessJournalStore()
    private let storageType = "wellnessJournal"
    private(set) var revision = 0

    func load() throws -> WellnessJournal {
        guard !LocalUserService.shared.isLoading else { throw LocalStorageError.storageFailed }
        return try LocalStorageService.shared.readPrivateData(
            type: storageType, id: LocalUserService.currentProfileId, as: WellnessJournal.self
        ) ?? WellnessJournal()
    }

    func save(_ entry: GeneralSymptomEntry) throws {
        guard entry.date <= Date.now else { throw LocalStorageError.storageFailed }
        try mutate { journal in
            guard journal.upsert(entry) else { throw LocalStorageError.storageFailed }
        }
    }

    func save(_ entry: DailyWellnessEntry) throws {
        guard entry.date <= Date.now else { throw LocalStorageError.storageFailed }
        try mutate { journal in
            guard journal.upsert(entry) else { throw LocalStorageError.storageFailed }
        }
    }

    func deleteSymptom(id: UUID) throws {
        try mutate { $0.symptoms.removeAll { $0.id == id } }
    }

    func deleteCheckIn(id: UUID) throws {
        try mutate { $0.checkIns.removeAll { $0.id == id } }
    }

    // All writes read the latest disk state and finish without suspension on
    // the main actor. An unreadable journal is never replaced with an empty one.
    private func mutate(_ change: (inout WellnessJournal) throws -> Void) throws {
        var journal = try load()
        try change(&journal)
        try LocalStorageService.shared.writePrivateData(journal, type: storageType,
                                                         id: LocalUserService.currentProfileId)
        revision &+= 1
    }

    func didEraseLocalData() {
        revision &+= 1
    }
}
