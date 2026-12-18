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

/// Identifies a paper on Kiosko.net (`<country>/<slug>` in `https://img.kiosko.net/YYYY/MM/DD/<country>/<slug>.750.jpg`).
public struct KioskoRef: Hashable {
    public let country: String
    public let slug: String

    public init(country: String, slug: String) {
        self.country = country
        self.slug = slug
    }
}

public enum CoverSource: Hashable {
    case freedomForum
    case kiosko(KioskoRef)
}

public struct Paper: Identifiable, Hashable {
    public let id: String
    public let name: String
    public let city: String
    public let country: String
    public let region: String
    public let isDefault: Bool
    public let primarySource: CoverSource
    public let kioskoFallback: KioskoRef?
    /// The ratings behind `leaning`. Empty means no source rated this exact outlet.
    public var evidence: [LeaningEvidence] = []

    public init(id: String, name: String, city: String, country: String, region: String,
                isDefault: Bool = false, primarySource: CoverSource = .freedomForum,
                kioskoFallback: KioskoRef? = nil, evidence: [LeaningEvidence] = []) {
        self.id = id
        self.name = name
        self.city = city
        self.country = country
        self.region = region
        self.isDefault = isDefault
        self.primarySource = primarySource
        self.kioskoFallback = kioskoFallback
        self.evidence = evidence
    }

    /// Derived from `evidence`, so a tag can never exist without its sources; sources that disagree give Unrated.
    public var leaning: Leaning { LeaningEvidence.leaning(from: evidence) }

    /// Two or more sources rated this outlet and disagree.
    public var hasConflict: Bool { LeaningEvidence.conflict(in: evidence) }

    /// "City, Country" label used when the same city name could be ambiguous.
    public var cityKey: String { "\(city), \(country)" }
}
