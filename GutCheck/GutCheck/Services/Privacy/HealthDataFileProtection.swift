import Foundation

/// App-owned health files must remain local. Backup exclusion is a system
/// request, not a guarantee about existing backups or external copies.
enum HealthDataFileProtection {
    static func excludeFromBackup(_ url: URL) throws {
        var mutableURL = url
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try mutableURL.setResourceValues(values)
    }

    static func prepareDirectory(_ url: URL) throws {
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true,
            attributes: [.protectionKey: FileProtectionType.completeUnlessOpen])
        try excludeFromBackup(url)
    }

    static func excludeExistingFile(_ url: URL) throws {
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        try excludeFromBackup(url)
    }
}
