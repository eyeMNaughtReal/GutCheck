import SwiftUI

/// Compact structural schematics, not atom-level models or diagnostic symbols.
/// The family icons intentionally do not imply one unique protein conformation.
struct CompoundIcon: View {
    let compoundID: String
    @Environment(\.colorScheme) private var scheme

    private var isProtein: Bool {
        ["casein", "whey", "gluten"].contains(compoundID)
    }
    private var ink: Color {
        isProtein
            ? (scheme == .dark ? Color(hex: "#D2C3E5") : GutCheckBrand.plum)
            : (scheme == .dark ? GutCheckBrand.mint : Color(hex: "#416D65"))
    }
    private var tile: Color {
        isProtein
            ? Color(hex: scheme == .dark ? "#44374F" : "#EEE9F3")
            : Color(hex: scheme == .dark ? "#30443F" : "#E2EFEB")
    }

    var body: some View {
        Canvas { context, size in
            var ctx = context
            let scale = min(size.width, size.height) / 64
            ctx.translateBy(x: (size.width - 64 * scale) / 2, y: (size.height - 64 * scale) / 2)
            ctx.scaleBy(x: scale, y: scale)

            func stroke(_ path: Path, width: CGFloat = 2.4) {
                ctx.stroke(path, with: .color(ink), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
            }
            func line(_ points: [CGPoint], width: CGFloat = 2.4) {
                guard let first = points.first else { return }
                var path = Path()
                path.move(to: first)
                for point in points.dropFirst() { path.addLine(to: point) }
                stroke(path, width: width)
            }
            func ring(_ x: CGFloat, _ y: CGFloat, radius: CGFloat, sides: Int, filled: Bool = false) {
                var path = Path()
                for i in 0..<sides {
                    let angle = Double(i) * 2 * Double.pi / Double(sides) - Double.pi / 2
                    let point = CGPoint(x: x + radius * CGFloat(cos(angle)), y: y + radius * CGFloat(sin(angle)))
                    if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
                }
                path.closeSubpath()
                if filled { ctx.fill(path, with: .color(ink.opacity(0.24))) }
                stroke(path, width: 1.8)
            }
            func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

            switch compoundID {
            case "casein":
                // Flexible disordered chain; PMID 31928725.
                stroke(Path { path in
                    path.move(to: p(9, 29))
                    path.addCurve(to: p(37, 19), control1: p(12, 4), control2: p(44, 5))
                    path.addCurve(to: p(18, 43), control1: p(29, 34), control2: p(5, 27))
                    path.addCurve(to: p(47, 44), control1: p(27, 57), control2: p(40, 52))
                    path.addCurve(to: p(35, 31), control1: p(60, 28), control2: p(38, 19))
                    path.addCurve(to: p(54, 54), control1: p(30, 46), control2: p(50, 36))
                }, width: 4)
            case "whey":
                // Representative beta-lactoglobulin beta-sheet fold, PDB 1BEB.
                // Stylized topology rather than a projection of atomic coordinates.
                for i in 0..<4 {
                    let x = CGFloat(14 + i * 10)
                    let top: CGFloat = i % 2 == 0 ? 15 : 43
                    let bottom: CGFloat = i % 2 == 0 ? 43 : 15
                    line([p(x, top), p(x + 5, bottom)], width: 4)
                    let dy: CGFloat = i % 2 == 0 ? -5 : 5
                    line([p(x + 1, bottom + dy), p(x + 5, bottom), p(x + 9, bottom + dy)], width: 2.2)
                    if i < 3 {
                        stroke(Path { path in
                            path.move(to: p(x + 5, bottom))
                            path.addQuadCurve(to: p(x + 10, bottom), control: p(x + 8, bottom - dy * 2))
                        })
                    }
                }
                stroke(Path { path in
                    path.move(to: p(49, 15))
                    path.addCurve(to: p(14, 15), control1: p(59, 2), control2: p(12, 1))
                })
                line([p(49, 49), p(43, 54), p(37, 49), p(31, 54), p(25, 49)])
            case "gluten":
                // Interconnected protein chains; PMID 17008153.
                stroke(Path { path in
                    path.move(to: p(8, 17))
                    path.addCurve(to: p(56, 28), control1: p(27, 2), control2: p(39, 51))
                    path.move(to: p(8, 43))
                    path.addCurve(to: p(56, 17), control1: p(25, 65), control2: p(34, 4))
                    path.move(to: p(12, 30))
                    path.addCurve(to: p(53, 52), control1: p(33, 22), control2: p(40, 64))
                }, width: 3.5)
                line([p(18, 17), p(22, 39)], width: 1.6)
                line([p(43, 23), p(46, 46)], width: 1.6)
            case "alpha-gal":
                // Canonical Gal-alpha(1-3)-Gal-beta(1-4)-GlcNAc motif.
                line([p(15, 32), p(32, 32), p(49, 32)])
                ring(12, 32, radius: 9, sides: 6, filled: true)
                ring(32, 32, radius: 9, sides: 6, filled: true)
                let square = Path(CGRect(x: 43, y: 24, width: 16, height: 16))
                stroke(square, width: 1.8)
                ctx.draw(Text("α").font(.system(size: 10, weight: .semibold)).foregroundStyle(ink), at: p(22, 17))
            case "lactose":
                // Gal-beta(1-4)-Glc; two six-membered sugar rings.
                line([p(23, 32), p(41, 32)])
                ring(18, 32, radius: 13, sides: 6, filled: true)
                ring(46, 32, radius: 13, sides: 6)
                ctx.draw(Text("β").font(.system(size: 10, weight: .semibold)).foregroundStyle(ink), at: p(32, 15))
            case "fructans":
                // Representative linear inulin-type fructose repeats.
                line([p(11, 32), p(25, 23), p(39, 39), p(53, 30)])
                for (x, y) in [(11.0, 32.0), (25.0, 23.0), (39.0, 39.0), (53.0, 30.0)] {
                    ring(CGFloat(x), CGFloat(y), radius: 8, sides: 5, filled: true)
                }
            case "gos":
                // Representative raffinose-family oligosaccharide:
                // Gal-alpha(1-6)-Glc linked to Fru; other GOS differ.
                line([p(12, 30), p(32, 30), p(51, 30)])
                ring(12, 30, radius: 9, sides: 6, filled: true)
                ring(32, 30, radius: 9, sides: 6)
                ring(51, 30, radius: 8, sides: 5, filled: true)
            case "polyols":
                // Sorbitol-like six-carbon polyol skeleton, not stereochemistry.
                let points = [p(7, 35), p(17, 26), p(27, 35), p(37, 26), p(47, 35), p(57, 26)]
                line(points)
                for (index, point) in points.enumerated() {
                    let endY = point.y + (index % 2 == 0 ? 10 : -10)
                    line([point, p(point.x, endY)], width: 1.6)
                    ctx.fill(Path(ellipseIn: CGRect(x: point.x - 2.4, y: endY - 2.4, width: 4.8, height: 4.8)), with: .color(ink))
                }
            default:
                // Unknown identity is deliberately not assigned a molecular shape.
                ctx.draw(Text("?").font(.system(size: 26, weight: .semibold)).foregroundStyle(ink), at: p(32, 32))
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .background(tile, in: RoundedRectangle(cornerRadius: 12))
        // The adjacent title and classification provide the accessible identity.
        .accessibilityHidden(true)
    }
}

#Preview("Compound icons") {
    VStack(alignment: .leading, spacing: 12) {
        ForEach(CompoundExposureCatalog.definitions) { definition in
            HStack {
                CompoundIcon(compoundID: definition.id).frame(width: 48, height: 48)
                Text(definition.name)
            }
        }
    }
    .padding()
}
