
import SwiftUI
import PhotosUI

// MARK: - Supporting Components

struct ProfileImageView: View {
    let user: User
    @Environment(\.colorScheme) private var scheme
    @Binding var profileImage: UIImage?
    @Binding var showImagePicker: Bool
    @State private var profileImageService = UnifiedProfileImageService(strategy: LocalProfileImageStrategy())
    @State private var isLoadingImage = false
    @State private var showingUploadError = false
    
    var body: some View {
        ZStack(alignment: .bottom) {
            Button(action: { showImagePicker = true }) {
                profileImageContent
            }
            .buttonStyle(PlainButtonStyle())
            .accessibilityLabel("Change profile photo")
            .accessibilityHint("Choose a photo from your device")
            .disabled(profileImageService.isUploading)
            .sheet(isPresented: $showImagePicker) {
                ImagePicker(image: $profileImage)
            }
            .onChange(of: profileImage) { _, newImage in
                if let image = newImage {
                    uploadProfileImage(image)
                }
            }
            .onAppear {
                loadExistingProfileImage()
            }
            
            // Upload progress indicator
            if profileImageService.isUploading {
                VStack(spacing: 8) {
                    ProgressView(value: profileImageService.uploadProgress)
                        .progressViewStyle(CircularProgressViewStyle(tint: GutCheckBrand.link(scheme)))
                        .scaleEffect(0.8)
                    
                    Text("Saving photo…")
                        .typography(Typography.caption)
                        .foregroundStyle(GutCheckBrand.link(scheme))
                }
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(GutCheckBrand.card(scheme).opacity(0.95))
                )
                .offset(y: -20)
            }
            

        }
        .padding(.vertical, 8)
        .alert("Could not save photo", isPresented: $showingUploadError) {
            Button("OK") { }
        } message: {
            Text(profileImageService.errorMessage ?? "Could not save your local profile photo")
        }
    }
    
    @ViewBuilder
    private var profileImageContent: some View {
        ZStack {
            if let image = profileImage {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 110, height: 110)
                    .clipShape(Circle())
                    .overlay { Circle().stroke(GutCheckBrand.link(scheme), lineWidth: 5) }
            } else {
                Circle()
                    .strokeBorder(GutCheckBrand.link(scheme), lineWidth: 5)
                    .frame(width: 110, height: 110)
                    .background(
                        Circle()
                            .fill(GutCheckBrand.card(scheme))
                            .frame(width: 110, height: 110)
                    )
                    .overlay(
                        Group {
                            if isLoadingImage {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: GutCheckBrand.link(scheme)))
                            } else if user.initials.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                Image(systemName: "person.fill")
                                    .font(.system(size: 46))
                                    .foregroundStyle(GutCheckBrand.link(scheme))
                            } else {
                                Text(user.initials)
                                    .font(.system(size: 36, weight: .bold))
                                    .foregroundStyle(GutCheckBrand.link(scheme))
                            }
                        }
                    )
            }
            
            // Camera icon overlay
            if !profileImageService.isUploading {
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        Image(systemName: "camera.fill")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.white)
                            .padding(8)
                            .background(Circle().fill(GutCheckBrand.plum))
                            .offset(x: -8, y: -8)
                    }
                }
                .frame(width: 110, height: 110)
            }
        }
    }
    
    private func loadExistingProfileImage() {
        // Check if user has a local profile image
        if let localStrategy = profileImageService.strategy as? LocalProfileImageStrategy,
           localStrategy.hasLocalProfileImage(for: user.id) {
            let localImagePath = "local://profile_\(user.id).jpg"
            isLoadingImage = true
            
            Task {
                do {
                    let image = try await profileImageService.downloadProfileImage(from: localImagePath)
                    await MainActor.run {
                        self.profileImage = image
                        self.isLoadingImage = false
                    }
                } catch {
                    await MainActor.run {
                        self.isLoadingImage = false
                    }
                }
            }
        }
    }
    
    private func uploadProfileImage(_ image: UIImage) {
        Task {
            do {
                _ = try await profileImageService.uploadProfileImage(image, for: user.id)
                await MainActor.run {
                    // Update the local profile image immediately
                    self.profileImage = image
                }
                
            } catch {
                await MainActor.run {
                    self.showingUploadError = true
                }
            }
        }
    }
}

struct ImagePicker: UIViewControllerRepresentable {
    @Binding var image: UIImage?
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        picker.allowsEditing = true
        return picker
    }
    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let parent: ImagePicker
        init(_ parent: ImagePicker) { self.parent = parent }
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
            if let uiImage = info[.editedImage] as? UIImage ?? info[.originalImage] as? UIImage {
                parent.image = uiImage
            }
            picker.dismiss(animated: true)
        }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            picker.dismiss(animated: true)
        }
    }
}

struct ProfileInfoSection: View {
    let user: User
    @Environment(SettingsViewModel.self) var settingsVM
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        GutCheckWellnessCard {
            Text("Personal details")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12),
                                     count: dynamicTypeSize.isAccessibilitySize ? 1 : 2), spacing: 12) {
                ProfileInfoCard(title: "Gender", value: user.genderString, icon: "person.fill")
                ProfileInfoCard(title: "Age", value: ageString, icon: "calendar")
                ProfileInfoCard(title: "Weight", value: user.formattedWeight(using: settingsVM.unitOfMeasure), icon: "scalemass")
                ProfileInfoCard(title: "Height", value: user.formattedHeight(using: settingsVM.unitOfMeasure), icon: "ruler")
            }
        }
    }

    private var ageString: String {
        if let age = user.age {
            return "\(age) years"
        }
        return "Not set"
    }
}

struct ProfileActionSection: View {
    @Binding var showSettings: Bool

    var body: some View {
        GutCheckWellnessCard {
            Text("Health & preferences")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            NavigationLink {
                DigestiveConditionProfileView()
            } label: {
                ProfileActionRow(icon: "heart.text.square", title: "Digestive health profile")
            }
            .buttonStyle(.plain)
            Divider()
            NavigationLink {
                DietaryProfileView()
            } label: {
                ProfileActionRow(icon: "fork.knife", title: "Dietary restrictions")
            }
            .buttonStyle(.plain)
            Divider()
            NavigationLink {
                MedicationListView()
            } label: {
                ProfileActionRow(icon: "pills", title: "My medications")
            }
            .buttonStyle(.plain)
            Divider()
            Button { showSettings = true } label: {
                ProfileActionRow(icon: "gearshape", title: "Settings")
            }
            .buttonStyle(.plain)
        }
    }
}

struct UserProfileView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @Environment(LocalUserService.self) var userService
    let user: User

    @State private var profileImage: UIImage? = nil
    @State private var showImagePicker = false
    @State private var showSettings = false
    @Environment(SettingsViewModel.self) var settingsVM

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    profileHeaderSection
                    ProfileInfoSection(user: user)
                        .environment(settingsVM)
                    ProfileActionSection(showSettings: $showSettings)
                    GutCheckWellnessCard {
                        Label("Your journal, on this device", systemImage: "lock.shield")
                            .font(.headline)
                        Text("Journal records are stored locally. You choose whether to enable external lookups or share exports.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(GutCheckBrand.inset)
            }
            .background(GutCheckBrand.background(scheme))
            .tint(GutCheckBrand.link(scheme))
            .navigationTitle("Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Close") { dismiss() }
                        .accessibilityHint("Close your profile")
                }
            }
            .sheet(isPresented: $showSettings) {
                NavigationStack {
                    SettingsView(presentedModally: true)
                        .environment(settingsVM)
                        .environment(userService)
                }
            }
        }
    }

    private var profileHeaderSection: some View {
        GutCheckWellnessCard {
            VStack(spacing: 12) {
                ProfileImageView(
                    user: user,
                    profileImage: $profileImage,
                    showImagePicker: $showImagePicker
                )
                Text(user.fullName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Your profile" : user.fullName)
                    .font(.title2.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)
                if !user.email.isEmpty {
                    Text(user.email)
                        .accessibilityLabel("Email address")
                        .accessibilityValue(user.email)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                Text("Your personal digestive health journal")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
        }
    }
}

struct ProfileInfoCard: View {
    let title: String
    let value: String
    let icon: String
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: icon)
                .foregroundStyle(GutCheckBrand.link(scheme))
                .accessibilityHidden(true)
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.body.weight(.semibold))
                .foregroundStyle(GutCheckBrand.text(scheme))
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(GutCheckBrand.lavender.opacity(0.10), in: RoundedRectangle(cornerRadius: 12))
        .accessibilityElement(children: .combine)
    }
}

struct ProfileActionRow: View {
    let icon: String
    let title: String
    var textColor: Color = ColorTheme.primaryText
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.body.weight(.medium))
                .foregroundStyle(GutCheckBrand.link(scheme))
                .frame(width: 36, height: 36)
                .background(GutCheckBrand.lavender.opacity(0.14), in: RoundedRectangle(cornerRadius: 10))
                .accessibilityHidden(true)
            Text(title)
                .font(.body.weight(.medium))
                .foregroundStyle(textColor)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
        }
        .frame(minHeight: 44, alignment: .leading)
        .contentShape(Rectangle())
    }
}

#Preview {
    NavigationStack {
        UserProfileView(user: User(
            id: "1",
            email: "jenny@email.com",
            firstName: "Jenny",
            lastName: "Wilson"
        ))
    }
}
