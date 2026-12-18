import SwiftUI

struct WellnessEntryView: View {
    @Environment(\.dynamicTypeSize) private var textSize
    enum Mode { case symptom, checkIn }
    let mode: Mode
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @State private var store = WellnessJournalStore.shared
    @State private var date = Date.now
    @State private var kind: DigestiveSymptomKind?
    @State private var mood: DailyMood?
    @State private var severity: Int?
    @State private var notes = ""
    @State private var loaded = false
    @State private var existingRecord = false
    @State private var confirmDelete = false
    @State private var error: String?
    @State private var recordID = UUID()

    init(mode: Mode, symptom: GeneralSymptomEntry? = nil, checkIn: DailyWellnessEntry? = nil, mood: DailyMood? = nil) {
        _mood = State(initialValue: mood ?? checkIn?.mood)
        self.mode = mode
        if let symptom {
            _date = State(initialValue: symptom.date)
            _kind = State(initialValue: symptom.kind)
            _severity = State(initialValue: symptom.severity)
            _notes = State(initialValue: symptom.notes)
            _recordID = State(initialValue: symptom.id)
        } else if let checkIn {
            _date = State(initialValue: checkIn.date)
            _severity = State(initialValue: checkIn.discomfort)
            _notes = State(initialValue: checkIn.notes)
            _recordID = State(initialValue: checkIn.id)
        }
    }

    @ScaledMetric(relativeTo: .body) private var symptomWidth: CGFloat = 144

    private var ready: Bool {
        loaded && severity != nil && (mode == .checkIn || kind != nil)
    }

    private var symptomChoices: some View {
        GutCheckWellnessCard {
            Text("What did you feel?").font(.headline)
            Text("Choose one symptom for this entry.").font(.subheadline).foregroundStyle(ColorTheme.secondaryText)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: symptomWidth), spacing: 8)], spacing: 8) {
                ForEach(DigestiveSymptomKind.allCases) { value in
                    Button {
                        kind = value
                    } label: {
                        HStack(spacing: 6) {
                            if kind == value { Image(systemName: "checkmark") }
                            Text(value.rawValue)
                                .font(.subheadline.weight(.medium))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(8)
                        .frame(maxWidth: .infinity, minHeight: 46)
                        .foregroundStyle(kind == value ? .white : ColorTheme.primaryText)
                        .background(kind == value ? GutCheckBrand.plum : ColorTheme.surface,
                                    in: RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(value.rawValue)
                    .accessibilityAddTraits(kind == value ? .isSelected : [])
                }
            }
        }
    }

    private var rating: some View {
        GutCheckWellnessCard {
            Text(mode == .symptom ? "How strong was it?" : "How much digestive discomfort did you feel?")
                .font(.headline)
            JournalRating(selection: $severity, allowsZero: mode == .checkIn)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    if mode == .symptom {
                        symptomChoices
                    } else {
                        JournalWelcome(title: "How did your gut feel?", detail: date.formatted(date: .complete, time: .omitted),
                                       tint: .sage, expression: .comforting)
                    }
                    if mode == .checkIn {
                        MoodChoices(selection: mood) { mood = mood == $0 ? nil : $0 }
                    }
                    rating
                    if mode == .symptom {
                        GutCheckWellnessCard {
                            JournalDateTimePicker(title: "When it occurred", selection: $date)
                        }
                    }
                    GutCheckWellnessCard {
                        Label("Notes (optional)", systemImage: "pencil").font(.headline)
                        TextField("Anything you’d like to remember?", text: $notes, axis: .vertical)
                            .lineLimit(2...6)
                            .accessibilityLabel("Notes")
                    }
                    if let error {
                        Text(error).foregroundStyle(ColorTheme.primaryText)
                        if !loaded { Button("Retry") { load() } }
                    }
                    if existingRecord && loaded {
                        Button("Delete entry", role: .destructive) { confirmDelete = true }
                            .frame(minHeight: 44)
                    }
                }
                .padding()
            }
            .scrollDismissesKeyboard(.interactively)
            .background(GutCheckBrand.background(scheme))
            .navigationTitle(mode == .symptom ? (textSize >= .xxxLarge ? "Symptom" : "Digestive symptom") : "Daily check-in")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(!ready)
                }
            }
            .task { if !loaded { load() } }
            .confirmationDialog("Delete this journal entry?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Delete entry", role: .destructive) { deleteEntry() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This removes only this recorded symptom or check-in.")
            }
        }
    }

    private func load() {
        do {
            let journal = try store.load()
            if mode == .checkIn, let existing = journal.checkIn(on: date) {
                recordID = existing.id
                date = existing.date
                severity = existing.discomfort
                mood = mood ?? existing.mood
                notes = existing.notes
            }
            existingRecord = mode == .symptom
                ? journal.symptoms.contains { $0.id == recordID }
                : journal.checkIns.contains { $0.id == recordID }
            loaded = true
            error = nil
        } catch {
            loaded = false
            self.error = "Your wellness journal could not be opened. Existing records have not been overwritten."
        }
    }

    private func deleteEntry() {
        guard loaded, existingRecord else { return }
        do {
            if mode == .symptom { try store.deleteSymptom(id: recordID) }
            else { try store.deleteCheckIn(id: recordID) }
            dismiss()
        } catch {
            self.error = "Could not delete this entry. Please try again."
        }
    }

    private func save() {
        guard loaded, let severity else { return }
        do {
            if mode == .symptom {
                guard let kind else { return }
                try store.save(GeneralSymptomEntry(id: recordID, date: date, kind: kind, severity: severity, notes: notes))
            } else {
                try store.save(DailyWellnessEntry(id: recordID, date: date, discomfort: severity, notes: notes, mood: mood))
            }
            dismiss()
        } catch {
            self.error = "Could not save this entry. Please try again."
        }
    }
}
