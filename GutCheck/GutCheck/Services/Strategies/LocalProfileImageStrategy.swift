//
//  LocalProfileImageStrategy.swift
//  GutCheck
//
//  Local file storage strategy using iOS Documents directory
//

import UIKit

class LocalProfileImageStrategy: ProfileImageStrategy {
    weak var delegate: ProfileImageStrategyDelegate?
    
    func uploadProfileImage(_ image: UIImage, for userId: String) async throws -> String {
        await MainActor.run {
            delegate?.strategyDidUpdateProgress(0.0)
        }
        
        let imageData = try ImageCompressionUtility.compress(image, quality: .standard)
        
        await MainActor.run {
            delegate?.strategyDidUpdateProgress(0.3)
        }
        
        guard let documentsDirectory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
            throw NSError(domain: "ProfileImage", code: 2, userInfo: [NSLocalizedDescriptionKey: "Could not access documents directory"])
        }
        
        let profileImagesDirectory = documentsDirectory.appendingPathComponent("ProfileImages")
        try HealthDataFileProtection.prepareDirectory(profileImagesDirectory)
        
        await MainActor.run {
            delegate?.strategyDidUpdateProgress(0.5)
        }
        
        let fileName = "profile_\(userId).jpg"
        let fileURL = profileImagesDirectory.appendingPathComponent(fileName)
        
        try imageData.write(to: fileURL, options: [.atomic, .completeFileProtection])
        try HealthDataFileProtection.excludeFromBackup(fileURL)
        
        let localImagePath = "local://\(fileName)"
        
        await MainActor.run {
            delegate?.strategyDidUpdateProgress(1.0)
            NotificationCenter.default.post(name: .profileImageUpdated, object: nil)
        }
        
        return localImagePath
    }
    
    func downloadProfileImage(from urlString: String) async throws -> UIImage {
        if urlString.hasPrefix("local://") {
            let fileName = String(urlString.dropFirst(8))
            return try loadLocalImage(fileName: fileName)
        }
        
        // Do not contact old remote profile-image hosts or transmit an
        // identifier embedded in a migrated URL.
        throw NSError(domain: "ProfileImage", code: 3, userInfo: [NSLocalizedDescriptionKey: "Only local profile images are supported."])
    }
    
    func deleteProfileImage(for userId: String) async throws {
        let fileName = "profile_\(userId).jpg"
        
        guard let documentsDirectory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
            throw NSError(domain: "ProfileImage", code: 2, userInfo: [NSLocalizedDescriptionKey: "Could not access documents directory"])
        }
        
        let profileImagesDirectory = documentsDirectory.appendingPathComponent("ProfileImages")
        let fileURL = profileImagesDirectory.appendingPathComponent(fileName)
        
        if FileManager.default.fileExists(atPath: fileURL.path) {
            try FileManager.default.removeItem(at: fileURL)
        }
        
        try await removeProfileImageURL(for: userId)
    }
    
    func hasLocalProfileImage(for userId: String) -> Bool {
        guard let documentsDirectory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
            return false
        }
        
        let profileImagesDirectory = documentsDirectory.appendingPathComponent("ProfileImages")
        let fileName = "profile_\(userId).jpg"
        let fileURL = profileImagesDirectory.appendingPathComponent(fileName)
        
        return FileManager.default.fileExists(atPath: fileURL.path)
    }
    
    private func loadLocalImage(fileName: String) throws -> UIImage {
        guard let documentsDirectory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
            throw NSError(domain: "ProfileImage", code: 2, userInfo: [NSLocalizedDescriptionKey: "Could not access documents directory"])
        }
        
        let profileImagesDirectory = documentsDirectory.appendingPathComponent("ProfileImages")
        let fileURL = profileImagesDirectory.appendingPathComponent(fileName)
        
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            throw NSError(domain: "ProfileImage", code: 5, userInfo: [NSLocalizedDescriptionKey: "Profile image file not found"])
        }
        
        guard let imageData = try? Data(contentsOf: fileURL),
              let image = UIImage(data: imageData) else {
            throw NSError(domain: "ProfileImage", code: 6, userInfo: [NSLocalizedDescriptionKey: "Failed to load local image"])
        }
        
        return image
    }
    
    /// Clears the stored path on the local profile once the file is gone, so a
    /// later read doesn't point at something that no longer exists.
    @MainActor
    private func removeProfileImageURL(for userId: String) async throws {
        guard var user = LocalUserService.shared.currentUser, user.id == userId else { return }
        user.profileImageURL = nil
        try await LocalUserService.shared.updateUserProfile(user)
    }
}
