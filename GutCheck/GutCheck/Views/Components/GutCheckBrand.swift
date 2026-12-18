import SwiftUI

/// GutCheck 2.0 presentation tokens. Kept separate from clinical severity colors.
enum GutCheckBrand {
    static let plum = Color(hex: "#6B5B7E")
    static let lavender = Color(hex: "#8B7B9E")
    static let mint = Color(hex: "#9DCCCC")
    static let sage = Color(hex: "#E2EFEB")
    static let ink = Color(hex: "#292633")
    static let porcelain = Color(hex: "#F7F6F9")

    static func background(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: "#1C1A23") : porcelain
    }

    static func card(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: "#302B3A") : .white
    }

    static func text(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? porcelain : ink
    }

    static func link(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: "#E2D5F4") : Color(hex: "#523F69")
    }

    static let inset: CGFloat = 16
    static let spacing: CGFloat = 8
    static let cardRadius: CGFloat = 20
}

struct GutCheckWellnessCard<Content: View>: View {
    @Environment(\.colorScheme) private var scheme
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: GutCheckBrand.spacing) {
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(GutCheckBrand.inset)
        .foregroundStyle(GutCheckBrand.text(scheme))
        .background(GutCheckBrand.card(scheme), in: RoundedRectangle(cornerRadius: GutCheckBrand.cardRadius))
    }
}

struct GutCheckPrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 44)
            .foregroundStyle(.white)
            .background(GutCheckBrand.plum, in: RoundedRectangle(cornerRadius: 16))
            .opacity(!isEnabled ? 0.5 : configuration.isPressed ? 0.85 : 1)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.98 : 1)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

#Preview("Wellness components") {
    VStack(spacing: 16) {
        GutCheckWellnessCard {
            Text("A little better, together.")
                .font(.title2.weight(.semibold))
            Text("Discover what works for you.")
                .font(.body)
            Button("Explore your journal") {}
                .buttonStyle(GutCheckPrimaryButtonStyle())
        }
    }
    .padding()
}
