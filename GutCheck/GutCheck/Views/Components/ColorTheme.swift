//
//  ColorTheme.swift
//  GutCheck
//
//  Created by Mark Conley on 7/11/25.
//

import SwiftUI

struct ColorTheme {
    private static func adaptive(_ color: @escaping (ColorScheme) -> Color) -> Color {
        Color(uiColor: UIColor { traits in
            UIColor(color(traits.userInterfaceStyle == .dark ? .dark : .light))
        })
    }

    // Interactive text adapts to the surface. White button labels use a fixed fill.
    static let primary = adaptive(GutCheckBrand.link)
    static let accent = primary
    static let secondary = Color("GutCheckSecondary")
    static let background = adaptive(GutCheckBrand.background)
    static let cardBackground = adaptive(GutCheckBrand.card)
    static let surface = adaptive { $0 == .dark ? Color(hex: "#393344") : Color(hex: "#EFECF4") }
    static let primaryText = adaptive(GutCheckBrand.text)
    static let secondaryText = adaptive { $0 == .dark ? Color(hex: "#DED7E7") : Color(hex: "#50495D") }
    static let tertiaryText = secondaryText
    static let lightText = Color.white

    // MARK: - Semantic Colors
    // Health-specific meanings with accessibility in mind
    
    /// Success color - Positive health indicators (good scores, achievements)
    /// Uses green but carefully chosen shades for color-blind accessibility
    static let success = Color("GutCheckSuccess", bundle: nil)
    
    /// Warning color - Caution indicators (moderate symptoms, attention needed)
    /// Amber/orange that works in both modes
    static let warning = Color("GutCheckWarning", bundle: nil)
    
    /// Error/Alert color - Critical health concerns, errors
    /// Red that maintains readability and isn't too alarming
    static let error = Color("GutCheckError", bundle: nil)
    
    /// Info color - Informational messages, tips
    static let info = Color("GutCheckInfo", bundle: nil)
    
    // MARK: - Interactive Elements
    
    /// Border color for inputs and dividers
    static let border = Color("GutCheckBorder", bundle: nil)
    
    /// Active/focused border
    static let activeBorder = primary
    
    /// Disabled state
    static let disabled = Color("GutCheckDisabled", bundle: nil)
    
    /// Shadow color
    static let shadowColor = Color.black.opacity(0.1)
    
    // MARK: - Feature-Specific Colors
    
    /// Meal logging indicator
    static let mealLogging = primary
    
    /// Bowel tracking indicator  
    static let bowelTracking = secondary
    
    /// Symptom tracking indicator
    static let symptomTracking = Color("GutCheckSymptom", bundle: nil)
    
    // MARK: - Button Colors (using semantic colors)
    
    static let buttonPrimary = GutCheckBrand.plum
    static let buttonSecondary = secondary
    
    // MARK: - Input Colors
    
    static let inputBackground = Color("GutCheckInputBackground", bundle: nil)
    
    // MARK: - Legacy Support (for backward compatibility)

    static let mint = GutCheckBrand.mint
    static let text = primaryText  // Alias

    /// Text/icon color for content sitting on a surface that is always white
    /// (e.g. the selected date circle in WeekSelector). Adaptive tokens can't be
    /// used there — `primaryText` and `background` each go invisible in one of
    /// the two appearances — so this stays fixed dark in both.
    static let onFixedLightSurface = Color(red: 0.07, green: 0.09, blue: 0.15)

    /// Soft tinted surface for a summary card, keyed to what the screen tracks.
    /// Sits between `cardBackground` and a fully saturated fill — enough to
    /// distinguish the three tabs at a glance without competing with content.
    static func tintedCard(_ tint: Color) -> Color {
        tint.opacity(0.14)
    }

    // MARK: - Severity Encoding

    /// Maps a 0-3 severity scale to a consistent color ramp.
    /// Use this everywhere a pain/urgency value is colored so the same value
    /// never renders green in one place and red in another.
    static func severity(_ level: Int) -> Color {
        switch level {
        case 0: return success
        case 1: return warning
        case 2: return Color("GutCheckAccent") // Preserve moderate severity.
        default: return error
        }
    }
}

// MARK: - Severity Colors

extension PainLevel {
    var severityColor: Color { ColorTheme.severity(rawValue) }
}

extension UrgencyLevel {
    var severityColor: Color { ColorTheme.severity(rawValue) }
}

// Extension to create Color from hex string
extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (1, 1, 1, 0)
        }
        
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue:  Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
