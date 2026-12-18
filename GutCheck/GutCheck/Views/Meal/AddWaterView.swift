import SwiftUI

enum WaterUnit: String, CaseIterable {
    case cups = "cups", ounces = "US fl oz", milliliters = "mL"

    func volume(_ amount: Double) -> Double? {
        let multiplier: Double = switch self {
        case .cups: 236.5882365
        case .ounces: 29.5735295625
        case .milliliters: 1
        }
        let result = amount * multiplier
        guard result.isFinite, result > 0, result < Double(Int.max) else { return nil }
        return result
    }
}

struct AddWaterView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var amount = ""
    @State private var unit = WaterUnit.milliliters

    private var volume: Double? {
        guard let number = try? Double(amount, format: .number, lenient: false) else { return nil }
        return unit.volume(number)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("How much water?") {
                    TextField("Amount", text: $amount).keyboardType(.decimalPad)
                        .accessibilityLabel("Water amount in \(unit.rawValue)")
                        .accessibilityIdentifier("water.amount")
                    Picker("Unit", selection: $unit) {
                        ForEach(WaterUnit.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                    if let volume, unit != .milliliters {
                        Text("About \(volume.formatted(.number.precision(.fractionLength(0...1)))) mL")
                    }
                }
                Button("Add water to meal") {
                    guard let volume else { return }
                    let item = FoodItem(name: "Water", quantity: "\(amount) \(unit.rawValue)",
                                        estimatedWeightInGrams: volume,
                                        nutrition: NutritionInfo(calories: 0, protein: 0, carbs: 0, fat: 0))
                    MealBuilderService.shared.addFoodItem(item)
                    dismiss()
                }.disabled(volume == nil)
            }
            .navigationTitle("Water")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
    }
}
