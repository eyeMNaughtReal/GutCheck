//
//  HealthcareExportService.swift
//  GutCheck
//
//  Service for exporting health data in formats suitable for healthcare professionals.
//  Generates comprehensive reports that can be shared with doctors, nutritionists,
//  and other healthcare providers to support medical decision-making.
//
//  Created by Mark Conley on 8/11/25.
//

import Foundation
import PDFKit
import UIKit
import LocalAuthentication

// MARK: - Export Formats

enum ExportFormat {
    case pdf
    case csv
    case json
    case summary
}

// MARK: - Export Options

struct ExportOptions {
    var dateRange: ClosedRange<Date>
    var includePrivateData: Bool
    var includeNutritionData: Bool
    var includeSymptomData: Bool
    var includeMedicationData: Bool
    var includeMealData: Bool
    var format: ExportFormat
    var anonymizeData: Bool
    var includeProfileContext: Bool = false
    var includeDietaryAdjustments: Bool = false
    
    static let `default` = ExportOptions(
        dateRange: Calendar.current.date(byAdding: .month, value: -3, to: Date.now)!...Date.now,
        includePrivateData: false,
        includeNutritionData: true,
        includeSymptomData: true,
        includeMedicationData: true,
        includeMealData: true,
        format: .pdf,
        anonymizeData: true
    )
}

// MARK: - Healthcare Export Service

@MainActor
@Observable class HealthcareExportService {
    static let shared = HealthcareExportService()
    private let mealRepository = MealRepository.shared
    private let symptomRepository = SymptomRepository.shared
    var isExporting = false
    var exportProgress = 0.0

    private init() {}

    private func verifyUserIdentity() async throws {
        let context = LAContext()
        var policyError: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &policyError) else {
            throw ExportError.biometricAuthUnavailable
        }
        let accepted = try await context.evaluatePolicy(.deviceOwnerAuthentication,
            localizedReason: "Authenticate to export your health data")
        guard accepted else { throw ExportError.biometricAuthFailed }
    }

    func exportHealthData(options: ExportOptions = .default) async throws -> Data {
        let local = LocalUserService.shared
        guard !isExporting, !local.isLoading else { throw ExportError.dataCollectionFailed }
        let generation = local.eraseGeneration
        isExporting = true
        exportProgress = 0
        defer { isExporting = false; exportProgress = 0 }
        try await verifyUserIdentity()
        try Task.checkCancellation()
        guard generation == local.eraseGeneration, !local.isLoading else { throw ExportError.dataCollectionFailed }
        let report = try await collect(options: options)
        try Task.checkCancellation()
        guard generation == local.eraseGeneration, !local.isLoading else { throw ExportError.dataCollectionFailed }
        exportProgress = 0.5
        let result: Data
        switch options.format {
        case .csv: result = report.csv()
        case .json, .summary:
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            result = try encoder.encode(report)
        case .pdf: result = renderPDF(report)
        }
        exportProgress = 1
        return result
    }

    private func collect(options: ExportOptions) async throws -> HealthcareReport {
        let owner = LocalUserService.currentProfileId
        let range = options.dateRange
        var rows: [HealthcareReportRow] = []
        var scope: [String] = []
        let isSummary = options.format == .summary
        // Anonymization always suppresses free text, even if private details
        // were requested. Structured journal fields remain potentially identifying.
        let notesAllowed = options.includePrivateData && !options.anonymizeData && !isSummary
        func append(_ date: Date?, _ category: String, _ details: String, _ notes: String? = nil) {
            rows.append(.init(date: date, category: category, details: details,
                              notes: notesAllowed ? notes : nil))
        }
        let meals: [Meal]
        if options.includeMealData || options.includeNutritionData {
            meals = try await mealRepository.fetchMealsForDateRange(startDate: range.lowerBound,
                endDate: range.upperBound, userId: owner).deduplicatedKeepingNewest()
                .filter { range.contains($0.date) }
        } else { meals = [] }

        if options.includeMealData {
            scope.append("Meals")
            append(nil, "Meal summary", "\(meals.count) recorded meals")
            if !isSummary {
                for meal in meals {
                    let items = meal.foodItems.map { item in
                        var detail = "\(item.name) — \(item.quantity)"
                        if let provider = item.dataProvider { detail += " · Food data: " + provider.rawValue }
                        if let preparation = item.preparation { detail += " · " + preparation.rawValue }
                        if !item.ingredients.isEmpty { detail += " · Recorded ingredients: " + item.ingredients.joined(separator: ", ") }
                        return detail
                    }
                    append(meal.date, "Meal", ([meal.type.rawValue.capitalized] + items).joined(separator: "\n"), meal.notes)
                }
            }
        }

        var bowel: [Symptom] = []
        var general: [GeneralSymptomEntry] = []
        if options.includeSymptomData {
            scope.append("Bowel records, digestive symptoms, daily discomfort")
            bowel = try await symptomRepository.fetchSymptomsForDateRange(startDate: range.lowerBound,
                endDate: range.upperBound, userId: owner).deduplicatedKeepingNewest()
                .filter { range.contains($0.date) }
            let wellness = try WellnessJournalStore.shared.load()
            general = wellness.symptoms.filter { $0.isValid && range.contains($0.date) }
            let ratings = wellness.checkIns.filter { $0.isValid && range.contains($0.date) }
            append(nil, "Symptom summary", "\(bowel.count) bowel records; \(general.count) independent symptom records; \(ratings.count) daily check-ins")
            if !ratings.isEmpty {
                let mean = Double(ratings.map(\.discomfort).reduce(0, +)) / Double(ratings.count)
                append(nil, "Daily discomfort summary", "Mean recorded rating \(mean.formatted(.number.precision(.fractionLength(1))))/10 across \(ratings.count) check-ins; missing days are not zero.")
            }
            if !isSummary {
                for entry in bowel {
                    append(entry.date, "Bowel record", "Bristol type \(entry.stoolType.rawValue); pain \(entry.painLevel.rawValue)/3; urgency \(entry.urgencyLevel.rawValue)/3", entry.notes)
                }
                for entry in general {
                    append(entry.date, "Digestive symptom", "\(entry.kind.rawValue); severity \(entry.severity)/10", entry.notes)
                }
                for entry in ratings {
                    append(entry.date, "Daily discomfort", "\(entry.discomfort)/10", entry.notes)
                }
            }
        }

        if options.includeMedicationData {
            scope.append("Listed medications and recorded doses")
            let medications = try await MedicationRepository.shared.fetchAllMedications(userId: owner)
                .filter { $0.startDate <= range.upperBound && ($0.endDate ?? .distantFuture) >= range.lowerBound }
            let doses = try await MedicationDoseRepository.shared.fetchDosesForDateRange(startDate: range.lowerBound,
                endDate: range.upperBound, userId: owner).filter { range.contains($0.dateTaken) }
            append(nil, "Medication summary", "\(medications.count) listed medications overlapping period; \(Set(doses.map(\.id)).count) recorded dose entries")
            if !isSummary {
                for record in medications {
                    let amount = record.dosage.amount > 0 && record.dosage.amount.isFinite
                        ? record.dosage.formatted : "amount not recorded"
                    append(record.startDate, "Listed medication (not a dose)",
                        "\(record.name); \(amount); \(record.dosage.frequency.displayName)", record.notes)
                }
                var seen = Set<String>()
                for dose in doses where seen.insert(dose.id).inserted {
                    let amount = dose.dosageAmount.isFinite && dose.dosageAmount > 0
                        ? MedicationAmount.format(dose.dosageAmount) + " " + dose.dosageUnit : "amount not recorded"
                    append(dose.dateTaken, "Recorded medication dose", "\(dose.medicationName); \(amount)", dose.notes)
                }
            }
        }

        if options.includeNutritionData {
            scope.append("Recorded nutrient totals")
            for row in NutrientIntakeCalculator.totals(meals: meals) {
                let total = row.total.map { $0.formatted(.number.precision(.significantDigits(1...6))) + " " + row.nutrient.unit } ?? "unavailable"
                append(nil, "Nutrient observation", "\(row.nutrient.rawValue): \(total); \(row.itemsWithValues)/\(row.itemCount) food items with usable values; \(row.daysWithValues)/\(row.loggedDays) logged days.")
            }
        }

        if options.includeProfileContext {
            scope.append("Current user-reported conditions and restrictions")
            let conditions = try LocalStorageService.shared.readPrivateData(type: "digestiveConditions",
                id: owner, as: DigestiveConditionProfile.self) ?? DigestiveConditionProfile()
            let restrictions = try LocalStorageService.shared.readPrivateData(type: "dietaryProfile",
                id: owner, as: [DietaryRestriction].self) ?? []
            append(nil, "Profile context", "Current profile, not a dated clinical diagnosis: \(conditions.entries.count) reported conditions; \(restrictions.count) recorded restrictions.")
            if !isSummary {
                for condition in conditions.entries {
                    append(nil, "Reported condition", "\(condition.condition.rawValue); \(condition.status.rawValue)")
                }
                for restriction in restrictions {
                    append(nil, "Recorded restriction", "\(restriction.food); \(restriction.kind.rawValue)")
                }
            }
        }

        if options.includeDietaryAdjustments {
            scope.append("User-chosen dietary adjustments")
            let plans = try LocalStorageService.shared.readPrivateData(type: "dietaryAdjustments",
                id: owner, as: [DietaryAdjustmentPlan].self) ?? []
            let included = plans.filter { plan in
                plan.startDay <= range.upperBound &&
                (plan.stoppedAt ?? .distantFuture) >= range.lowerBound &&
                (plan.startDay >= range.lowerBound || plan.isActive(on: range.lowerBound) ||
                    plan.checkIns.contains { range.contains($0.day) })
            }
            append(nil, "Adjustment summary", "\(included.count) recorded dietary adjustments overlapping the period.")
            if !isSummary {
                for plan in included {
                    let ratings = plan.checkIns.filter { range.contains($0.day) && (0...10).contains($0.severity) }
                    append(plan.startDay, "Dietary adjustment", "User-chosen observation. \(ratings.count) ratings within selected period. Description is included only with private notes.", plan.description)
                    for rating in ratings {
                        let phase = plan.phase(for: rating.day)?.rawValue ?? "Unspecified phase"
                        append(rating.day, "Adjustment check-in", "\(phase); recorded discomfort \(rating.severity)/10")
                    }
                }
            }
        }

        if options.includeMealData && options.includeSymptomData {
            scope.append("Descriptive meal and compound observations")
            let cutoff = min(range.upperBound, Date.now)
            let window = MealObservationWindow.delayed.seconds
            for row in FoodExposureCalculator.calculate(meals: meals, symptoms: bowel,
                observationEnd: cutoff, window: window, generalSymptoms: general) {
                append(nil, "Food observation (2–8 h)", "\(row.foodName): \(row.mealsWithReportedSymptoms)/\(row.observedMealCount) completed meal windows with a report; \(row.overlappingMealCount) overlapping windows.")
            }
            for row in CompoundExposureCatalog.evidence(meals: meals, symptoms: bowel,
                observationEnd: cutoff, window: window, generalSymptoms: general) {
                append(nil, "Possible compound observation (2–8 h)", "\(row.foodName): \(row.mealsWithReportedSymptoms)/\(row.observedMealCount) completed meal windows with a report; \(row.overlappingMealCount) overlapping windows.")
            }
        }

        guard owner == LocalUserService.currentProfileId, !LocalUserService.shared.isLoading else {
            throw ExportError.dataCollectionFailed
        }
        return HealthcareReport(periodStart: range.lowerBound, periodEnd: range.upperBound,
            scope: scope,
            limitations: [
                "Patient-entered records, not verified clinical findings. Missing entries do not establish absence, tolerance or complete nutrient intake.",
                "Listed medication instructions are distinct from recorded doses. Earlier dose records may reflect listed rather than independently confirmed amounts.",
                "Meal and compound observations are descriptive associations using completed 2–8 hour windows; they do not establish causation, allergy, or medication interactions.",
                "No diagnosis, nutrient deficiency determination, treatment change or food safety clearance is provided.",
                notesAllowed ? "Private notes included as requested." : "Private notes omitted.",
                "Direct profile identifiers are omitted. Dates, food and medication names may still identify a person; this report is not guaranteed anonymous."
            ],
            rows: rows)
    }

    /// Paginate all selected rows, including long notes, rather than silently
    /// limiting the export to the first few records.
    private func renderPDF(_ report: HealthcareReport) -> Data {
        let bounds = CGRect(x: 0, y: 0, width: 612, height: 792)
        let margin: CGFloat = 42
        let width = bounds.width - margin * 2
        let bottom = bounds.height - margin
        let font = UIFont.systemFont(ofSize: 11)
        let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: UIColor.black]
        let renderer = UIGraphicsPDFRenderer(bounds: bounds)
        return renderer.pdfData { context in
            var y = margin
            var page = 0
            func newPage() {
                context.beginPage()
                page += 1
                ("GutCheck | Digestive health report — page \(page)" as NSString)
                    .draw(at: CGPoint(x: margin, y: margin), withAttributes: [
                        .font: UIFont.boldSystemFont(ofSize: 14), .foregroundColor: UIColor.black
                    ])
                y = margin + 32
            }
            func write(_ text: String) {
                let storage = NSTextStorage(string: text + "\n", attributes: attrs)
                let manager = NSLayoutManager()
                let container = NSTextContainer(size: CGSize(width: width, height: .greatestFiniteMagnitude))
                container.lineFragmentPadding = 0
                manager.addTextContainer(container)
                storage.addLayoutManager(manager)
                manager.ensureLayout(for: container)
                let glyphs = manager.glyphRange(for: container)
                manager.enumerateLineFragments(forGlyphRange: glyphs) { _, used, _, glyphRange, _ in
                    let lineHeight = max(font.lineHeight, used.height)
                    if y + lineHeight > bottom { newPage() }
                    let offset = CGPoint(x: margin, y: y - used.minY)
                    manager.drawBackground(forGlyphRange: glyphRange, at: offset)
                    manager.drawGlyphs(forGlyphRange: glyphRange, at: offset)
                    y += lineHeight
                }
                y += 8
            }
            newPage()
            write("Period: \(report.periodStart.formatted(.export)) – \(report.periodEnd.formatted(.export))")
            write("Included: " + report.scope.joined(separator: "; "))
            for limitation in report.limitations { write(limitation) }
            for row in report.rows {
                write([row.date?.formatted(.export), row.category, row.details, row.notes].compactMap { $0 }.joined(separator: "\n"))
            }
        }
    }
}

// MARK: - Errors

enum ExportError: LocalizedError {
    case pdfGenerationFailed
    case dataCollectionFailed
    case biometricAuthUnavailable
    case biometricAuthFailed

    var errorDescription: String? {
        switch self {
        case .pdfGenerationFailed:
            return "Failed to generate PDF report"
        case .dataCollectionFailed:
            return "Failed to collect export data"
        case .biometricAuthUnavailable:
            return "Biometric authentication is not available on this device. Please set up Face ID, Touch ID, or a device passcode."
        case .biometricAuthFailed:
            return "Authentication failed. Please try again to export your health data."
        }
    }
}

// MARK: - Extensions

extension FormatStyle where Self == Date.FormatStyle {
    /// Medium date with a short time, used throughout the exported report.
    ///
    /// A value type rather than the shared `DateFormatter` this replaced:
    /// export runs off the main actor, and a mutable formatter reachable from
    /// several places is the pattern that already bit the formatting services.
    ///
    /// Declared on the protocol rather than on `Date.FormatStyle` so that
    /// `date.formatted(.export)` resolves — the leading-dot shorthand looks
    /// the static up through `FormatStyle`, not through the concrete type.
    static var export: Date.FormatStyle {
        Date.FormatStyle(date: .abbreviated, time: .shortened)
    }
}
