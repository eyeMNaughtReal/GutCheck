import SwiftUI

/// Compact structural schematics, not atom-level models or diagnostic symbols.
/// The family icons intentionally do not imply one unique protein conformation.
struct CompoundIcon: View {
    let compoundID: String
    @Environment(\.colorScheme) private var scheme

    private var ink: Color { Self.colors(for: compoundID, scheme: scheme).ink }
    private var tile: Color { Self.colors(for: compoundID, scheme: scheme).tile }

    static func colors(for id: String, scheme: ColorScheme) -> (ink: Color, tile: Color) {
        let dark = scheme == .dark
        if CompoundExposureCatalog.definitions.first(where: { $0.id == id })?.classification.hasPrefix("Protein") == true {
            return (dark ? Color(hex: "#D2C3E5") : GutCheckBrand.plum, Color(hex: dark ? "#44374F" : "#EEE9F3"))
        }
        if ["histamine", "tyramine"].contains(id) {
            return (Color(hex: dark ? "#F3D199" : "#805E2F"), Color(hex: dark ? "#493C29" : "#F5EBD9"))
        }
        return (dark ? GutCheckBrand.mint : Color(hex: "#416D65"), Color(hex: dark ? "#30443F" : "#E2EFEB"))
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
                stroke(Path { path in
                    path.move(to: p(15, 32))
                    path.addCurve(to: p(36, 12), control1: p(4, 10), control2: p(28, 7))
                    path.addCurve(to: p(21, 46), control1: p(49, 19), control2: p(28, 41))
                    path.addCurve(to: p(45, 48), control1: p(12, 50), control2: p(39, 55))
                    path.addCurve(to: p(33, 13), control1: p(57, 36), control2: p(49, 14))
                    path.addCurve(to: p(44, 47), control1: p(20, 12), control2: p(21, 39))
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
                stroke(Path { path in
                    path.move(to: p(9, 13))
                    path.addCurve(to: p(49, 30), control1: p(23, 4), control2: p(40, 15))
                    path.addCurve(to: p(5, 38), control1: p(63, 49), control2: p(19, 40))
                    path.addLine(to: p(48, 51))
                    path.move(to: p(13, 26))
                    path.addCurve(to: p(55, 10), control1: p(-9, 95), control2: p(69, 11))
                    path.addCurve(to: p(10, 45), control1: p(37, 8), control2: p(18, 26))
                }, width: 4)
            case "alpha-gal":
                // Canonical Gal-alpha(1-3)-Gal-beta(1-4)-GlcNAc motif.
                line([p(15, 32), p(32, 32), p(49, 32)])
                ring(12, 32, radius: 9, sides: 6, filled: true)
                ring(32, 32, radius: 9, sides: 6, filled: true)
                let square = Path(CGRect(x: 43, y: 24, width: 16, height: 16))
                stroke(square, width: 1.8)
                ctx.draw(Text("α").font(.system(size: 10, weight: .semibold)).foregroundColor(ink), at: p(22, 17))
            case "lactose":
                line([p(29, 32), p(35, 32)], width: 2)
                ring(17, 32, radius: 14, sides: 6)
                ring(47, 32, radius: 14, sides: 6)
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
            case "ara-h-2":
                // Helix-rich 2S albumin schematic; structural reference 3OB4.
                for i in 0..<4 {
                    let x = CGFloat(14 + i * 12)
                    stroke(Path { path in
                        path.move(to: p(x, 15))
                        for j in 0..<4 {
                            let y = CGFloat(15 + j * 8)
                            path.addQuadCurve(to: p(x, y + 8), control: p(x + (j % 2 == 0 ? 9 : -9), y + 4))
                        }
                    }, width: 3)
                }
                line([p(14, 47), p(26, 52), p(38, 47), p(50, 52)], width: 2)
            case "ovomucoid":
                // Three-domain schematic; not a full atomic structure.
                for (x, y) in [(17.0, 22.0), (43.0, 22.0), (30.0, 46.0)] {
                    let cx = CGFloat(x), cy = CGFloat(y)
                    stroke(Path { path in
                        path.move(to: p(cx - 8, cy))
                        path.addCurve(to: p(cx + 8, cy), control1: p(cx - 12, cy - 15), control2: p(cx + 12, cy - 15))
                        path.addCurve(to: p(cx - 8, cy), control1: p(cx + 12, cy + 12), control2: p(cx - 12, cy + 12))
                    }, width: 3)
                }
                line([p(25, 22), p(35, 22), p(36, 35)], width: 2)
            case "ovalbumin":
                // Stylized mixed alpha/beta fold; reference 1OVA.
                stroke(Path { path in
                    path.move(to: p(10, 48))
                    path.addCurve(to: p(20, 10), control1: p(4, 25), control2: p(35, 20))
                    path.addCurve(to: p(49, 17), control1: p(25, 3), control2: p(57, 7))
                    path.addCurve(to: p(46, 53), control1: p(37, 28), control2: p(63, 45))
                }, width: 4)
                for i in 0..<4 {
                    let x = CGFloat(16 + i * 7)
                    line([p(x, 24), p(x + 7, 45)], width: 3)
                }
            case "beta-conglycinin":
                // Three subunits, inspired by the 1IPK trimer.
                for angle in [0.0, 2.0943951024, 4.1887902048] {
                    let x = 32 + 15 * CGFloat(cos(angle)), y = 32 + 15 * CGFloat(sin(angle))
                    let oval = Path(ellipseIn: CGRect(x: x - 12, y: y - 10, width: 24, height: 20))
                    ctx.fill(oval, with: .color(ink.opacity(0.16)))
                    stroke(oval, width: 2)
                    line([p(x - 6, y - 4), p(x + 5, y), p(x - 4, y + 5)], width: 2)
                }
            case "sesame-albumin":
                // Related 2S storage-protein family: representative helix loops.
                for i in 0..<3 {
                    let x = CGFloat(14 + i * 17)
                    stroke(Path { path in
                        path.move(to: p(x - 5, 46))
                        path.addCurve(to: p(x + 5, 17), control1: p(x + 15, 40), control2: p(x - 15, 22))
                        path.addCurve(to: p(x - 5, 46), control1: p(x + 17, 22), control2: p(x - 17, 40))
                    }, width: 3)
                }
                line([p(14, 18), p(31, 12), p(48, 18)], width: 2)
            case "parvalbumin":
                // EF-hand calcium-binding family schematic; paired helix loops.
                for y in [CGFloat(21), CGFloat(43)] {
                    stroke(Path { path in
                        path.move(to: p(10, y + 5))
                        path.addQuadCurve(to: p(25, y - 6), control: p(15, y - 14))
                        path.addQuadCurve(to: p(39, y - 6), control: p(32, y + 16))
                        path.addQuadCurve(to: p(54, y + 5), control: p(49, y - 14))
                    }, width: 3.5)
                    ctx.fill(Path(ellipseIn: CGRect(x: 29, y: y - 3, width: 6, height: 6)), with: .color(ink))
                }
            case "tropomyosin":
                // Elongated two-chain coiled-coil schematic.
                for phase in [0.0, Double.pi] {
                    let points = (0...40).map { i -> CGPoint in
                        let x = 7 + CGFloat(i) * 1.25
                        let y = 32 + 9 * CGFloat(sin(Double(i) * 0.43 + phase))
                        return p(x, y)
                    }
                    line(points, width: 3)
                }
            case "excess-fructose":
                // Fructofuranose ring motif, not an atom-labelled structure.
                ring(32, 32, radius: 15, sides: 5, filled: true)
                line([p(18, 27), p(8, 20)], width: 2)
                line([p(46, 27), p(56, 20)], width: 2)
                line([p(23, 44), p(18, 54)], width: 2)
                line([p(41, 44), p(46, 54)], width: 2)
            case "histamine":
                // Imidazole ring with ethylamine side chain, schematic (CID 774).
                ring(21, 32, radius: 12, sides: 5)
                line([p(32, 28), p(43, 22), p(53, 28)], width: 2)
                ctx.draw(Text("N").font(.system(size: 8, weight: .semibold)).foregroundColor(ink), at: p(21, 17))
                ctx.draw(Text("N").font(.system(size: 8, weight: .semibold)).foregroundColor(ink), at: p(9, 35))
                ctx.draw(Text("NH₂").font(.system(size: 8, weight: .semibold)).foregroundColor(ink), at: p(53, 38))
            case "tyramine":
                // Phenol with para ethylamine side chain; simplified motif.
                ring(21, 32, radius: 12, sides: 6)
                line([p(31.4, 26), p(43, 20), p(53, 26)], width: 2)
                line([p(10.6, 38), p(6, 43)], width: 2)
                ctx.draw(Text("OH").font(.system(size: 8, weight: .semibold)).foregroundColor(ink), at: p(10, 52))
                ctx.draw(Text("NH₂").font(.system(size: 8, weight: .semibold)).foregroundColor(ink), at: p(53, 36))
            default:
                // Unknown identity is deliberately not assigned a molecular shape.
                ctx.draw(Text("?").font(.system(size: 26, weight: .semibold)).foregroundColor(ink), at: p(32, 32))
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

/// Keep display wording independent of the matching catalog and its keys.
struct CompoundIdentity: View {
    let definition: CompoundExposureDefinition
    @Environment(\.dynamicTypeSize) private var textSize
    var showContext = false
    @Environment(\.colorScheme) private var scheme

    private var family: String {
        switch definition.id {
        case "casein": "Protein family"
        case "lactose": "Disaccharide"
        default: definition.classification
        }
    }

    private var context: String {
        switch definition.id {
        case "casein": "Potential association with dairy products"
        case "lactose": "Potential carbohydrate malabsorption"
        case "gluten": "Potential association with wheat products"
        default: definition.explanation
        }
    }

    var body: some View {
        let layout = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(spacing: 12))
        layout {
            CompoundIcon(compoundID: definition.id).frame(width: 50, height: 50).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(definition.name).font(.headline)
                Text(family).font(.subheadline)
                    .foregroundStyle(CompoundIcon.colors(for: definition.id, scheme: scheme).ink)
                if showContext {
                    Text(context).font(.subheadline).foregroundStyle(ColorTheme.secondaryText)
                }
            }.fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

struct CompoundGuide: View {
    private let featured = ["casein", "lactose", "gluten"]

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 12) {
                Text("These illustrations are a guide to food compounds. They don’t show measured exposure or exact molecular structures.")
                    .font(.subheadline)
                ForEach(featured, id: \.self) { id in
                    if let definition = CompoundExposureCatalog.definitions.first(where: { $0.id == id }) {
                        card(definition)
                    }
                }
                Text("More compounds").font(.headline).accessibilityAddTraits(.isHeader)
                ForEach(CompoundExposureCatalog.definitions.filter { !featured.contains($0.id) }) { definition in
                    card(definition)
                }
            }.padding()
        }
        .background(ColorTheme.background)
        .navigationTitle("Food compounds")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func card(_ definition: CompoundExposureDefinition) -> some View {
        CompoundIdentity(definition: definition, showContext: true)
            .padding(14)
            .background(ColorTheme.cardBackground, in: RoundedRectangle(cornerRadius: 16))
    }
}
