//
//  LocalStorageService.swift
//  GutCheck
//
//  Service for encrypted local storage of private user data.
//  Implements CryptoKit encryption for sensitive information that should
//  never leave the device (private notes, detailed symptoms, personal observations).
//
//  Created by Mark Conley on 8/11/25.
//

import Foundation
import CryptoKit
import Security

/// Service for encrypted local storage of private user data
/// All private data is encrypted with CryptoKit and stored locally on the device
/// This ensures sensitive information never leaves the user's control
class LocalStorageService {
    static let shared = LocalStorageService()

    // MARK: - Keychain Constants

    private static let keychainService = "com.gutcheck.localstorage"
    private static let keychainAccount = "LocalStorageEncryptionKey"

    // MARK: - Private Properties

    /// Encryption key loaded from (or persisted to) the iOS Keychain
    private var encryptionKey: SymmetricKey?
    
    /// File manager for document directory access
    private let fileManager = FileManager.default
    
    /// Document directory path for local storage
    private var documentDirectory: URL {
        fileManager.urls(for: .documentDirectory, in: .userDomainMask).first!
    }
    
    /// Private data directory path
    private var privateDataDirectory: URL {
        documentDirectory.appendingPathComponent("PrivateData", isDirectory: true)
    }
    
    // MARK: - Initialization
    
    private init() {
        // Retry directory/key preparation when a record is accessed, if startup
        // occurred before the device was unlocked.
        if (try? setupPrivateDataDirectory()) != nil { loadOrCreateEncryptionKey() }
    }
    
    // MARK: - Setup Methods
    
    /// Create the private data directory if it doesn't exist
    private func setupPrivateDataDirectory() throws {
        try HealthDataFileProtection.prepareDirectory(privateDataDirectory)
        for file in try fileManager.contentsOfDirectory(at: privateDataDirectory, includingPropertiesForKeys: nil) {
            try HealthDataFileProtection.excludeFromBackup(file)
        }
    }

    private func prepareForAccess() throws {
        try setupPrivateDataDirectory()
        if encryptionKey == nil { loadOrCreateEncryptionKey() }
    }
    
    /// Load the encryption key from the Keychain, or generate and store a new one on first launch.
    /// The key is a random 256-bit value stored with `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`,
    /// which ties it to this device and survives app reinstalls (until the device is wiped).
    private func loadOrCreateEncryptionKey() {
        let query: [String: Any] = [
            kSecClass as String:       kSecClassGenericPassword,
            kSecAttrService as String: LocalStorageService.keychainService,
            kSecAttrAccount as String: LocalStorageService.keychainAccount,
            kSecReturnData as String:  true,
            kSecMatchLimit as String:  kSecMatchLimitOne
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        encryptionKey = nil
        if status == errSecSuccess {
            guard let keyData = result as? Data, keyData.count == 32 else { return }
            encryptionKey = SymmetricKey(data: keyData)
            return
        }
        // A locked or otherwise inaccessible Keychain is not a missing key.
        guard status == errSecItemNotFound else { return }
        // Never create a replacement key over existing encrypted records.
        guard let files = try? fileManager.contentsOfDirectory(at: privateDataDirectory, includingPropertiesForKeys: nil),
              !files.contains(where: { $0.pathExtension == "encrypted" }) else { return }

        // Key not found — generate a fresh random 256-bit key and persist it.
        var newKeyBytes = [UInt8](repeating: 0, count: 32)
        guard SecRandomCopyBytes(kSecRandomDefault, newKeyBytes.count, &newKeyBytes) == errSecSuccess else {
            return
        }
        let newKeyData = Data(newKeyBytes)

        let addQuery: [String: Any] = [
            kSecClass as String:       kSecClassGenericPassword,
            kSecAttrService as String: LocalStorageService.keychainService,
            kSecAttrAccount as String: LocalStorageService.keychainAccount,
            kSecValueData as String:   newKeyData,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        ]
        let addStatus = SecItemAdd(addQuery as CFDictionary, nil)
        guard addStatus == errSecSuccess else { return }
        encryptionKey = SymmetricKey(data: newKeyData)
    }

    /// Delete the Keychain key and generate a fresh one. All previously encrypted
    /// files become permanently unreadable — always call clearAllPrivateData() first.
    private func resetKeychainKey() throws {
        let deleteQuery: [String: Any] = [
            kSecClass as String:       kSecClassGenericPassword,
            kSecAttrService as String: LocalStorageService.keychainService,
            kSecAttrAccount as String: LocalStorageService.keychainAccount
        ]
        encryptionKey = nil
        let status = SecItemDelete(deleteQuery as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw LocalStorageError.storageFailed
        }
        loadOrCreateEncryptionKey()
        guard encryptionKey != nil else { throw LocalStorageError.encryptionKeyUnavailable }
    }
    
    // MARK: - Public Methods
    
    /// Store private data locally with encryption
    /// - Parameters:
    ///   - item: The data item to store
    ///   - type: The type of data for organization
    /// - Throws: Encryption or storage errors
    func storePrivateData<T: Codable>(_ item: T, type: String, id: String) async throws {
        try writePrivateData(item, type: type, id: id)
    }

    // Synchronous access for small, serialized local read-modify-write operations.
    func writePrivateData<T: Codable>(_ item: T, type: String, id: String) throws {
        try prepareForAccess()
        guard let encryptionKey = encryptionKey else {
            throw LocalStorageError.encryptionKeyUnavailable
        }
        
        do {
            // Encode the data
            let data = try JSONEncoder().encode(item)
            #if DEBUG
            #endif

            // Encrypt the data
            let encryptedData = try encrypt(data, using: encryptionKey)
            #if DEBUG
            #endif

            // Create file path
            let fileName = "\(type)_\(id).encrypted"
            let fileURL = privateDataDirectory.appendingPathComponent(fileName)

            // Write encrypted data to file
            try encryptedData.write(to: fileURL, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            try HealthDataFileProtection.excludeFromBackup(fileURL)

            #if DEBUG
            #endif
        } catch let error as LocalStorageError {
            #if DEBUG
            #endif
            throw error
        } catch {
            #if DEBUG
            #endif
            throw LocalStorageError.encryptionFailed
        }
    }
    
    /// Retrieve private data from local encrypted storage
    /// - Parameters:
    ///   - type: The type of data to retrieve
    ///   - id: The unique identifier
    ///   - itemType: The expected data type
    /// - Returns: The decrypted data item
    /// - Throws: Decryption or storage errors
    func retrievePrivateData<T: Codable>(type: String, id: String, as itemType: T.Type) async throws -> T? {
        try readPrivateData(type: type, id: id, as: itemType)
    }

    func readPrivateData<T: Codable>(type: String, id: String, as itemType: T.Type) throws -> T? {
        try prepareForAccess()
        guard let encryptionKey = encryptionKey else {
            throw LocalStorageError.encryptionKeyUnavailable
        }
        
        do {
            // Create file path
            let fileName = "\(type)_\(id).encrypted"
            let fileURL = privateDataDirectory.appendingPathComponent(fileName)
            
            // Check if file exists
            guard fileManager.fileExists(atPath: fileURL.path) else {
                #if DEBUG
                #endif
                return nil
            }

            // Read encrypted data
            let encryptedData = try Data(contentsOf: fileURL)
            #if DEBUG
            #endif

            // Decrypt the data
            let decryptedData = try decrypt(encryptedData, using: encryptionKey)
            #if DEBUG
            #endif

            // Decode the data
            let item = try JSONDecoder().decode(itemType, from: decryptedData)

            #if DEBUG
            #endif
            return item
        } catch let error as LocalStorageError {
            #if DEBUG
            #endif
            throw error
        } catch {
            #if DEBUG
            #endif
            throw LocalStorageError.decryptionFailed
        }
    }
    
    /// Delete private data from local storage
    /// - Parameters:
    ///   - type: The type of data to delete
    ///   - id: The unique identifier
    /// - Throws: File system errors
    func deletePrivateData(type: String, id: String) async throws {
        let fileName = "\(type)_\(id).encrypted"
        let fileURL = privateDataDirectory.appendingPathComponent(fileName)
        
        if fileManager.fileExists(atPath: fileURL.path) {
            try fileManager.removeItem(at: fileURL)
            #if DEBUG
            #endif
        }
    }
    
    /// List all stored private data types
    /// - Returns: Array of data type identifiers
    func listPrivateDataTypes() -> [String] {
        do {
            let files = try fileManager.contentsOfDirectory(at: privateDataDirectory, includingPropertiesForKeys: nil)
            let types = files.compactMap { file -> String? in
                let fileName = file.lastPathComponent
                let components = fileName.components(separatedBy: "_")
                return components.first
            }
            return Array(Set(types)) // Remove duplicates
        } catch {
            #if DEBUG
            #endif
            return []
        }
    }
    
    /// List all private data files for a specific type
    /// - Parameter type: The data type to list files for
    /// - Returns: Array of filenames for the specified type
    func listPrivateDataFiles(for type: String) async throws -> [String] {
        do {
            let files = try fileManager.contentsOfDirectory(at: privateDataDirectory, includingPropertiesForKeys: nil)
            let typeFiles = files.compactMap { file -> String? in
                let fileName = file.lastPathComponent
                if fileName.hasPrefix("\(type)_") && fileName.hasSuffix(".encrypted") {
                    return fileName
                }
                return nil
            }
            #if DEBUG
            #endif
            return typeFiles
        } catch {
            #if DEBUG
            #endif
            return []
        }
    }
    
    /// Clear all private data (used for account deletion)
    func clearAllPrivateData() async throws {
        try setupPrivateDataDirectory()
        let files = try fileManager.contentsOfDirectory(at: privateDataDirectory, includingPropertiesForKeys: nil)
        
        for file in files {
            try fileManager.removeItem(at: file)
        }

        #if DEBUG
        #endif
    }
    
    /// Reset encryption and clear all data (recovery from corruption).
    /// Deletes the Keychain key and all encrypted files, then generates a fresh key.
    func resetEncryptionAndClearData() async throws {
        // Clear all existing encrypted files first — the old key is still
        // available at this point so decryption would still be possible if needed.
        try await clearAllPrivateData()

        // Remove old Keychain key and generate a new random one.
        try resetKeychainKey()

        #if DEBUG
        #endif
    }
    
    // MARK: - Encryption Methods
    
    /// Encrypt data using AES-GCM
    /// - Parameters:
    ///   - data: The data to encrypt
    ///   - key: The encryption key
    /// - Returns: Encrypted data
    /// - Throws: Encryption errors
    private func encrypt(_ data: Data, using key: SymmetricKey) throws -> Data {
        let sealedBox = try AES.GCM.seal(data, using: key)
        guard let combined = sealedBox.combined else { throw LocalStorageError.encryptionFailed }
        return combined
    }
    
    /// Decrypt data using AES-GCM
    /// - Parameters:
    ///   - data: The encrypted data
    ///   - key: The decryption key
    /// - Returns: Decrypted data
    /// - Throws: Decryption errors
    private func decrypt(_ data: Data, using key: SymmetricKey) throws -> Data {
        let sealedBox = try AES.GCM.SealedBox(combined: data)
        return try AES.GCM.open(sealedBox, using: key)
    }
}

// MARK: - Errors

enum LocalStorageError: LocalizedError {
    case encryptionKeyUnavailable
    case encryptionFailed
    case decryptionFailed
    case storageFailed
    case dataNotFound
    
    var errorDescription: String? {
        switch self {
        case .encryptionKeyUnavailable:
            return "Encryption key is not available"
        case .encryptionFailed:
            return "Failed to encrypt data"
        case .decryptionFailed:
            return "Failed to decrypt data"
        case .storageFailed:
            return "Failed to store data locally"
        case .dataNotFound:
            return "Private data not found"
        }
    }
}
