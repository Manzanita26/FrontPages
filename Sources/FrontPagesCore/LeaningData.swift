import Foundation

/// A source of political-leaning ratings. Each source's own labels map to our three tags
/// (see "Political leaning methodology" in the README).
public enum RatingSource: String, CaseIterable, Hashable {
    case allSides = "AllSides"
    case adFontes = "Ad Fontes Media"

    public var shortName: String {
        switch self {
        case .allSides: "AllSides"
        case .adFontes: "Ad Fontes"
        }
    }

    /// "RIGHT-CENTER (2.9)" -> "RIGHT-CENTER": labels are matched case-insensitively and ignore a trailing score.
    static func normalized(_ text: String) -> String {
        var t = text.uppercased()
        if let r = t.range(of: " (") { t = String(t[..<r.lowerBound]) }
        return t.trimmingCharacters(in: .whitespaces)
    }

    /// Maps the source's own rating label to a tag; nil for a label we don't map (so nothing is guessed).
    public func tag(forRating text: String) -> Leaning? {
        switch (self, Self.normalized(text)) {
        case (.allSides, "LEFT"), (.allSides, "LEAN LEFT"): .liberal
        case (.allSides, "CENTER"): .centrist
        case (.allSides, "LEAN RIGHT"), (.allSides, "RIGHT"): .conservative
        // Ad Fontes labels (no paper is tagged from Ad Fontes yet; mapping documented for future entries).
        case (.adFontes, "MOST EXTREME LEFT"), (.adFontes, "HYPER-PARTISAN LEFT"), (.adFontes, "SKEWS LEFT"): .liberal
        case (.adFontes, "MIDDLE"), (.adFontes, "BALANCED"): .centrist
        case (.adFontes, "SKEWS RIGHT"), (.adFontes, "HYPER-PARTISAN RIGHT"), (.adFontes, "MOST EXTREME RIGHT"): .conservative
        default: nil
        }
    }
}

/// One source's rating of one outlet: what it said, where, and when it was checked.
public struct LeaningEvidence: Hashable {
    public let source: RatingSource
    /// The rating text exactly as the source labels it, e.g. "Lean Left" or "Right-Center".
    public let ratingText: String
    /// ISO date (YYYY-MM-DD) the page was checked.
    public let checked: String
    public let url: URL
    /// How the rating was collected, when that matters for trust (nil = read by the maintainer's tooling directly).
    public let note: String?

    public init(source: RatingSource, ratingText: String, checked: String, url: URL, note: String? = nil) {
        self.source = source
        self.ratingText = ratingText
        self.checked = checked
        self.url = url
        self.note = note
    }

    public var tag: Leaning? { source.tag(forRating: ratingText) }

    /// The tag a set of ratings supports: all agree -> that tag; none -> Unrated; any disagreement -> Unrated.
    public static func leaning(from evidence: [LeaningEvidence]) -> Leaning {
        let tags = Set(evidence.compactMap(\.tag))
        return tags.count == 1 ? tags.first! : .unrated
    }

    /// True when two or more sources rated the outlet and disagree (the paper stays Unrated).
    public static func conflict(in evidence: [LeaningEvidence]) -> Bool {
        Set(evidence.compactMap(\.tag)).count > 1
    }
}

/// Leaning data. Only AllSides and Ad Fontes Media are used, and a paper appears only if the
/// source rated that exact outlet (not a sister paper, another edition or a website brand). Never fill gaps from memory.
public enum LeaningData {
    public static let allSidesChecked = "2026-10-28"
    static let allSidesBase = "https://www.allsides.com/"

    /// AllSides: id -> (rating text, path on allsides.com).
    public static let allSides: [String: (String, String)] = [
        "ny_nyt": ("Lean Left", "news-source/new-york-times-news-media-bias"),
        "wsj": ("Center", "news-source/wall-street-journal-media-bias"),
        "usat": ("Lean Left", "news-source/usa-today-media-bias"),
        "ca_lat": ("Lean Left", "news-source/los-angeles-times-media-bias"),
        "il_ct": ("Center", "news-source/chicago-tribune-media-bias"),
        "ma_bg": ("Left", "news-source/boston-globe-media-bias"),
        "pa_pi": ("Lean Left", "news-source/philadelphia-inquirer-media-bias"),
        "tx_dmnhn": ("Center", "news-source/dallas-morning-news-media-bias"),
        "ga_ajc": ("Lean Left", "news-source/atlanta-journal-constitution"),
        "fl_mh": ("Lean Left", "news-source/miami-herald"),
        "fl_times": ("Center", "news-source/tampa-bay-times-media-bias"),
        "mn_st": ("Lean Left", "news-source/star-tribune-media-bias"),
        "ca_sfc": ("Left", "news-source/san-francisco-chronicle-media-bias"),
        "mi_dfp": ("Lean Left", "news-source/detroit-free-press-media-bias"),
        "ny_dn": ("Left", "news-source/new-york-daily-news-media-bias"),
        "dc_wt": ("Lean Right", "news-source/washington-times-media-bias"),
        "ca_ocr": ("Lean Right", "news-source/orange-county-register-media-bias"),
        "dc_hill": ("Center", "news-source/hill-media-bias"),
        "ca_dn": ("Center", "news-source/los-angeles-daily-news-media-bias"),
        "ca_mn": ("Lean Left", "news-source/san-jose-mercury-news-media-bias"),
        "ca_sb": ("Lean Left", "news-source/sacramento-bee"),
        "nh_ul": ("Center", "news-source/union-leader"),
        "il_cst": ("Lean Left", "news-source/chicago-sun-times"),
        "tx_hc": ("Center", "news-source/houston-chronicle-media-bias"),
        "wa_st": ("Center", "news-source/seattle-times-media-bias"),
        "ny_nd": ("Center", "news-source/newsday-media-bias"),
        "or_to": ("Center", "news-source/oregonian-media-bias"),
        "tx_saen": ("Center", "news-source/san-antonio-express-news-media-bias"),
        "fl_os": ("Center", "news-source/orlando-sentinel-media-bias"),
        "dc_ss": ("Center", "news-source/stars-and-stripes-media-bias"),
        "ny_rdc": ("Center", "news-source/democrat-and-chronicle-media-bias"),
        "ca_sdut": ("Lean Left", "news-source/san-diego-union-tribune-media-bias"),
        "mo_slpd": ("Center", "news-source/st-louis-post-dispatch-media-bias"),
        "oh_cpd": ("Center", "news-source/cleveland-plain-dealer-media-bias"),
        "ny_bn": ("Center", "news-source/buffalo-news-media-bias"),
        "ny_tu": ("Center", "news-source/times-union-media-bias"),
        "ca_lo": ("Left", "news-source/la-opinion-media-bias"),
        "ca_db": ("Center", "news-source/daily-breeze-media-bias"),
        "ca_pt": ("Center", "news-source/long-beach-press-telegram-media-bias"),
        "ca_ebt": ("Lean Left", "news-source/east-bay-times-media-bias"),
        "ca_pe": ("Lean Right", "news-source/press-enterprise-media-bias"),
        "il_dh": ("Center", "news-source/daily-herald-media-bias"),
        "tx_fwst": ("Center", "news-source/fort-worth-star-telegram-media-bias"),
        "tx_aashn": ("Center", "news-source/austin-american-statesman-media-bias"),
        "fl_ss": ("Center", "news-source/sun-sentinel-media-bias"),
        "fl_ftu": ("Center", "news-source/florida-times-union-media-bias"),
        "mn_pp": ("Center", "news-source/pioneer-press-media-bias"),
        "mo_kcs": ("Center", "news-source/kansas-city-star-media-bias"),
        "oh_cd": ("Center", "news-source/columbus-dispatch-media-bias"),
        "oh_ce": ("Center", "news-source/cincinnati-enquirer-media-bias"),
        "mi_dn": ("Center", "news-source/detroit-news"),
        "nc_no": ("Center", "news-source/news-observer-media-bias"),
        "pa_ppg": ("Center", "news-source/pittsburgh-post-gazette-media-bias"),
        "ky_cj": ("Lean Left", "news-source/courier-journal"),
        "in_is": ("Center", "news-source/indystar-media-bias"),
        "wi_mjs": ("Center", "news-source/milwaukee-journal-sentinel-media-bias"),
        "ne_owh": ("Center", "news-source/omaha-world-herald-media-bias"),
        "tn_tt": ("Center", "news-source/tennessean-media-bias"),
        "tn_ca": ("Lean Left", "news-source/commercial-appeal-media-bias"),
        "ct_hc": ("Center", "news-source/hartford-courant-media-bias"),
        "ri_pj": ("Center", "news-source/providence-journal-media-bias"),
        "ok_dok": ("Center", "news-source/oklahoman-media-bias"),
        "co_tg": ("Center", "news-source/colorado-springs-gazette"),
        "id_is": ("Center", "news-source/idaho-statesman-media-bias"),
        "va_rtd": ("Lean Right", "news-source/richmond-times-dispatch"),
        "me_pph": ("Center", "news-source/portland-press-herald-media-bias"),
        "sc_ts": ("Center", "news-source/state-media-bias"),
        "ar_adg": ("Left", "news-source/arkansas-democrat-gazette"),
        "ks_we": ("Center", "news-source/wichita-eagle-media-bias"),
        "ia_dr": ("Center", "news-source/desmoines-register"),
        "sd_sfal": ("Center", "news-source/argus-leader-media-bias"),
        "nm_sfnm": ("Center", "news-source/santa-fe-new-mexican-media-bias"),
        "can_tgam": ("Center", "news-source/globe-and-mail-media-bias"),
        "can_ts": ("Center", "news-source/toronto-star-media-bias"),
        "can_np": ("Lean Right", "news-source/national-post-media-bias"),
        "irl_it": ("Center", "news-source/irish-times-media-bias"),
        "isr_ha": ("Lean Left", "news-source/haaretz-media-bias"),
        "isr_jp": ("Center", "news-source/jerusalem-post-media-bias"),
        "mex_eu": ("Left", "blog/how-spanish-and-english-media-cover-immigration-differently"),
    ]

    /// Ad Fontes Media: no paper has an exact-outlet page (checked against its full list of sources with individual pages).
    public static let adFontes: [String: (String, String)] = [:]

    public static func evidence(for id: String) -> [LeaningEvidence] {
        var out: [LeaningEvidence] = []
        if let (text, path) = allSides[id], let url = URL(string: allSidesBase + path) {
            out.append(LeaningEvidence(source: .allSides, ratingText: text, checked: allSidesChecked, url: url))
        }
        return out
    }
}
