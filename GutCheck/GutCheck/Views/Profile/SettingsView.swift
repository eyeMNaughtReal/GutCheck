// SettingsView.swift
// GutCheck
//
// GutCheck 2.0 adaptive settings presentation

import SwiftUI

struct SettingsView: View {
    var presentedModally = false
    @Environment(SettingsViewModel.self) var settingsVM
    @Environment(LocalUserService.self) var userService
    @Environment(\.dismiss) private var dismiss
    @AppStorage("lastHealthKitSyncTimestamp") private var lastHealthKitSyncTimestamp: Double = 0
    @State private var showAppleHealth = false
    @State private var showWalkthrough = false
    @State private var healthKitVM = HealthKitViewModel()

    /// Caption for the Apple Health row.
    ///
    /// Driven by authorization rather than by `lastHealthKitSyncTimestamp`.
    /// That timestamp is written only by `HealthKitSyncManager`, so the row used
    /// to read "Not Connected" forever if you granted access and no sync had
    /// run yet — reporting sync history while appearing to report connection.
    ///
    /// The sync time is still shown, but as a detail once connected rather than
    /// as the entire signal.
    private var appleHealthStatusText: String {
        switch healthKitVM.connectionState {
        case .connected:
            guard lastHealthKitSyncTimestamp > 0 else { return "Connected" }
            let date = Date(timeIntervalSince1970: lastHealthKitSyncTimestamp)
            let formatter = RelativeDateTimeFormatter()
            formatter.unitsStyle = .abbreviated
            return "Synced \(formatter.localizedString(for: date, relativeTo: Date.now))"
        case .notSetUp, .connectedNoData, .needsAttention, .unavailable:
            return healthKitVM.connectionState.label
        }
    }

    @Environment(\.colorScheme) private var scheme
    @State private var subscription = SubscriptionManager.shared

    var body: some View {
        @Bindable var settingsVM = settingsVM
        List {
            if subscription.isConfigured {
                Section("Membership") {
                    NavigationLink {
                        SubscriptionSettingsView()
                    } label: {
                        GutCheckSettingsRow(
                            icon: "sparkles", title: "Manage membership",
                            detail: subscription.hasVerifiedSubscription
                                ? "Active subscription" : "Review plans and purchase status"
                        )
                    }
                }
                .listRowBackground(GutCheckBrand.card(scheme))
            }

            Section("Personalization") {
                Picker("Language", selection: $settingsVM.language) {
                    ForEach(AppLanguage.allCases, id: \.self) { option in
                        Text(option.displayName).tag(option)
                    }
                }
                .pickerStyle(.menu)
                Picker("Measurement units", selection: $settingsVM.unitOfMeasure) {
                    ForEach(UnitSystem.allCases, id: \.self) { option in
                        Text(option.displayName).tag(option)
                    }
                }
                .pickerStyle(.menu)
                Picker("Appearance", selection: $settingsVM.colorScheme) {
                    ForEach(AppColorScheme.allCases, id: \.self) { option in
                        Text(option.displayName).tag(option)
                    }
                }
                .pickerStyle(.menu)
            }
            .listRowBackground(GutCheckBrand.card(scheme))

            Section("Health & journal") {
                NavigationLink {
                    DigestiveConditionProfileView()
                } label: {
                    GutCheckSettingsRow(icon: "heart.text.square", title: "Digestive health profile", detail: "Optional condition information")
                }
                NavigationLink {
                    DietaryProfileView()
                } label: {
                    GutCheckSettingsRow(icon: "fork.knife", title: "Dietary restrictions", detail: "Record known restrictions")
                }
                NavigationLink(value: SettingsRoute.medications) {
                    GutCheckSettingsRow(icon: "pills", title: "My medications", detail: "Manage your list")
                }
                Button {
                    showAppleHealth = true
                } label: {
                    GutCheckSettingsRow(icon: "heart", title: "Apple Health", detail: appleHealthStatusText)
                }
                .accessibilityHint("Manage Apple Health permissions and sync")
                NavigationLink(value: SettingsRoute.healthcareExport) {
                    GutCheckSettingsRow(icon: "doc.text", title: "Healthcare reports & export", detail: "Review and share selected journal information")
                }
            }
            .listRowBackground(GutCheckBrand.card(scheme))

            Section("Privacy & data") {
                GutCheckSettingsRow(icon: "iphone", title: "Stored on this device",
                    detail: "Journal records are stored locally. External lookups and shared exports are described in the privacy policy.")
                NavigationLink {
                    ExternalLookupSettingsView()
                } label: {
                    GutCheckSettingsRow(icon: "shield", title: "Online lookup permissions", detail: "Choose which external providers are allowed")
                }
                NavigationLink(value: SettingsRoute.localStorage) {
                    GutCheckSettingsRow(icon: "internaldrive", title: "Local storage", detail: "Review stored records and device storage")
                }
                NavigationLink(value: SettingsRoute.privacyPolicy) {
                    GutCheckSettingsRow(icon: "lock.shield", title: "Privacy policy",
                        detail: "Version " + PrivacyPolicyManager.shared.currentVersion + " · " +
                            (PrivacyPolicyManager.shared.needsPrivacyPolicyUpdate() ? "Review required" : "Current version accepted"))
                }
                NavigationLink(value: SettingsRoute.deleteAccount) {
                    GutCheckSettingsRow(icon: "trash", title: "Delete all data", detail: "Permanent; review before confirming", destructive: true)
                }
            }
            .listRowBackground(GutCheckBrand.card(scheme))

            Section("Help & about") {
                Button { showWalkthrough = true } label: {
                    GutCheckSettingsRow(icon: "book", title: "Explore GutCheck", detail: "Review the walkthrough")
                }
                Button { GutCheckFirstUseTip.resetAll() } label: {
                    GutCheckSettingsRow(icon: "lightbulb", title: "Show contextual tips again")
                }
                NavigationLink {
                    GutCheckMethodologyView()
                } label: {
                    GutCheckSettingsRow(icon: "info.circle", title: "Methodology, sources & terms", detail: "How observations work and how to contact support")
                }
            }
            .listRowBackground(GutCheckBrand.card(scheme))

            #if DEBUG
            Section {
                Toggle(isOn: Bindable(settingsVM).testMealModeEnabled) {
                    GutCheckSettingsRow(icon: "fork.knife.circle", title: "Test Meal Mode")
                }
                Toggle(isOn: Bindable(settingsVM).experimentalAIEnabled) {
                    GutCheckSettingsRow(icon: "brain", title: "Experimental AI Predictions")
                }
                Toggle(isOn: Bindable(settingsVM).showSyncDebugInfo) {
                    GutCheckSettingsRow(icon: "ant.circle", title: "Show Sync/Debug Info")
                }
                NavigationLink(value: SettingsRoute.debugMenu) {
                    GutCheckSettingsRow(icon: "ladybug", title: "Debug Menu")
                }
            } header: {
                Text("Developer testing")
            } footer: {
                Text("Debug build only. Membership simulation is not yet integrated.")
            }
            .listRowBackground(GutCheckBrand.card(scheme))
            #endif

            Section {
                VStack(spacing: 5) {
                    Text("GutCheck").font(.headline)
                    Text("A little better, together.").font(.subheadline)
                    Text("Version " + (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—"))
                        .font(.caption)
                }
                .foregroundStyle(GutCheckBrand.link(scheme))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .accessibilityElement(children: .combine)
            }
            .listRowBackground(Color.clear)
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(GutCheckBrand.background(scheme))
        .tint(GutCheckBrand.link(scheme))
        .navigationTitle("Settings")
        .navigationDestination(for: SettingsRoute.self) { route in
            SettingsRoute.destinationView(for: route)
        }
        .toolbar {
            if presentedModally {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
        .fullScreenCover(isPresented: $showWalkthrough) {
            GutCheckWalkthrough { showWalkthrough = false }
        }
        .sheet(isPresented: $showAppleHealth, onDismiss: {
            Task { await healthKitVM.refreshConnectionState() }
        }) {
            HealthDataIntegrationView()
                .environment(settingsVM)
                .environment(userService)
        }
        .task {
            await healthKitVM.refreshConnectionState()
        }
    }
}

/// One adaptive, readable row treatment for Settings. Native controls retain
/// their own navigation, button and toggle accessibility traits.
private struct GutCheckSettingsRow: View {
    @Environment(\.colorScheme) private var scheme
    let icon: String
    let title: String
    var detail: String? = nil
    var destructive = false

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: icon)
                .font(.body.weight(.medium))
                .foregroundStyle(destructive ? ColorTheme.error : GutCheckBrand.link(scheme))
                .frame(width: 36, height: 36)
                .background(GutCheckBrand.lavender.opacity(0.14), in: RoundedRectangle(cornerRadius: 10))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.body.weight(.medium))
                    .foregroundStyle(destructive ? ColorTheme.error : GutCheckBrand.text(scheme))
                if let detail {
                    Text(detail)
                        .font(.subheadline)
                        .foregroundStyle(ColorTheme.secondaryText)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .frame(minHeight: 44, alignment: .leading)
        .contentShape(Rectangle())
    }
}

struct LanguageSelectionView: View {
    @Environment(SettingsViewModel.self) var settingsVM
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        List {
            ForEach(AppLanguage.allCases, id: \ .self) { lang in
                Button {
                    HapticManager.shared.selection()
                    settingsVM.language = lang
                } label: {
                    HStack {
                        Text(lang.displayName)
                            .typography(Typography.body)
                        Spacer()
                        if lang == settingsVM.language {
                            Image(systemName: "checkmark")
                                .foregroundStyle(Color.accentColor)
                                .accessibleDecorative()
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibleSelectable(
                    label: lang.displayName,
                    isSelected: lang == settingsVM.language
                )
                .accessibilityHint("Tap to select \(lang.displayName)")
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(GutCheckBrand.background(scheme))
        .tint(GutCheckBrand.link(scheme))
        .navigationTitle("Language")
    }
}

struct UnitSelectionView: View {
    @Environment(SettingsViewModel.self) var settingsVM
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        List {
            ForEach(UnitSystem.allCases, id: \ .self) { unit in
                Button {
                    HapticManager.shared.selection()
                    settingsVM.unitOfMeasure = unit
                } label: {
                    HStack {
                        Text(unit.displayName)
                            .typography(Typography.body)
                        Spacer()
                        if unit == settingsVM.unitOfMeasure {
                            Image(systemName: "checkmark")
                                .foregroundStyle(Color.accentColor)
                                .accessibleDecorative()
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibleSelectable(
                    label: unit.displayName,
                    isSelected: unit == settingsVM.unitOfMeasure
                )
                .accessibilityHint("Tap to select \(unit.displayName)")
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(GutCheckBrand.background(scheme))
        .tint(GutCheckBrand.link(scheme))
        .navigationTitle("Units")
    }
}

struct AppearanceSelectionView: View {
    @Environment(SettingsViewModel.self) var settingsVM
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        List {
            ForEach(AppColorScheme.allCases, id: \ .self) { scheme in
                Button {
                    HapticManager.shared.selection()
                    settingsVM.colorScheme = scheme
                } label: {
                    HStack {
                        Text(scheme.displayName)
                            .typography(Typography.body)
                        Spacer()
                        if scheme == settingsVM.colorScheme {
                            Image(systemName: "checkmark")
                                .foregroundStyle(Color.accentColor)
                                .accessibleDecorative()
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibleSelectable(
                    label: scheme.displayName,
                    isSelected: scheme == settingsVM.colorScheme
                )
                .accessibilityHint("Tap to select \(scheme.displayName)")
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(GutCheckBrand.background(scheme))
        .tint(GutCheckBrand.link(scheme))
        .navigationTitle("Appearance")
    }
}
