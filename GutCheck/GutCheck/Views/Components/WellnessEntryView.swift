import SwiftUI

struct WellnessEntryView: View {
    enum Mode { case symptom, checkIn }
    let mode: Mode
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @State private var store = WellnessJournalStore.shared
    @State private var date = Date.now
    @State private var kind: DigestiveSymptomKind = .abdominalPain
    @State private var severity: Int?
    @State private var notes = ""
    @State private var loaded = false
    @State private var existingRecord = false
    @State private var confirmDelete = false
    @State private var error: String?
    @State private var recordID = UUID()

    init(mode: Mode, symptom: GeneralSymptomEntry? = nil, checkIn: DailyWellnessEntry? = nil) {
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

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text(mode == .symptom
                         ? "Log a digestive symptom even when you have not had a bowel movement."
                         : "Record your overall digestive discomfort today. Zero means you explicitly reported no discomfort.")
                        .font(.subheadline)
                }
                if mode == .symptom {
                    Section("Symptom") {
                        Picker("Type", selection: $kind) {
                            ForEach(DigestiveSymptomKind.allCases) { value in
                                Text(value.rawValue).tag(value)
                            }
                        }
                        DatePicker("When it occurred", selection: $date, in: ...Date.now)
                    }
                } else {
                    Section("Check-in date") {
                        Text(date.formatted(date: .abbreviated, time: .omitted))
                    }
                }
                Section(mode == .symptom ? "Symptom severity" : "Overall discomfort") {
                    Picker("Rating", selection: $severity) {
                        Text("Choose a rating").tag(nil as Int?)
                        ForEach((mode == .symptom ? 1 : 0)...10, id: \.self) { value in
                            Text(String(value)).tag(Optional(value))
                        }
                    }
                    Text(mode == .symptom ? "1 = mild · 10 = worst imaginable" : "0 = none · 10 = worst imaginable")
                        .font(.caption)
                }
                Section("Notes (optional)") {
                    TextField("Anything else you want to record", text: $notes, axis: .vertical)
                }
                if existingRecord && loaded {
                    Section {
                        Button("Delete entry", role: .destructive) { confirmDelete = true }
                    }
                }
                if let error {
                    Section {
                        Text(error).foregroundStyle(.secondary)
                        if !loaded { Button("Retry") { load() } }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(GutCheckBrand.background(scheme))
            .navigationTitle(mode == .symptom ? "Log digestive symptom" : "Daily check-in")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(!loaded || severity == nil)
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
                try store.save(GeneralSymptomEntry(id: recordID, date: date, kind: kind, severity: severity, notes: notes))
            } else {
                try store.save(DailyWellnessEntry(id: recordID, date: date, discomfort: severity, notes: notes))
            }
            dismiss()
        } catch {
            self.error = "Could not save this entry. Please try again."
        }
    }
}
