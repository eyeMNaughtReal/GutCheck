#if DEBUG && targetEnvironment(simulator) && GUTCHECK_DEMO
import SwiftUI
import SwiftData

/// Only compiled by scripts/demo-ios.sh. All names, weights and observations are fictional.
@MainActor
enum DemoJournal {
    static let label = DailyMedLabel(setid: UUID(), title: "Demo A · fictional label", publishedDate: "Demo", splVersion: "Example")
    static let ownerKey = "demo.initialized"
    enum Failure: Error { case invalidContainer }

    static func populate() async throws {
        guard Bundle.main.bundleIdentifier?.hasPrefix("com.MarkConley.GutCheck.Demo.") == true,
              var user = LocalUserService.shared.currentUser else { throw Failure.invalidContainer }
        let defaults = UserDefaults.standard
        if defaults.bool(forKey: ownerKey) { return }
        let storage = LocalStorageService.shared
        let stack = SwiftDataStack.shared
        let context = stack.context
        guard try context.fetchCount(FetchDescriptor<StoredMeal>()) == 0,
              try context.fetchCount(FetchDescriptor<StoredSymptom>()) == 0,
              try context.fetchCount(FetchDescriptor<StoredMedication>()) == 0,
              try context.fetchCount(FetchDescriptor<StoredMedicationDose>()) == 0,
              storage.listPrivateDataTypes().isEmpty,
              user.fullName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        else { throw Failure.invalidContainer }

        user.firstName = "Jamie"
        user.lastName = "Example"
        user.email = "jamie@example.invalid"
        user.height = 1.72
        user.weight = 70
        try await LocalUserService.shared.updateUserProfile(user)
        let now = Date()
        let calendar = Calendar.current
        func day(_ ago: Int) -> Date {
            calendar.date(byAdding: .day, value: -ago, to: calendar.startOfDay(for: now))!
        }
        let med = MedicationRecord(createdBy: user.id, name: "Demo A", dosage: .init(amount: 1, unit: "tablet", frequency: .asNeeded),
                                   startDate: day(30), notes: "Fictional test product")
        context.insert(StoredMedication(med))
        context.insert(StoredMedication(MedicationRecord(createdBy: user.id, name: "Demo B",
            dosage: .init(amount: 1, unit: "capsule", frequency: .asNeeded), startDate: day(30),
            endDate: day(10), isActive: false)))
        var journal = WellnessJournal()
        for ago in 0..<30 {
            let start = day(ago)
            // Keep today's sample events in the past even for an early launch.
            func at(_ hour: Double) -> Date {
                let seconds = ago == 0 ? min(3600, now.timeIntervalSince(start) / 24) : 3600
                return start.addingTimeInterval(hour * seconds)
            }
            let eggs = FoodItem(name: "Egg", quantity: "1 egg", estimatedWeightInGrams: 50,
                ingredients: ["egg"], nutrition: .init(calories: 75, protein: 6, carbs: 1, fat: 5), preparation: .boiled)
            let oats = FoodItem(name: "Oatmeal", quantity: "1 bowl", estimatedWeightInGrams: 190,
                ingredients: ["oats", "banana"], nutrition: .init(calories: 235, protein: 7, carbs: 46, fat: 3, fiber: 5), preparation: .boiled)
            let milk = FoodItem(name: "Whole milk", quantity: "1 cup", estimatedWeightInGrams: 244,
                ingredients: ["whole milk"], allergens: ["milk"], nutrition: .init(calories: 150, protein: 8, carbs: 12, fat: 8))
            let toast = FoodItem(name: "Toast", quantity: "2 slices", estimatedWeightInGrams: 64,
                ingredients: ["wheat flour", "yeast"], nutrition: .init(calories: 162, protein: 6, carbs: 30, fat: 2, fiber: 3), preparation: .baked)
            let cheese = FoodItem(name: "Cheddar cheese", quantity: "1 slice", estimatedWeightInGrams: 28,
                ingredients: ["cheddar cheese"], allergens: ["milk"], nutrition: .init(calories: 114, protein: 7, carbs: 1, fat: 9))
            let breakfast = ago % 3 == 0 ? [oats, milk] : (ago % 3 == 1 ? [toast, eggs] : [toast, cheese])
            let lunch = plate(large: ago % 2 == 0, grilled: ago % 4 < 2)
            let dinner = [FoodItem(name: "Vegetable soup", quantity: "1 bowl", estimatedWeightInGrams: 320,
                ingredients: ["onion", "chickpeas", "carrots"], nutrition: .init(calories: 290, protein: 12, carbs: 47, fat: 6, fiber: 9, sodium: 420), preparation: .boiled)]
            let meals: [(Double, MealType, String, [FoodItem])] = [
                (7.5, .breakfast, ["Oatmeal and banana", "Egg and toast", "Cheddar toast"][ago % 3], breakfast),
                (12.5, .lunch, "Chicken, rice and carrots", lunch),
                (18.5, .dinner, "Vegetable soup", dinner)
            ]
            for (hour, type, name, foods) in meals {
                context.insert(StoredMeal(Meal(name: name, date: at(hour), type: type, source: .manual,
                    foodItems: foods, notes: ago == 2 ? "Private demo note" : nil, createdBy: user.id)))
            }
            let score = [2, 0, 5, 0, 7, 3, 0][ago % 7]
            context.insert(StoredSymptom(Symptom(date: at(8.25), stoolType: StoolType.allCases[(ago + 3) % 7],
                painLevel: LogSymptomViewModel.category(forDiscomfort: score), discomfortScore: score,
                urgencyLevel: score > 4 ? .moderate : .none, tags: score > 4 ? ["cramping"] : [], createdBy: user.id)))
            if ago % 3 != 1 {
                journal.symptoms.append(.init(date: at(15.5), kind: ago % 2 == 0 ? .bloating : .reflux,
                                              severity: 2 + ago % 6, notes: "Sample afternoon entry"))
            }
            if ago % 8 != 5 {
                journal.checkIns.append(.init(date: at(20), discomfort: score, notes: "", mood: score < 4 ? .good : .low))
            }
            if ago % 3 == 0 {
                context.insert(StoredMedicationDose(MedicationDoseLog(createdBy: user.id, medicationId: med.id,
                    medicationName: med.name, dosageAmount: 1, dosageUnit: "tablet", dateTaken: at(9))))
            }
        }
        try stack.save()
        try storage.writePrivateData(journal, type: "wellnessJournal", id: user.id)
        let restrictions = [DietaryRestriction(food: "Lactose", kind: .intolerance),
                            DietaryRestriction(food: "Peanut", kind: .allergy)]
        try storage.writePrivateData(restrictions, type: "dietaryProfile", id: user.id)
        var profile = DigestiveConditionProfile()
        profile.set(.reflux, status: .personalConcern)
        try storage.writePrivateData(profile, type: "digestiveConditions", id: user.id)
        var plans: [DietaryAdjustmentPlan] = []
        for offset in [11, 29] {
            var plan = DietaryAdjustmentPlan(description: offset == 11 ? "Lunch timing" : "Breakfast routine",
                                             start: day(offset), observationDays: 14)
            plan.beginObservation(on: day(offset - 7))
            for index in 0..<min(offset, 21) {
                plan.record(severity: (index < 7 ? 4 : 2) + index % 3, on: day(offset - index))
            }
            plans.append(plan)
        }
        try storage.writePrivateData(plans, type: "dietaryAdjustments", id: user.id)
        defaults.set(GutCheckWalkthrough.version, forKey: GutCheckWalkthrough.completionKey)
        defaults.set(true, forKey: ownerKey)
    }

    static func plate(large: Bool = true, grilled: Bool = true) -> [FoodItem] {
        [
            FoodItem(name: "Chicken", quantity: large ? "5 oz" : "3 oz", estimatedWeightInGrams: large ? 142 : 85,
                     ingredients: ["chicken"], nutrition: .init(calories: large ? 235 : 140, protein: large ? 44 : 26, carbs: 0, fat: large ? 5 : 3),
                     preparation: grilled ? .grilled : .baked),
            FoodItem(name: "White rice", quantity: "¾ cup", estimatedWeightInGrams: 120, ingredients: ["rice"],
                     nutrition: .init(calories: 155, protein: 3, carbs: 34, fat: 0), preparation: .steamed),
            FoodItem(name: "Cooked carrots", quantity: "½ cup", estimatedWeightInGrams: 78, ingredients: ["carrots"],
                     nutrition: .init(calories: 27, protein: 1, carbs: 6, fat: 0, fiber: 2), preparation: .steamed),
            FoodItem(name: "Olive oil", quantity: "1 tsp", estimatedWeightInGrams: 5, ingredients: ["olive oil"],
                     nutrition: .init(calories: 40, protein: 0, carbs: 0, fat: 4.5))
        ]
    }
}
#endif
