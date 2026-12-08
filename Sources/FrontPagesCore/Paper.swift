import Foundation

public enum Leaning: String, Codable, CaseIterable, Hashable {
    case conservative, liberal, centrist, unrated

    public var label: String {
        switch self {
        case .conservative: "Conservative"
        case .liberal: "Liberal"
        case .centrist: "Centrist"
        case .unrated: "Unrated"
        }
    }
}

public struct Paper: Identifiable, Hashable {
    public let id: String
    public let name: String
    public let city: String
    public let country: String
    public let region: String
    public let isDefault: Bool
    /// The ratings behind `leaning`. Empty means no source rated this exact outlet.
    public var evidence: [LeaningEvidence] = []

    /// Derived from `evidence`, so a tag can never exist without its sources; sources that disagree give Unrated.
    public var leaning: Leaning { LeaningEvidence.leaning(from: evidence) }

    /// Two or more sources rated this outlet and disagree.
    public var hasConflict: Bool { LeaningEvidence.conflict(in: evidence) }

    /// "City, Country" label used when the same city name could be ambiguous.
    public var cityKey: String { "\(city), \(country)" }
}
