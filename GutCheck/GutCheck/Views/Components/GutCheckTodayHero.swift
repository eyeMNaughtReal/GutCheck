import SwiftUI

/// Decorative Today scene; no health claims or persisted check-in data.
struct GutCheckTodayHero: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("gutcheck.showCompanion") private var showCompanion = true

    private var hour: Int { Calendar.current.component(.hour, from: .now) }
    private var evening: Bool { hour < 6 || hour >= 18 }
    private var sky: Color {
        evening ? Color(hex: "#51445F") : hour < 12 ? Color(hex: "#E9DFF1") : GutCheckBrand.sage
    }
    private var foreground: Color { evening ? .white : GutCheckBrand.ink }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("A little better, together.")
                .font(.title2.weight(.semibold))
                .padding(.trailing, typeSize.isAccessibilitySize ? 0 : 70)
            Text("Listen to your body. Discover what works for you.")
                .font(.body)
                .padding(.trailing, typeSize.isAccessibilitySize ? 0 : 70)
            if showCompanion {
                GusCompanionView()
                    .frame(width: 110, height: 110)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            Button(showCompanion ? "Hide Gus" : "Show Gus") {
                showCompanion.toggle()
            }
            .font(.footnote.weight(.semibold))
            .padding(.horizontal, 16)
            .frame(minHeight: 44)
            .foregroundStyle(GutCheckBrand.plum)
            .background(.white, in: Capsule())
            .accessibilityHint("Changes whether the decorative companion appears")
        }
        .foregroundStyle(foreground)
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            GeometryReader { geometry in
                let offset = reduceMotion ? CGFloat.zero : min(24, max(-24, geometry.frame(in: .scrollView).minY * 0.08))
                ZStack {
                    sky
                    Circle()
                        .fill(evening ? Color(hex: "#D9CBEA") : Color(hex: "#FFF4DA"))
                        .frame(width: 58, height: 58)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                        .padding(18)
                        .offset(y: offset * 0.4)
                        .opacity(typeSize.isAccessibilitySize ? 0 : 1)
                    TodayHill()
                        .fill(evening ? Color(hex: "#625573") : Color(hex: "#C1D7CC"))
                        .offset(y: offset)
                    TodayHill()
                        .fill(evening ? Color(hex: "#3E354C") : Color(hex: "#A5C4B7"))
                        .scaleEffect(x: 1.2, y: 0.55, anchor: .bottom)
                        .offset(y: offset * 0.3)
                }
                .accessibilityHidden(true)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: GutCheckBrand.cardRadius))
    }
}

private struct TodayHill: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 0, y: rect.height * 0.78))
        path.addQuadCurve(to: CGPoint(x: rect.width * 0.55, y: rect.height * 0.76),
                          control: CGPoint(x: rect.width * 0.25, y: rect.height * 0.42))
        path.addQuadCurve(to: CGPoint(x: rect.width, y: rect.height * 0.62),
                          control: CGPoint(x: rect.width * 0.8, y: rect.height * 0.95))
        path.addLine(to: CGPoint(x: rect.width, y: rect.height))
        path.addLine(to: CGPoint(x: 0, y: rect.height))
        path.closeSubpath()
        return path
    }
}

#Preview {
    ScrollView {
        GutCheckTodayHero()
            .padding()
    }
}
