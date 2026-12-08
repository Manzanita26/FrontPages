import Foundation

/// Bundled lookup table of papers. IDs were taken from frontpages.freedomforum.org (sitemap) and spot-checked
/// against the image CDN. Political-leaning tags are not written here: they are derived from `LeaningData`
/// (LeaningData.swift), which stores each source's rating text, page URL and check date for every tagged paper.
/// Papers that stopped publishing covers (nv_lvrj, lux_lw as of Oct 2026) were dropped.
public enum Catalog {
    public static let all: [Paper] = (us + canada + latinAmerica + europe + middleEast + africa + asia + oceania).map {
        var paper = $0
        paper.evidence = LeaningData.evidence(for: paper.id)
        return paper
    }

    public static let defaultIDs: Set<String> = Set(all.filter(\.isDefault).map(\.id))

    public static let byID: [String: Paper] = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })

    public static let regions: [String] = ["North America", "Latin America", "Europe", "Middle East", "Africa", "Asia", "Oceania"]

    private static let USA = "United States"

    private static func P(_ id: String, _ name: String, _ city: String, _ country: String, _ region: String,
                          def: Bool = false) -> Paper {
        Paper(id: id, name: name, city: city, country: country, region: region, isDefault: def)
    }
    private static func US(_ id: String, _ name: String, _ city: String, def: Bool = false) -> Paper {
        P(id, name, city, USA, "North America", def: def)
    }
    private static func CA(_ id: String, _ name: String, _ city: String) -> Paper {
        P(id, name, city, "Canada", "North America")
    }
    private static func LA(_ id: String, _ name: String, _ city: String, _ country: String) -> Paper {
        P(id, name, city, country, "Latin America")
    }
    private static func EU(_ id: String, _ name: String, _ city: String, _ country: String) -> Paper {
        P(id, name, city, country, "Europe")
    }

    static let us: [Paper] = [
        // Defaults (top ~30)
        US("ny_nyt", "The New York Times", "New York", def: true),
        US("wsj", "The Wall Street Journal", "New York", def: true),
        US("usat", "USA Today", "McLean", def: true),
        US("ca_lat", "Los Angeles Times", "Los Angeles", def: true),
        US("il_ct", "Chicago Tribune", "Chicago", def: true),
        US("ma_bg", "The Boston Globe", "Boston", def: true),
        US("pa_pi", "The Philadelphia Inquirer", "Philadelphia", def: true),
        US("tx_dmnhn", "The Dallas Morning News", "Dallas", def: true),
        US("tx_hc", "Houston Chronicle", "Houston", def: true),
        US("ga_ajc", "The Atlanta Journal-Constitution", "Atlanta", def: true),
        US("fl_mh", "The Miami Herald", "Miami", def: true),
        US("fl_times", "Tampa Bay Times", "St. Petersburg", def: true),
        US("mn_st", "Star Tribune", "Minneapolis", def: true),
        US("wa_st", "The Seattle Times", "Seattle", def: true),
        US("az_ar", "The Arizona Republic", "Phoenix", def: true),
        US("ca_sfc", "San Francisco Chronicle", "San Francisco", def: true),
        US("ca_sdut", "The San Diego Union-Tribune", "San Diego", def: true),
        US("mo_slpd", "St. Louis Post-Dispatch", "St. Louis", def: true),
        US("oh_cpd", "The Plain Dealer", "Cleveland", def: true),
        US("mi_dfp", "Detroit Free Press", "Detroit", def: true),
        US("nj_sl", "The Star-Ledger", "Newark", def: true),
        US("ny_dn", "Daily News", "New York", def: true),
        US("ny_nd", "Newsday", "Long Island", def: true),
        US("dc_wt", "The Washington Times", "Washington", def: true),
        US("nc_co", "The Charlotte Observer", "Charlotte", def: true),
        US("or_to", "The Oregonian", "Portland", def: true),
        US("tx_saen", "San Antonio Express-News", "San Antonio", def: true),
        US("fl_os", "Orlando Sentinel", "Orlando", def: true),
        US("il_cst", "Chicago Sun-Times", "Chicago", def: true),
        US("ca_ocr", "The Orange County Register", "Santa Ana", def: true),
        // More US papers
        US("dc_hill", "The Hill", "Washington"),
        US("dc_ss", "Stars and Stripes", "Washington"),
        US("ny_etcny", "The Epoch Times (Chinese, New York)", "New York"),
        US("ny_edlp", "El Diario - La Prensa", "New York"),
        US("ny_wjny", "World Journal - New York", "New York"),
        US("ny_sia", "Staten Island Advance", "New York"),
        US("ny_bn", "The Buffalo News", "Buffalo"),
        US("ny_tu", "Times Union", "Albany"),
        US("ny_rdc", "Rochester Democrat and Chronicle", "Rochester"),
        US("ca_dn", "Daily News (Los Angeles)", "Los Angeles"),
        US("ca_lo", "La Opinión", "Los Angeles"),
        US("ca_wjla", "World Journal - Los Angeles", "Los Angeles"),
        US("ca_db", "Daily Breeze", "Torrance"),
        US("ca_pt", "Press-Telegram", "Long Beach"),
        US("ca_mn", "The Mercury News", "San Jose"),
        US("ca_ebt", "East Bay Times", "Walnut Creek"),
        US("ca_sb", "The Sacramento Bee", "Sacramento"),
        US("ca_fb", "The Fresno Bee", "Fresno"),
        US("ca_pe", "The Press-Enterprise", "Riverside"),
        US("ca_ds", "The Desert Sun", "Palm Springs"),
        US("il_dh", "Daily Herald", "Arlington Heights"),
        US("tx_fwst", "Fort Worth Star-Telegram", "Fort Worth"),
        US("tx_aashn", "Austin American-Statesman", "Austin"),
        US("tx_ept", "El Paso Times", "El Paso"),
        US("fl_enh", "El Nuevo Herald", "Miami"),
        US("fl_ss", "Sun Sentinel", "Fort Lauderdale"),
        US("fl_pbp", "The Palm Beach Post", "West Palm Beach"),
        US("fl_ftu", "The Florida Times-Union", "Jacksonville"),
        US("mn_pp", "Pioneer Press", "St. Paul"),
        US("mo_kcs", "The Kansas City Star", "Kansas City"),
        US("oh_cd", "The Columbus Dispatch", "Columbus"),
        US("oh_ce", "The Cincinnati Enquirer", "Cincinnati"),
        US("mi_dn", "The Detroit News", "Detroit"),
        US("nc_no", "The News & Observer", "Raleigh"),
        US("pa_ppg", "Pittsburgh Post-Gazette", "Pittsburgh"),
        US("pa_trw", "Tribune-Review (Westmoreland)", "Greensburg"),
        US("ky_cj", "The Courier-Journal", "Louisville"),
        US("in_is", "The Indianapolis Star", "Indianapolis"),
        US("wi_mjs", "Milwaukee Journal Sentinel", "Milwaukee"),
        US("ne_owh", "Omaha World-Herald", "Omaha"),
        US("tn_tt", "The Tennessean", "Nashville"),
        US("tn_ca", "The Commercial Appeal", "Memphis"),
        US("la_tpnoa", "The Times-Picayune | The New Orleans Advocate", "New Orleans"),
        US("nh_ul", "Union Leader", "Manchester"),
        US("ak_adn", "Anchorage Daily News", "Anchorage"),
        US("ct_hc", "Hartford Courant", "Hartford"),
        US("ri_pj", "The Providence Journal", "Providence"),
        US("ok_dok", "The Oklahoman", "Oklahoma City"),
        US("co_tg", "The Gazette", "Colorado Springs"),
        US("id_is", "Idaho Statesman", "Boise"),
        US("va_rtd", "Richmond Times-Dispatch", "Richmond"),
        US("va_vp", "The Virginian-Pilot", "Norfolk"),
        US("me_pph", "Portland Press Herald", "Portland, ME"),
        US("sc_ts", "The State", "Columbia"),
        US("ar_adg", "Arkansas Democrat-Gazette", "Little Rock"),
        US("ms_cl", "The Clarion-Ledger", "Jackson"),
        US("ks_we", "The Wichita Eagle", "Wichita"),
        US("ia_dr", "The Des Moines Register", "Des Moines"),
        US("sd_sfal", "Argus Leader", "Sioux Falls"),
        US("nm_sfnm", "The Santa Fe New Mexican", "Santa Fe"),
    ]

    static let canada: [Paper] = [
        CA("can_tgam", "The Globe and Mail", "Toronto"),
        CA("can_ts", "Toronto Star", "Toronto"),
        CA("can_tsun", "Toronto Sun", "Toronto"),
        CA("can_np", "National Post", "Toronto"),
        CA("can_mg", "Montreal Gazette", "Montreal"),
        CA("can_jm", "Le Journal de Montréal", "Montreal"),
        CA("can_vs", "The Vancouver Sun", "Vancouver"),
        CA("can_tp", "The Province", "Vancouver"),
        CA("can_ch", "Calgary Herald", "Calgary"),
        CA("can_cs", "The Calgary Sun", "Calgary"),
        CA("can_ej", "Edmonton Journal", "Edmonton"),
        CA("can_es", "Edmonton Sun", "Edmonton"),
        CA("can_os", "The Ottawa Sun", "Ottawa"),
        CA("can_wfp", "Winnipeg Free Press", "Winnipeg"),
        CA("can_tws", "The Windsor Star", "Windsor"),
    ]

    static let latinAmerica: [Paper] = [
        LA("mex_eu", "El Universal", "Mexico City", "Mexico"),
        LA("mex_ref", "Reforma", "Mexico City", "Mexico"),
        LA("mex_lrdm", "La Razón de México", "Mexico City", "Mexico"),
        LA("mex_inf", "El Informador", "Guadalajara", "Mexico"),
        LA("mex_pm", "Milenio Jalisco", "Guadalajara", "Mexico"),
        LA("mex_mddm", "Milenio Monterrey", "Monterrey", "Mexico"),
        LA("arg_cla", "Clarín", "Buenos Aires", "Argentina"),
        LA("bra_fdsp", "Folha de S. Paulo", "São Paulo", "Brazil"),
        LA("bra_oe", "O Estado de S. Paulo", "São Paulo", "Brazil"),
        LA("bra_cb", "Correio Braziliense", "Brasília", "Brazil"),
        LA("chil_em", "El Mercurio", "Santiago", "Chile"),
        LA("col_vl", "Vanguardia Liberal", "Bucaramanga", "Colombia"),
        LA("pan_lep", "La Estrella de Panamá", "Panama City", "Panama"),
    ]

    static let europe: [Paper] = [
        EU("irl_it", "The Irish Times", "Dublin", "Ireland"),
        EU("irl_ie", "Irish Examiner", "Cork", "Ireland"),
        EU("spa_lv", "La Vanguardia", "Barcelona", "Spain"),
        EU("ita_ls", "La Stampa", "Turin", "Italy"),
        EU("ger_nw", "Neue Westfälische", "Bielefeld", "Germany"),
        EU("ger_mm", "Mannheimer Morgen", "Mannheim", "Germany"),
        EU("net_dv", "de Volkskrant", "Amsterdam", "Netherlands"),
        EU("net_hp", "Het Parool", "Amsterdam", "Netherlands"),
        EU("net_hfd", "Het Financieele Dagblad", "Amsterdam", "Netherlands"),
        EU("swe_dn", "Dagens Nyheter", "Stockholm", "Sweden"),
        EU("swe_ex", "Expressen", "Stockholm", "Sweden"),
        EU("den_pol", "Politiken", "Copenhagen", "Denmark"),
        EU("aut_ds", "Der Standard", "Vienna", "Austria"),
        EU("aut_kur", "Kurier", "Vienna", "Austria"),
        EU("bel_dm", "De Morgen", "Brussels", "Belgium"),
        EU("gree_tax", "Taxydromos", "Volos", "Greece"),
        EU("cro_vl", "Večernji list", "Zagreb", "Croatia"),
        EU("slk_den", "Denník N", "Bratislava", "Slovakia"),
        EU("est_slo", "Õhtuleht", "Tallinn", "Estonia"),
        EU("rus_mp", "Moskovskaya Pravda", "Moscow", "Russia"),
    ]

    static let middleEast: [Paper] = [
        P("isr_ha", "Haaretz (English)", "Tel Aviv", "Israel", "Middle East"),
        P("isr_jp", "The Jerusalem Post", "Jerusalem", "Israel", "Middle East"),
        P("uae_gn", "Gulf News", "Dubai", "United Arab Emirates", "Middle East"),
        P("uae_tn", "The National", "Abu Dhabi", "United Arab Emirates", "Middle East"),
        P("kuw_kt", "Kuwait Times", "Kuwait City", "Kuwait", "Middle East"),
    ]

    static let africa: [Paper] = [
        P("saf_ct", "Cape Times", "Cape Town", "South Africa", "Africa"),
        P("mor_aa", "Alahdath Almaghrebia", "Casablanca", "Morocco", "Africa"),
    ]

    static let asia: [Paper] = [
        P("chi_cd", "China Daily", "Beijing", "China", "Asia"),
        P("chi_pd", "People's Daily", "Beijing", "China", "Asia"),
        P("skor_ci", "The Chosun Ilbo", "Seoul", "South Korea", "Asia"),
        P("skor_jai", "JoongAng Ilbo", "Seoul", "South Korea", "Asia"),
        P("sing_lz", "Lianhe Zaobao", "Singapore", "Singapore", "Asia"),
        P("ind_nie", "The New Indian Express", "Chennai", "India", "Asia"),
        P("pak_dawn", "Dawn", "Karachi", "Pakistan", "Asia"),
        P("phi_mb", "Manila Bulletin", "Manila", "Philippines", "Asia"),
        P("taiw_tmt", "The Merit Times", "Taipei", "Taiwan", "Asia"),
    ]

    static let oceania: [Paper] = [
        P("aus_wa", "The West Australian", "Perth", "Australia", "Oceania"),
        P("newz_dp", "The Dominion Post", "Wellington", "New Zealand", "Oceania"),
        P("fiji_ft", "The Fiji Times", "Suva", "Fiji", "Oceania"),
    ]
}
