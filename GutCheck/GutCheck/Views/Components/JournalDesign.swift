import SwiftUI

enum JournalTint {
    case sage, lilac, apricot, rose, sky

    private var palette: (String, String, String, String) {
        switch self {
        case .sage: ("#E2EFEB", "#A8CCBE", "#27443F", "#306658")
        case .lilac: ("#EEE8F6", "#CAB9DF", "#3C324F", "#654F81")
        case .apricot: ("#FCEBDD", "#EAC0A2", "#4B3530", "#8C4929")
        case .rose: ("#F8E5EC", "#E6B4C6", "#49303D", "#863F60")
        case .sky: ("#E3EFF9", "#B0CDE2", "#273E54", "#365D81")
        }
    }

    func surface(_ scheme: ColorScheme) -> Color {
        Color(hex: scheme == .dark ? palette.2 : palette.0)
    }

    func symbol(_ scheme: ColorScheme) -> Color {
        Color(hex: scheme == .dark ? palette.0 : palette.3)
    }

    var hill: Color { Color(hex: palette.1) }
}

/// Compact landscape for journal screens. Artwork never carries instructions.
struct JournalWelcome: View {
    let title: String
    let detail: String
    let tint: JournalTint
    var expression: GusCompanionView.Expression = .happy
    @AppStorage("gutcheck.showCompanion") private var showGus = true
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.system(.title2, design: .rounded, weight: .bold))
                    .accessibilityAddTraits(.isHeader)
                Text(detail).font(.subheadline)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            if !typeSize.isAccessibilitySize {
                ZStack {
                    Circle().fill(Color(hex: "#FFF0C5")).frame(width: 34, height: 34)
                        .offset(x: 24, y: -27)
                    if showGus {
                        GusCompanionView(expression: expression)
                    } else {
                        Image(systemName: "leaf.fill").font(.largeTitle).foregroundStyle(tint.symbol(scheme))
                    }
                }
                .frame(width: 82, height: 88)
                .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 14)
        .padding(.bottom, 24)
        .foregroundStyle(GutCheckBrand.text(scheme))
        .background(alignment: .bottom) {
            Canvas { context, size in
                for layer in 0...1 {
                    var hill = Path()
                    hill.move(to: CGPoint(x: 0, y: layer == 0 ? 33 : 46))
                    hill.addCurve(to: CGPoint(x: size.width, y: layer == 0 ? 8 : 24),
                                  control1: CGPoint(x: size.width * 0.35, y: layer == 0 ? 10 : 51),
                                  control2: CGPoint(x: size.width * 0.58, y: layer == 0 ? 58 : 15))
                    hill.addLine(to: CGPoint(x: size.width, y: 52))
                    hill.addLine(to: CGPoint(x: 0, y: 52))
                    hill.closeSubpath()
                    context.fill(hill, with: .color(tint.hill.opacity(layer == 0 ? 0.42 : 0.76)))
                }
            }
            .frame(height: 52)
            .opacity(scheme == .dark ? 0.35 : 1)
            .accessibilityHidden(true)
        }
        .background(tint.surface(scheme))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}

struct JournalChoice: View {
    let title: String
    let detail: String
    let icon: String
    let tint: JournalTint
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(spacing: 14) {
            if !typeSize.isAccessibilitySize {
                Image(systemName: icon)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(tint.symbol(scheme))
                    .frame(width: 46, height: 46)
                    .background(tint.surface(scheme), in: RoundedRectangle(cornerRadius: 16))
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.system(.headline, design: .rounded)).foregroundStyle(ColorTheme.primaryText)
                if !typeSize.isAccessibilitySize { Text(detail).font(.subheadline).foregroundStyle(ColorTheme.secondaryText) }
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            Image(systemName: "chevron.right").font(.footnote.bold()).foregroundStyle(ColorTheme.primary)
        }
        .multilineTextAlignment(.leading)
        .padding(15)
        .background(ColorTheme.cardBackground, in: RoundedRectangle(cornerRadius: 20))
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityHint(detail)
    }
}

/// Zero is an explicit answer on daily check-ins only. Nil means unanswered.
struct JournalRating: View {
    @Binding var selection: Int?
    let allowsZero: Bool
    @ScaledMetric(relativeTo: .body) private var minimumWidth: CGFloat = 52

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if allowsZero { choice(0, title: "0 · No discomfort") }
            Text("1 = mild · 10 = worst imaginable")
                .font(.subheadline).foregroundStyle(ColorTheme.secondaryText)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: max(44, minimumWidth)), spacing: 9)], spacing: 10) {
                ForEach(1...10, id: \.self) { value in
                    choice(value, title: String(value))
                }
            }
        }
    }

    private func choice(_ value: Int, title: String) -> some View {
        Button {
            selection = value
            HapticManager.shared.selection()
        } label: {
            Text(title)
                .font(.system(.headline, design: .rounded))
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, minHeight: 46)
                .foregroundStyle(selection == value ? .white : ColorTheme.primaryText)
                .background(selection == value ? GutCheckBrand.plum : ColorTheme.surface,
                            in: RoundedRectangle(cornerRadius: 15))
                .overlay(alignment: .topTrailing) {
                    if selection == value {
                        Image(systemName: "checkmark").font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.white).padding(6)
                    }
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(value == 0 ? "0, no discomfort" : "\(value) out of 10")
        .accessibilityIdentifier("wellness.rating.\(value)")
        .accessibilityAddTraits(selection == value ? .isSelected : [])
    }
}
