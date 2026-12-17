import SwiftUI

/// Decorative companion. Never conveys clinical severity or replaces text.
struct GusCompanionView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @State private var visible = false
    var expression: Expression = .happy

    enum Expression {
        case happy, thinking, comforting, celebrating
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24.0, paused: reduceMotion || !visible || scenePhase != .active)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            let motion = !reduceMotion && visible && scenePhase == .active
            let breath = motion ? sin(t * 1.7) : 0
            let blink = motion && t.truncatingRemainder(dividingBy: 5) < 0.12
            Canvas { context, size in
                let scale = min(size.width, size.height) / 200
                var ctx = context
                ctx.translateBy(x: (size.width - 200 * scale) / 2, y: (size.height - 200 * scale) / 2)
                ctx.scaleBy(x: scale, y: scale)
                ctx.translateBy(x: 0, y: CGFloat(breath * 2))
                let outline = Color(hex: "#527E76")
                var limbs = Path()
                let wave = motion && expression == .celebrating ? CGFloat(sin(t * 6) * 5) : 0
                limbs.move(to: CGPoint(x: 52, y: 112))
                limbs.addQuadCurve(to: CGPoint(x: 27, y: expression == .celebrating ? 68 + wave : 96), control: CGPoint(x: 25, y: 124))
                limbs.move(to: CGPoint(x: 151, y: 112))
                limbs.addQuadCurve(to: CGPoint(x: 176, y: expression == .celebrating ? 65 - wave : 90), control: CGPoint(x: 179, y: 118))
                limbs.move(to: CGPoint(x: 79, y: 151))
                limbs.addQuadCurve(to: CGPoint(x: 65, y: 174), control: CGPoint(x: 79, y: 172))
                limbs.move(to: CGPoint(x: 125, y: 151))
                limbs.addQuadCurve(to: CGPoint(x: 139, y: 174), control: CGPoint(x: 125, y: 172))
                ctx.stroke(limbs, with: .color(outline), style: StrokeStyle(lineWidth: 7, lineCap: .round))
                var body = Path()
                body.move(to: CGPoint(x: 84, y: 25))
                body.addQuadCurve(to: CGPoint(x: 76, y: 61), control: CGPoint(x: 68, y: 25))
                body.addCurve(to: CGPoint(x: 99, y: 160), control1: CGPoint(x: 24, y: 45), control2: CGPoint(x: 29, y: 159))
                body.addCurve(to: CGPoint(x: 151, y: 72), control1: CGPoint(x: 164, y: 164), control2: CGPoint(x: 182, y: 98))
                body.addQuadCurve(to: CGPoint(x: 108, y: 76), control: CGPoint(x: 130, y: 50))
                body.addQuadCurve(to: CGPoint(x: 96, y: 25), control: CGPoint(x: 91, y: 85))
                body.closeSubpath()
                ctx.fill(body, with: .color(GutCheckBrand.mint))
                ctx.stroke(body, with: .color(outline), lineWidth: 2)
                for x in [80.0, 122.0] {
                    let eyeHeight: CGFloat = blink ? 2 : 12
                    ctx.fill(Path(ellipseIn: CGRect(x: x, y: 104 - eyeHeight / 2, width: 8, height: eyeHeight)), with: .color(GutCheckBrand.ink))
                }
                var mouth = Path()
                mouth.move(to: CGPoint(x: 94, y: 118))
                mouth.addQuadCurve(to: CGPoint(x: 116, y: 118), control: CGPoint(x: 105, y: expression == .thinking ? 116 : expression == .comforting ? 123 : 134))
                ctx.stroke(mouth, with: .color(GutCheckBrand.ink), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                if expression == .celebrating {
                    for (x, y) in [(30.0, 45.0), (165.0, 38.0), (173.0, 130.0)] {
                        var sparkle = Path()
                        sparkle.move(to: CGPoint(x: x - 5, y: y))
                        sparkle.addLine(to: CGPoint(x: x + 5, y: y))
                        sparkle.move(to: CGPoint(x: x, y: y - 5))
                        sparkle.addLine(to: CGPoint(x: x, y: y + 5))
                        ctx.stroke(sparkle, with: .color(outline), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                    }
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
        .onAppear { visible = true }
        .onDisappear { visible = false }
    }
}

#Preview("Gus companion") {
    GusCompanionView()
        .frame(width: 180, height: 180)
        .padding()
}
