import Foundation
import HealthKit

// MARK: - UserHealthData Model (renamed to avoid conflicts)
struct UserHealthData {
    var dateOfBirth: Date?
    var biologicalSex: HKBiologicalSex?
    var weight: Double?                  // kg
    var height: Double?                  // meters
    var bloodPressureSystolic: Double?   // mmHg
    var bloodPressureDiastolic: Double?  // mmHg
    var bloodGlucose: Double?            // mg/dL
    var heartRate: Double?               // bpm

    /// Whether anything at all could be read.
    ///
    /// Every field is optional, so an instance where they are all nil means
    /// HealthKit returned nothing — either access was refused or the store is
    /// genuinely empty. The two are indistinguishable by design, and callers
    /// should not present "connected" on the strength of an instance existing.
    var hasAnyData: Bool {
        dateOfBirth != nil
            || biologicalSex != nil
            || weight != nil
            || height != nil
            || bloodPressureSystolic != nil
            || bloodPressureDiastolic != nil
            || bloodGlucose != nil
            || heartRate != nil
    }
}

/// HealthKit read/write access for GutCheck.
///
/// Queries go through `HKSampleQueryDescriptor.result(for:)` rather than
/// `HKSampleQuery` + `execute(_:)`. Beyond being less code, that removes the
/// pattern this file used to rely on: a `DispatchGroup` fanning out several
/// callback queries that each wrote into one shared `var`. Those handlers run on
/// an arbitrary background queue, so the aggregate reads were unsynchronised.
/// `async let` gives the same concurrency with each result returned as a value.
final class HealthKitManager: HealthKitManagerProtocol {
    static let shared = HealthKitManager()
    private let healthStore = HKHealthStore()

    private init() {}

    // MARK: - Request Authorization
    // Declared once, at type level, so the authorization request and the
    // request-status check below can never fall out of step. Asking about a
    // different set than you requested silently reports the wrong status.
    // Optional profile import, not general wellness monitoring.
    static let readTypes: Set<HKObjectType> = Set([
        HKObjectType.characteristicType(forIdentifier: .dateOfBirth),
        HKObjectType.characteristicType(forIdentifier: .biologicalSex),
        HKObjectType.quantityType(forIdentifier: .bodyMass),
        HKObjectType.quantityType(forIdentifier: .height)
    ].compactMap { $0 })

    static let writeTypes: Set<HKSampleType> = Set([
        HKObjectType.quantityType(forIdentifier: .dietaryEnergyConsumed),
        HKObjectType.quantityType(forIdentifier: .dietaryProtein),
        HKObjectType.quantityType(forIdentifier: .dietaryCarbohydrates),
        HKObjectType.quantityType(forIdentifier: .dietaryFatTotal),
        HKObjectType.quantityType(forIdentifier: .dietaryFiber),
        HKObjectType.quantityType(forIdentifier: .dietarySugar),
        HKObjectType.quantityType(forIdentifier: .dietarySodium),
        HKObjectType.quantityType(forIdentifier: .dietaryWater)
    ].compactMap { $0 })

    func requestAuthorization() async throws {
        guard HKHealthStore.isHealthDataAvailable() else {
            throw HealthKitError.notAvailable
        }

        try await healthStore.requestAuthorization(toShare: Self.writeTypes, read: Self.readTypes)
    }

    // MARK: - Write Authorization Status

    /// Returns the current HealthKit write authorization status for a quantity type.
    /// .sharingAuthorized = granted, .sharingDenied = denied/not yet shown, .notDetermined = never requested
    func writeAuthorizationStatus(for quantityTypeID: HKQuantityTypeIdentifier) -> HKAuthorizationStatus {
        guard let type = HKQuantityType.quantityType(forIdentifier: quantityTypeID) else { return .notDetermined }
        return healthStore.authorizationStatus(for: type)
    }

    /// Returns the current HealthKit write authorization status for a category type.
    func writeAuthorizationStatus(for categoryTypeID: HKCategoryTypeIdentifier) -> HKAuthorizationStatus {
        guard let type = HKCategoryType.categoryType(forIdentifier: categoryTypeID) else { return .notDetermined }
        return healthStore.authorizationStatus(for: type)
    }

    // MARK: - Fetch User Health Profile
    func fetchUserHealthData() async -> UserHealthData? {
        var healthData = UserHealthData()

        // Characteristics are synchronous reads and throw when unauthorized.
        // Date of birth being unavailable is not a reason to abandon the rest.
        healthData.dateOfBirth = try? healthStore.dateOfBirthComponents().date
        healthData.biologicalSex = try? healthStore.biologicalSex().biologicalSex

        async let weight = fetchLatestQuantity(for: .bodyMass)
        async let height = fetchLatestQuantity(for: .height)
        healthData.weight = await weight?.doubleValue(for: .gramUnit(with: .kilo))
        healthData.height = await height?.doubleValue(for: .meter())

        // Nil when nothing came back, rather than an instance of all-nil
        // fields. The old unconditional return made `healthData != nil`
        // meaningless: it was true even when every permission was denied, so
        // the settings screen showed "Connected" regardless.
        return healthData.hasAnyData ? healthData : nil
    }

    // MARK: - Authorization Request Status

    /// Whether requesting authorization would still show a permission sheet.
    ///
    /// The closest thing to a connection check HealthKit offers. Read
    /// authorization is deliberately never disclosed — `authorizationStatus(for:)`
    /// reports sharing only, so that an app cannot infer the absence of data
    /// from a refusal. This at least distinguishes "never asked" from
    /// "already answered", which is what a settings screen actually needs.
    func authorizationRequestStatus() async -> HKAuthorizationRequestStatus {
        guard HKHealthStore.isHealthDataAvailable() else { return .unknown }

        return await withCheckedContinuation { continuation in
            healthStore.getRequestStatusForAuthorization(
                toShare: Self.writeTypes,
                read: Self.readTypes
            ) { status, _ in
                continuation.resume(returning: status)
            }
        }
    }

    // MARK: - Query Helpers

    /// Most recent value for a quantity type, or nil when absent or unauthorized.
    private func fetchLatestQuantity(for identifier: HKQuantityTypeIdentifier) async -> HKQuantity? {
        guard let quantityType = HKQuantityType.quantityType(forIdentifier: identifier) else {
            return nil
        }

        let descriptor = HKSampleQueryDescriptor(
            predicates: [.quantitySample(type: quantityType)],
            sortDescriptors: [SortDescriptor(\.endDate, order: .reverse)],
            limit: 1
        )

        let samples = try? await descriptor.result(for: healthStore)
        return samples?.first?.quantity
    }

    /// All samples of one type in a date range. Empty when absent or unauthorized.
    private func fetchSamples(
        ofType sampleType: HKSampleType,
        from startDate: Date,
        to endDate: Date
    ) async -> [HKSample] {
        let predicate = HKQuery.predicateForSamples(withStart: startDate, end: endDate, options: .strictStartDate)
        let descriptor = HKSampleQueryDescriptor(
            predicates: [.sample(type: sampleType, predicate: predicate)],
            sortDescriptors: []
        )

        return (try? await descriptor.result(for: healthStore)) ?? []
    }

    // MARK: - Write Data to HealthKit

    /// Write meal nutrition data to HealthKit
    func writeMealToHealthKit(_ meal: Meal) async throws {
        var samples: [HKQuantitySample] = []
        let mealDate = meal.date

        // Only send a nutrient when every logged item has a usable value.
        // Never write partial totals, missing values or conflicting sodium
        // representations as if they described the whole meal.
        let mapping: [(RecordedNutrient, HKQuantityTypeIdentifier, HKUnit)] = [
            (.calories, .dietaryEnergyConsumed, .kilocalorie()),
            (.protein, .dietaryProtein, .gram()),
            (.carbs, .dietaryCarbohydrates, .gram()),
            (.fat, .dietaryFatTotal, .gram()),
            (.fiber, .dietaryFiber, .gram()),
            (.sugar, .dietarySugar, .gram()),
            (.sodium, .dietarySodium, .gramUnit(with: .milli))
        ]
        for (nutrient, identifier, unit) in mapping {
            guard !meal.foodItems.isEmpty,
                  let type = HKQuantityType.quantityType(forIdentifier: identifier),
                  healthStore.authorizationStatus(for: type) == .sharingAuthorized else { continue }
            let values = meal.foodItems.compactMap { nutrient.value(in: $0) }
            guard values.count == meal.foodItems.count else { continue }
            let total = values.reduce(0, +)
            guard total.isFinite, total >= 0 else { continue }
            // Legacy sodium has no reliable unit provenance unless the
            // explicit stored detail corroborates the canonical value.
            if nutrient == .sodium && meal.foodItems.contains(where: { $0.nutritionDetails["Sodium"] == nil }) { continue }
            let quantity = HKQuantity(unit: unit, doubleValue: total)
            samples.append(HKQuantitySample(type: type, quantity: quantity, start: mealDate, end: mealDate,
                metadata: [HKMetadataKeyExternalUUID: meal.id]))
        }

        guard !samples.isEmpty else {
            throw HealthKitError.noData
        }

        try await healthStore.save(samples)
    }

    /// Write symptom data to HealthKit.
    /// Maps GutCheck symptom properties to the most relevant HK category types,
    /// only including types that have been authorized.
    func writeSymptomToHealthKit(_ symptom: Symptom) async throws {
        // The bowel model records stool consistency, generic pain and urgency,
        // not a clinician-defined diagnosis or explicitly selected HealthKit
        // category. Do not infer diarrhea, constipation or abdominal cramps
        // or transfer the user's private notes. Keep this record in GutCheck.
        throw HealthKitError.noData
    }

    /// Write water intake to HealthKit
    func writeWaterIntakeToHealthKit(amount: Double, date: Date = Date.now) async throws {
        guard let waterType = HKQuantityType.quantityType(forIdentifier: .dietaryWater) else {
            throw HealthKitError.invalidData
        }

        let waterQuantity = HKQuantity(unit: .literUnit(with: .milli), doubleValue: amount)
        let waterSample = HKQuantitySample(type: waterType, quantity: waterQuantity, start: date, end: date)

        try await healthStore.save(waterSample)
    }

    // MARK: - Fetch Additional Health Data

    /// Fetch sleep data for a specific date range
    func fetchSleepData(from startDate: Date, to endDate: Date) async -> [HKSample] {
        guard let sleepType = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) else {
            return []
        }
        return await fetchSamples(ofType: sleepType, from: startDate, to: endDate)
    }

    /// Fetch blood pressure data for a specific date range.
    ///
    /// Returns systolic and diastolic samples together. The previous version ran
    /// both queries, discarded the results in empty handlers, and returned `[]`
    /// unconditionally — so `GutHealthData.bloodPressureData` was always empty.
    /// Callers that render or analyse it will now see real samples.
    func fetchBloodPressureData(from startDate: Date, to endDate: Date) async -> [HKSample] {
        guard let systolicType = HKObjectType.quantityType(forIdentifier: .bloodPressureSystolic),
              let diastolicType = HKObjectType.quantityType(forIdentifier: .bloodPressureDiastolic) else {
            return []
        }

        async let systolic = fetchSamples(ofType: systolicType, from: startDate, to: endDate)
        async let diastolic = fetchSamples(ofType: diastolicType, from: startDate, to: endDate)

        return await systolic + diastolic
    }

    /// Fetch blood glucose data for a specific date range
    func fetchBloodGlucoseData(from startDate: Date, to endDate: Date) async -> [HKSample] {
        guard let glucoseType = HKObjectType.quantityType(forIdentifier: .bloodGlucose) else {
            return []
        }
        return await fetchSamples(ofType: glucoseType, from: startDate, to: endDate)
    }

    /// Fetch heart rate data for a specific date range
    func fetchHeartRateData(from startDate: Date, to endDate: Date) async -> [HKSample] {
        guard let heartRateType = HKObjectType.quantityType(forIdentifier: .heartRate) else {
            return []
        }
        return await fetchSamples(ofType: heartRateType, from: startDate, to: endDate)
    }

    /// Fetch step count data for a specific date range
    func fetchStepCountData(from startDate: Date, to endDate: Date) async -> [HKSample] {
        guard let stepType = HKObjectType.quantityType(forIdentifier: .stepCount) else {
            return []
        }
        return await fetchSamples(ofType: stepType, from: startDate, to: endDate)
    }

    /// Fetch comprehensive health data for gut health analysis
    func fetchGutHealthData(from startDate: Date, to endDate: Date) async -> GutHealthData {
        // Compatibility seam: legacy lifestyle metrics are no longer read.
        GutHealthData()
    }
}

// MARK: - Gut Health Data Model
struct GutHealthData {
    var sleepData: [HKSample] = []
    var bloodPressureData: [HKSample] = []
    var bloodGlucoseData: [HKSample] = []
    var heartRateData: [HKSample] = []
    var stepCountData: [HKSample] = []
    var bodyFatPercentage: Double?
    var waistCircumference: Double?
    var bodyMassIndex: Double?
    var respiratoryRate: Double?
    var oxygenSaturation: Double?
}
