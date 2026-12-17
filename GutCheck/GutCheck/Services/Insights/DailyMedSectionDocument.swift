import Foundation

enum DailyMedSectionKind: String, CaseIterable, Identifiable {
    case boxedWarning = "34066-1"
    case contraindications = "34070-3"
    case warnings = "43685-7"
    case adverseReactions = "34084-4"
    case interactions = "34073-7"
    case clinicalPharmacology = "34090-1"

    var id: String { rawValue }
    var title: String {
        switch self {
        case .boxedWarning: return "Boxed warning"
        case .contraindications: return "Contraindications"
        case .warnings: return "Warnings and precautions"
        case .adverseReactions: return "Adverse reactions"
        case .interactions: return "Drug interactions"
        case .clinicalPharmacology: return "Clinical pharmacology and mechanism of action"
        }
    }
}

struct DailyMedSection: Identifiable, Equatable {
    let kind: DailyMedSectionKind
    /// Nil means the complete original section must be read at the source.
    let plainNarrative: String?
    var id: String { kind.rawValue }
}

struct DailyMedSectionDocument: Equatable {
    let setID: UUID
    let version: String
    let sections: [DailyMedSection]

    static func parse(_ data: Data, expectedSetID: UUID, expectedVersion: String) throws -> Self {
        guard data.count <= 8_000_000,
              let xml = String(data: data, encoding: .utf8),
              !xml.localizedCaseInsensitiveContains("<!DOCTYPE"),
              !xml.localizedCaseInsensitiveContains("<!ENTITY")
        else { throw DailyMedReferenceError.invalidResponse }

        let reader = SPLSectionReader()
        let parser = XMLParser(data: data)
        parser.shouldProcessNamespaces = true
        parser.shouldResolveExternalEntities = false
        parser.delegate = reader
        guard parser.parse(), !reader.invalid, reader.setID == expectedSetID,
              reader.version == expectedVersion else {
            throw DailyMedReferenceError.invalidResponse
        }
        return Self(setID: expectedSetID, version: expectedVersion, sections: reader.sections)
    }
}

/// FDA SPL LOINC headings:
/// https://www.fda.gov/industry/structured-product-labeling-resources/section-headings-loinc
/// Only complete, simple narrative sections can be shown natively. Tables,
/// footnotes, graphics, linked text, subsections and unsupported markup fall
/// back to the full official label rather than risk removing clinical context.
private final class SPLSectionReader: NSObject, XMLParserDelegate {
    private struct Frame {
        let depth: Int
        var kind: DailyMedSectionKind?
        var narrative = ""
        var textDepth: Int?
        var sawText = false
        var complex = false
    }

    private var elements: [String] = []
    private var frames: [Frame] = []
    private var found: [DailyMedSectionKind: DailyMedSection] = [:]
    private var duplicateKinds = Set<DailyMedSectionKind>()
    var setID: UUID?
    var version: String?
    var invalid = false

    var sections: [DailyMedSection] {
        DailyMedSectionKind.allCases.compactMap { kind in
            guard let section = found[kind] else { return nil }
            return duplicateKinds.contains(kind) ? DailyMedSection(kind: kind, plainNarrative: nil) : section
        }
    }

    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?,
                qualifiedName qName: String?, attributes attributeDict: [String: String]) {
        elements.append(elementName)
        let depth = elements.count
        if depth > 100 || (depth == 1 && (elementName != "document" || namespaceURI != "urn:hl7-org:v3")) {
            invalid = true
            parser.abortParsing()
            return
        }

        if depth == 2 && elementName == "setId" {
            setID = attributeDict["root"].flatMap(UUID.init(uuidString:))
        }
        if depth == 2 && elementName == "versionNumber" {
            version = attributeDict["value"]
        }
        if elementName == "section" {
            if !frames.isEmpty { frames[frames.count - 1].complex = true }
            frames.append(Frame(depth: depth))
            return
        }

        guard let last = frames.indices.last else { return }
        if depth == frames[last].depth + 1 {
            if elementName == "code", namespaceURI == "urn:hl7-org:v3",
               Array(elements.prefix(5)) == ["document", "component", "structuredBody", "component", "section"],
               frames[last].depth == 5, attributeDict["codeSystem"] == "2.16.840.1.113883.6.1" {
                frames[last].kind = attributeDict["code"].flatMap(DailyMedSectionKind.init(rawValue:))
            } else if elementName == "text" {
                if frames[last].sawText || !attributeDict.isEmpty { frames[last].complex = true }
                frames[last].sawText = true
                frames[last].textDepth = depth
            }
        } else if let textDepth = frames[last].textDepth, depth > textDepth {
            // Inline emphasis/content attributes may carry special semantics.
            // Reject unsupported formatting rather than omit it.
            if namespaceURI == "urn:hl7-org:v3" && (elementName == "paragraph" || elementName == "br") {
                if !attributeDict.isEmpty { frames[last].complex = true }
                frames[last].narrative.append("\n")
            } else {
                frames[last].complex = true
            }
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        guard let last = frames.indices.last, frames[last].textDepth != nil else { return }
        frames[last].narrative.append(string)
        if frames[last].narrative.count > 100_000 { frames[last].complex = true }
    }

    func parser(_ parser: XMLParser, foundCDATA CDATABlock: Data) {
        if let last = frames.indices.last, frames[last].textDepth != nil {
            frames[last].complex = true
        }
    }

    func parser(_ parser: XMLParser, didEndElement elementName: String,
                namespaceURI: String?, qualifiedName qName: String?) {
        let depth = elements.count
        if let last = frames.indices.last {
            if frames[last].textDepth == depth {
                frames[last].textDepth = nil
            } else if frames[last].textDepth != nil && elementName == "paragraph" {
                frames[last].narrative.append("\n")
            }
            if elementName == "section", frames[last].depth == depth {
                let frame = frames.removeLast()
                if let kind = frame.kind {
                    let text = frame.narrative.trimmingCharacters(in: .whitespacesAndNewlines)
                    if found[kind] != nil { duplicateKinds.insert(kind) }
                    found[kind] = DailyMedSection(kind: kind, plainNarrative: frame.complex || text.isEmpty ? nil : text)
                }
            }
        }
        if !elements.isEmpty { elements.removeLast() }
    }
}
