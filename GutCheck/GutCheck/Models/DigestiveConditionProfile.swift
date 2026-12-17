import Foundation

enum DigestiveCondition: String, Codable, CaseIterable, Identifiable {
    case gastroparesis = "Gastroparesis"
    case reflux = "GERD / acid reflux"
    case ibs = "Irritable bowel syndrome (IBS)"
    case celiac = "Celiac disease"
    case lactoseIntolerance = "Lactose intolerance"
    case alphaGal = "Alpha-gal syndrome"
    case other = "Other digestive condition"

    var id: String { rawValue }

    // Prompts guide record keeping, not dietary or medication changes.
    var trackingPrompt: String {
        switch self {
        case .gastroparesis: return "Record fullness, nausea, vomiting, meal size, texture and medication timing. Review nutrition needs with your care team."
        case .reflux: return "Record heartburn or reflux, meal timing, portion size and any relevant notes about lying down."
        case .ibs: return "Record abdominal pain, bloating, bowel movements and the timing of meals. Different dietary approaches may suit different people."
        case .celiac: return "Record known ingredient restrictions and symptoms separately. If you are being evaluated for celiac disease, discuss testing before changing gluten intake."
        case .lactoseIntolerance: return "Record dairy ingredients, amounts and any lactase products actually used. Lactose intolerance and milk protein allergy are distinct."
        case .alphaGal: return "Record ingredient details and symptom timing, including delayed reports. Do not deliberately test a known or suspected allergen."
        case .other: return "Record the symptoms and details that your healthcare professional has asked you to track."
        }
    }

    var referenceURL: URL? {
        let base = "https://www.niddk.nih.gov/health-information/digestive-diseases/"
        let address: String
        switch self {
        case .gastroparesis: address = base + "gastroparesis"
        case .reflux: address = base + "acid-reflux-ger-gerd-adults"
        case .ibs: address = base + "irritable-bowel-syndrome/eating-diet-nutrition"
        case .celiac: address = base + "celiac-disease/diagnosis"
        case .lactoseIntolerance: address = base + "lactose-intolerance"
        case .alphaGal: address = "https://www.cdc.gov/alpha-gal-syndrome/about/index.html"
        case .other: return nil
        }
        return URL(string: address)
    }

    var symptomKinds: Set<DigestiveSymptomKind> {
        switch self {
        case .gastroparesis: return [.fullness, .nausea, .vomiting, .bloating, .abdominalPain]
        case .reflux: return [.reflux]
        case .ibs: return [.abdominalPain, .bloating, .gas, .urgency]
        case .celiac: return [.abdominalPain, .bloating, .nausea, .gas]
        case .lactoseIntolerance: return [.abdominalPain, .bloating, .gas, .nausea]
        case .alphaGal: return [.abdominalPain, .nausea, .vomiting]
        case .other: return []
        }
    }
}

enum ConditionReportStatus: String, Codable, CaseIterable, Identifiable {
    case clinicianDiagnosed = "Clinician-diagnosed (self-reported)"
    case underEvaluation = "Being evaluated"
    case personalConcern = "Personal concern"
    var id: String { rawValue }
}

struct DigestiveConditionEntry: Codable, Equatable, Identifiable {
    let condition: DigestiveCondition
    var status: ConditionReportStatus
    var id: String { condition.rawValue }
}

struct DigestiveConditionProfile: Codable, Equatable {
    var entries: [DigestiveConditionEntry] = []

    mutating func set(_ condition: DigestiveCondition, status: ConditionReportStatus) {
        entries.removeAll { $0.condition == condition }
        entries.append(DigestiveConditionEntry(condition: condition, status: status))
    }

    mutating func remove(_ condition: DigestiveCondition) {
        entries.removeAll { $0.condition == condition }
    }
}
