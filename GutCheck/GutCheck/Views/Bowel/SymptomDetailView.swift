import SwiftUI

struct SymptomDetailView: View {
    @State private var viewModel: SymptomDetailViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(AppRouter.self) var router
    @Environment(RefreshManager.self) var refreshManager
    @State private var showingEditSheet = false

    // New initializer that takes a symptom ID
    init(symptomId: String) {
        self._viewModel = State(wrappedValue: SymptomDetailViewModel(symptomId: symptomId))
    }

    // Keep the original initializer for backward compatibility
    init(symptom: Symptom) {
        self._viewModel = State(wrappedValue: SymptomDetailViewModel(entity: symptom))
    }

    var body: some View {
        Group {
            if viewModel.isLoading && viewModel.entity.id.isEmpty {
                loadingView
            } else {
                contentView
            }
        }
        .task {
            if viewModel.symptomId != nil && viewModel.entity.id.isEmpty {
                await viewModel.loadEntity()
            }
        }
        .onChange(of: viewModel.entity) { _, newEntity in
            #if DEBUG
            #endif
        }
        .onChange(of: viewModel.isLoading) { _, isLoading in
            #if DEBUG
            #endif
        }
    }

    // MARK: - Loading View

    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(1.2)
            Text("Loading symptom details...")
                .typography(Typography.subheadline)
                .foregroundStyle(ColorTheme.secondaryText)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(ColorTheme.background)
    }

    // MARK: - Content View

    private var contentView: some View {
        ScrollView {
            VStack(spacing: 16) {
                dateHeaderCard
                symptomDetailsCard
                if hasAdditionalInfo {
                    additionalInfoCard
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 80)
        }
        .background(ColorTheme.background)
        .navigationTitle("Symptom Details")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                trailingToolbarContent
            }
            ToolbarItem(placement: .topBarLeading) {
                leadingToolbarContent
            }
        }
        .alert("Error", isPresented: $viewModel.showingErrorAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(viewModel.errorMessage ?? "An unknown error occurred")
        }
        .confirmationDialog(
            "Are you sure you want to delete this symptom record?",
            isPresented: $viewModel.showingDeleteConfirmation
        ) {
            deleteConfirmationButton
        }
        .onChange(of: viewModel.shouldDismiss) { _, shouldDismiss in
            if shouldDismiss {
                dismiss()
            }
        }
        .sheet(isPresented: $showingEditSheet) {
            SymptomEditView(
                symptom: viewModel.entity,
                onSave: { updatedSymptom in
                    viewModel.updateSymptom(updatedSymptom)
                    Task {
                        _ = await viewModel.saveSymptom()
                    }
                },
                onComplete: {
                    refreshManager.triggerRefresh()
                    showingEditSheet = false
                }
            )
        }
    }

    // MARK: - Date Header Card

    private var dateHeaderCard: some View {
        HStack(spacing: 16) {
            // Calendar day block
            VStack(spacing: 2) {
                Text(viewModel.entity.date.formatted(.dateTime.month(.abbreviated)).uppercased())
                    .typography(Typography.caption)
                    .fontWeight(.bold)
                    .foregroundStyle(ColorTheme.primary)
                    .kerning(0.5)
                Text(viewModel.entity.date.formatted(.dateTime.day()))
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .foregroundStyle(ColorTheme.primaryText)
            }
            .frame(width: 58)
            .padding(.vertical, 10)
            .background(ColorTheme.primary.opacity(0.1))
            .clipShape(.rect(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 4) {
                Text(viewModel.entity.date.formatted(.dateTime.weekday(.wide)))
                    .typography(Typography.headline)
                    .foregroundStyle(ColorTheme.primaryText)
                Text(viewModel.entity.date.formatted(.dateTime.month(.wide).day().year()))
                    .typography(Typography.subheadline)
                    .foregroundStyle(ColorTheme.secondaryText)
                HStack(spacing: 4) {
                    Image(systemName: "clock")
                        .typography(Typography.caption)
                        .foregroundStyle(ColorTheme.tertiaryText)
                    Text(viewModel.entity.date.formatted(.dateTime.hour().minute()))
                        .typography(Typography.caption)
                        .foregroundStyle(ColorTheme.tertiaryText)
                }
            }

            Spacer()
        }
        .padding(16)
        .background(ColorTheme.surface)
        .clipShape(.rect(cornerRadius: 12))
        .shadow(color: ColorTheme.shadowColor, radius: 4, x: 0, y: 2)
    }

    // MARK: - Symptom Details Card

    private var symptomDetailsCard: some View {
        VStack(spacing: 0) {
            infoRow(
                icon: "list.bullet.clipboard",
                iconColor: stoolTypeColor,
                label: "Bristol Stool Type",
                trailing: {
                    AnyView(
                        HStack(spacing: 6) {
                            Circle()
                                .fill(stoolTypeColor)
                                .frame(width: 8, height: 8)
                            Text("Type \(viewModel.entity.stoolType.rawValue)")
                                .typography(Typography.subheadline)
                                .fontWeight(.semibold)
                                .foregroundStyle(ColorTheme.primaryText)
                        }
                    )
                }
            )
            cardDivider
            infoRow(
                icon: "bolt.heart.fill",
                iconColor: painLevelColor,
                label: "Pain Level",
                trailing: { AnyView(severityBadge(label: painLevelDescription, color: painLevelColor)) }
            )
            cardDivider
            infoRow(
                icon: "exclamationmark.triangle.fill",
                iconColor: urgencyLevelColor,
                label: "Urgency Level",
                trailing: { AnyView(severityBadge(label: urgencyLevelDescription, color: urgencyLevelColor)) }
            )
        }
        .background(ColorTheme.surface)
        .clipShape(.rect(cornerRadius: 12))
        .shadow(color: ColorTheme.shadowColor, radius: 4, x: 0, y: 2)
    }

    // MARK: - Additional Info Card

    private var additionalInfoCard: some View {
        VStack(spacing: 0) {
            if let notes = viewModel.entity.notes, !notes.isEmpty {
                notesSection(notes: notes)
                if !viewModel.entity.tags.isEmpty {
                    cardDivider
                }
            }
            if !viewModel.entity.tags.isEmpty {
                tagsSection
            }
        }
        .background(ColorTheme.surface)
        .clipShape(.rect(cornerRadius: 12))
        .shadow(color: ColorTheme.shadowColor, radius: 4, x: 0, y: 2)
    }

    // MARK: - Row Builders

    private func infoRow(
        icon: String,
        iconColor: Color,
        label: String,
        trailing: () -> AnyView
    ) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(iconColor)
                .frame(width: 28, height: 28)
                .background(iconColor.opacity(0.12))
                .clipShape(.rect(cornerRadius: 8))

            Text(label)
                .typography(Typography.subheadline)
                .foregroundStyle(ColorTheme.primaryText)

            Spacer()

            trailing()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .accessibilityElement(children: .combine)
    }

    private func notesSection(notes: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Image(systemName: "note.text")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(ColorTheme.info)
                    .frame(width: 28, height: 28)
                    .background(ColorTheme.info.opacity(0.12))
                    .clipShape(.rect(cornerRadius: 8))

                Text("Notes")
                    .typography(Typography.subheadline)
                    .foregroundStyle(ColorTheme.primaryText)
            }

            Text(notes)
                .typography(Typography.body)
                .foregroundStyle(ColorTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.leading, 40)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .accessibilityElement(children: .combine)
    }

    private var tagsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Image(systemName: "tag.fill")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(ColorTheme.secondary)
                    .frame(width: 28, height: 28)
                    .background(ColorTheme.secondary.opacity(0.12))
                    .clipShape(.rect(cornerRadius: 8))

                Text("Tags")
                    .typography(Typography.subheadline)
                    .foregroundStyle(ColorTheme.primaryText)
            }

            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(viewModel.entity.tags, id: \.self) { tag in
                        Text(tag)
                            .typography(Typography.caption)
                            .fontWeight(.medium)
                            .foregroundStyle(ColorTheme.primary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(ColorTheme.primary.opacity(0.12))
                            .clipShape(.rect(cornerRadius: 20))
                    }
                }
                .padding(.leading, 40)
                .padding(.trailing, 4)
            }
            .scrollIndicators(.hidden)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .accessibilityElement(children: .combine)
    }

    // MARK: - Reusable Sub-views

    private var cardDivider: some View {
        Divider()
            .padding(.leading, 56)
    }

    private func severityBadge(label: String, color: Color) -> some View {
        Text(label)
            .typography(Typography.caption)
            .fontWeight(.semibold)
            .foregroundStyle(ColorTheme.primaryText)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(color.opacity(0.15))
            .clipShape(.rect(cornerRadius: 20))
    }

    // MARK: - Color Helpers

    private var painLevelColor: Color {
        switch viewModel.entity.painLevel {
        case .none:     return ColorTheme.success
        case .mild:     return ColorTheme.warning
        case .moderate: return .orange
        case .severe:   return ColorTheme.error
        }
    }

    private var urgencyLevelColor: Color {
        switch viewModel.entity.urgencyLevel {
        case .none:     return ColorTheme.success
        case .mild:     return ColorTheme.warning
        case .moderate: return .orange
        case .urgent:   return ColorTheme.error
        }
    }

    private var stoolTypeColor: Color {
        switch viewModel.entity.stoolType {
        case .type1, .type2: return ColorTheme.error    // Hard, constipation
        case .type3, .type4: return ColorTheme.success  // Ideal
        case .type5:         return ColorTheme.warning  // Soft blobs
        case .type6, .type7: return .orange             // Mushy/watery
        }
    }

    // MARK: - Computed Properties

    private var hasAdditionalInfo: Bool {
        let hasNotes = !(viewModel.entity.notes?.isEmpty ?? true)
        return hasNotes || !viewModel.entity.tags.isEmpty
    }

    private var painLevelDescription: String {
        if let score = viewModel.entity.discomfortScore { return "\(score)/10" }
        switch viewModel.entity.painLevel {
        case .none:     return "None"
        case .mild:     return "Mild"
        case .moderate: return "Moderate"
        case .severe:   return "Severe"
        }
    }

    private var urgencyLevelDescription: String {
        switch viewModel.entity.urgencyLevel {
        case .none:     return "None"
        case .mild:     return "Mild"
        case .moderate: return "Moderate"
        case .urgent:   return "Urgent"
        }
    }

    // MARK: - Toolbar

    private var trailingToolbarContent: some View {
        editMenu
    }

    private var leadingToolbarContent: some View {
        EmptyView()
    }

    private var editMenu: some View {
        Menu {
            Button {
                showingEditSheet = true
            } label: {
                Label("Edit", systemImage: "pencil")
            }

            Button(role: .destructive) {
                viewModel.showingDeleteConfirmation = true
            } label: {
                Label("Delete", systemImage: "trash")
            }
        } label: {
            Image(systemName: "ellipsis.circle")
        }
    }

    private var deleteConfirmationButton: some View {
        Button("Delete", role: .destructive) {
            Task {
                if await viewModel.deleteSymptom() {
                    refreshManager.triggerRefresh()
                    router.navigateBack()
                }
            }
        }
    }
}

// MARK: - Preview

#Preview {
    SymptomDetailView(symptom: Symptom.sampleSymptom())
        .environment(AppRouter.shared)
        .environment(RefreshManager.shared)
}

// Add this if not available elsewhere
extension Symptom {
    static func sampleSymptom() -> Symptom {
        return Symptom(
            id: "sample-id",
            date: Date.now,
            stoolType: .type4,
            painLevel: .none,
            urgencyLevel: .none,
            notes: nil,
            tags: [],
            createdBy: ""
        )
    }
}
