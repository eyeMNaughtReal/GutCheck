import SwiftUI

struct TodayWellnessCard: View {
    @State private var store = WellnessJournalStore.shared
    @State private var entry: DailyWellnessEntry?
    @State private var unavailable = false
    @State private var showingCheckIn = false
    @State private var draftMood: DailyMood?
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        GutCheckWellnessCard {
            Text("How are you feeling?").font(.headline)
            if unavailable {
                Text("Your wellness journal is unavailable.")
                Button("Retry") { load() }
            } else {
                MoodChoices(selection: entry?.mood) { mood in
                    draftMood = mood
                    showingCheckIn = true
                }
                Button(entry?.mood.map { "Feeling \($0.rawValue.lowercased())" } ?? (entry == nil ? "Daily check-in" : "Update today's check-in")) {
                    draftMood = entry?.mood
                    showingCheckIn = true
                }
                .buttonStyle(.plain)
                .foregroundStyle(ColorTheme.primary)
                .accessibilityHint("Opens your daily check-in")
                .frame(maxWidth: .infinity, minHeight: 44)
            }
        }
        .task { load() }
        .onChange(of: store.revision) { _, _ in load() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { load() }
        }
        .sheet(isPresented: $showingCheckIn, onDismiss: load) {
            WellnessEntryView(mode: .checkIn, mood: draftMood)
        }
    }

    private func load() {
        do {
            entry = try store.load().checkIn(on: .now)
            unavailable = false
        } catch {
            entry = nil
            unavailable = true
        }
    }
}

struct MoodChoices: View {
    @ScaledMetric(relativeTo: .body) private var faceSize: CGFloat = 22
    let selection: DailyMood?
    let choose: (DailyMood) -> Void

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: max(44, faceSize + 12)), spacing: 6)]) {
            ForEach(DailyMood.allCases, id: \.self) { mood in
                Button { choose(mood) } label: {
                    Text(mood.face).font(.system(size: faceSize))
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(selection == mood ? ColorTheme.primary.opacity(0.22) : ColorTheme.background,
                                    in: RoundedRectangle(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(selection == mood ? ColorTheme.primary : .clear))
                }
                .accessibilityLabel(mood.rawValue)
                .accessibilityAddTraits(selection == mood ? .isSelected : [])
            }
        }
    }
}
