import SwiftUI

struct GutCheckWalkthrough: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("gutcheck.showCompanion") private var showCompanion = true
    @State private var page = 0
    let onFinish: () -> Void

    static let version = 1
    static let completionKey = "gutcheck.walkthroughVersion"

    private struct Step {
        let title: String
        let subtitle: String
        let icon: String
        let features: [(String, String)]
    }

    private let steps: [Step] = [
        .init(title: "A little better, together.", subtitle: "Understand your food. Listen to your body. Discover what works for you.",
              icon: "heart.circle", features: [("house", "Today brings your journal and guidance together."),
                ("lock.shield", "Your journal is stored on your device. No account is needed. Optional online lookups send the terms you submit.")]),
        .init(title: "Make logging easy.", subtitle: "Record what you actually ate and how you felt, at your own pace.",
              icon: "fork.knife", features: [("camera", "Log food by photo, voice, barcode or manual entry."),
                ("checklist", "Review identified foods, ingredients and portions before saving."),
                ("heart.text.square", "Record bowel movements, separate digestive symptoms and daily wellness check-ins.")]),
        .init(title: "Remember the whole picture.", subtitle: "Food is only one part of digestive health.",
              icon: "pills", features: [("pills.fill", "Add your medications and record doses you actually took."),
                ("clock", "Review medication timing alongside meals and symptoms in Journal."),
                ("book.closed", "Look up official medication labeling when you choose to search."),
                ("clock", "Review recorded doses in Medication history. Follow your prescribed instructions.")]),
        .init(title: "Discover what foods share.", subtitle: "Insights and Nutrition help you review possible patterns in your records.",
              icon: "magnifyingglass", features: [("atom", "Explore proteins, sugars and other possible molecular exposures."),
                ("chart.bar", "Compare recorded portions and preparation methods."),
                ("info.circle", "Associations are not diagnoses. Missing reports do not establish tolerance.")]),
        .init(title: "Find your own approach.", subtitle: "Nutrition is personal, and small informed changes matter.",
              icon: "leaf", features: [("person.text.rectangle", "Record known allergies, intolerances and preferences."),
                ("arrow.triangle.swap", "Review ingredient alternatives and verify labels."),
                ("calendar", "Track a chosen adjustment with explicit before-and-after ratings.")]),
        .init(title: "You're in control.", subtitle: "Start wherever you're comfortable. You can revisit this guide in Settings.",
              icon: "hand.raised", features: [("heart", "Apple Health is optional. Manage access in Settings."),
                ("square.and.arrow.up", "Choose when to export your health information."),
                ("stethoscope", "GutCheck supports tracking, not medical diagnosis or treatment.")])
    ]

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("GutCheck").font(.headline)
                Spacer()
                Button("Skip tour", action: onFinish)
                    .frame(minHeight: 44)
            }
            .padding(.horizontal)
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    HStack {
                        Spacer()
                        if page == 0 && showCompanion {
                            GusCompanionView().frame(width: 120, height: 120)
                        } else if page == 3 {
                            HStack(spacing: 12) {
                                CompoundIcon(compoundID: "casein")
                                CompoundIcon(compoundID: "lactose")
                                CompoundIcon(compoundID: "alpha-gal")
                            }
                            .frame(height: 72)
                        } else {
                            Image(systemName: steps[page].icon)
                                .font(.system(size: 60, weight: .light))
                                .foregroundStyle(GutCheckBrand.link(scheme))
                                .frame(minHeight: 100)
                                .accessibilityHidden(true)
                        }
                        Spacer()
                    }
                    Text(steps[page].title)
                        .font(.largeTitle.weight(.bold))
                        .accessibilityAddTraits(.isHeader)
                    Text(steps[page].subtitle).font(.title3)
                    GutCheckWellnessCard {
                        ForEach(steps[page].features.indices, id: \.self) { index in
                            let feature = steps[page].features[index]
                            Label(feature.1, systemImage: feature.0)
                                .font(.body)
                                .padding(.vertical, 6)
                        }
                    }
                    if page == 5 {
                        Toggle("Show Gus, your optional companion", isOn: $showCompanion)
                    }
                }
                .padding()
                .id(page)
            }
            VStack(spacing: 12) {
                HStack(spacing: 6) {
                    ForEach(steps.indices, id: \.self) { index in
                        Capsule()
                            .fill(index == page ? GutCheckBrand.plum : GutCheckBrand.lavender.opacity(0.35))
                            .frame(width: index == page ? 22 : 8, height: 8)
                    }
                }
                .accessibilityLabel("Step \(page + 1) of \(steps.count)")
                Button(page == steps.count - 1 ? "Start using GutCheck" : "Continue") {
                    if page == steps.count - 1 { onFinish() }
                    else { changePage(1) }
                }
                .buttonStyle(GutCheckPrimaryButtonStyle())
                if page > 0 {
                    Button("Back") { changePage(-1) }.frame(minHeight: 44)
                }
            }
            .padding()
        }
        .foregroundStyle(GutCheckBrand.text(scheme))
        .tint(GutCheckBrand.link(scheme))
        .background(GutCheckBrand.background(scheme).ignoresSafeArea())
    }

    private func changePage(_ delta: Int) {
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
            page = min(max(page + delta, 0), steps.count - 1)
        }
    }
}

#Preview {
    GutCheckWalkthrough(onFinish: {})
}
