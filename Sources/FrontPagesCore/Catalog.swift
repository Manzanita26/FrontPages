import Foundation

/// Bundled lookup table of papers. Freedom Forum IDs were taken from frontpages.freedomforum.org (sitemap) and
/// spot-checked against the image CDN; additional papers (`k_*`) and backup mappings come from Kiosko.net.
/// Political-leaning tags are not written here: they are derived from `LeaningData` (LeaningData.swift), which
/// stores each source's rating text, page URL and check date for every tagged paper.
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
                          def: Bool = false, k: (String, String)? = nil) -> Paper {
        Paper(id: id, name: name, city: city, country: country, region: region, isDefault: def,
              primarySource: .freedomForum, kioskoFallback: k.map { KioskoRef(country: $0.0, slug: $0.1) })
    }
    private static func K(_ id: String, _ name: String, _ city: String, _ country: String, _ region: String,
                          _ kCountry: String, _ kSlug: String) -> Paper {
        Paper(id: id, name: name, city: city, country: country, region: region, isDefault: false,
              primarySource: .kiosko(KioskoRef(country: kCountry, slug: kSlug)))
    }
    private static func US(_ id: String, _ name: String, _ city: String, def: Bool = false,
                           k: (String, String)? = nil) -> Paper {
        P(id, name, city, USA, "North America", def: def, k: k)
    }
    private static func CA(_ id: String, _ name: String, _ city: String, k: (String, String)? = nil) -> Paper {
        P(id, name, city, "Canada", "North America", k: k)
    }
    private static func LA(_ id: String, _ name: String, _ city: String, _ country: String,
                           k: (String, String)? = nil) -> Paper {
        P(id, name, city, country, "Latin America", k: k)
    }
    private static func EU(_ id: String, _ name: String, _ city: String, _ country: String,
                           k: (String, String)? = nil) -> Paper {
        P(id, name, city, country, "Europe", k: k)
    }

    static let us: [Paper] = [
        // Defaults (top ~30)
        US("ny_nyt", "The New York Times", "New York", def: true, k: ("us", "newyork_times")),
        US("wsj", "The Wall Street Journal", "New York", def: true, k: ("us", "wsj")),
        US("usat", "USA Today", "McLean", def: true, k: ("us", "usa_today")),
        US("ca_lat", "Los Angeles Times", "Los Angeles", def: true, k: ("us", "latimes")),
        US("il_ct", "Chicago Tribune", "Chicago", def: true, k: ("us", "chicago_tribune")),
        US("ma_bg", "The Boston Globe", "Boston", def: true, k: ("us", "boston_globe")),
        US("pa_pi", "The Philadelphia Inquirer", "Philadelphia", def: true, k: ("us", "philadelphia_inquirer")),
        US("tx_dmnhn", "The Dallas Morning News", "Dallas", def: true),
        US("tx_hc", "Houston Chronicle", "Houston", def: true, k: ("us", "houston_chronicle")),
        US("ga_ajc", "The Atlanta Journal-Constitution", "Atlanta", def: true, k: ("us", "atlanta_journal_conts")),
        US("fl_mh", "The Miami Herald", "Miami", def: true),
        US("fl_times", "Tampa Bay Times", "St. Petersburg", def: true, k: ("us", "tampa_bay_times")),
        US("mn_st", "Star Tribune", "Minneapolis", def: true),
        US("wa_st", "The Seattle Times", "Seattle", def: true),
        US("az_ar", "The Arizona Republic", "Phoenix", def: true, k: ("us", "arizona_republic")),
        US("ca_sfc", "San Francisco Chronicle", "San Francisco", def: true, k: ("us", "sf_chronicle")),
        US("ca_sdut", "The San Diego Union-Tribune", "San Diego", def: true, k: ("us", "union_tribune")),
        US("mo_slpd", "St. Louis Post-Dispatch", "St. Louis", def: true, k: ("us", "st_louis_post")),
        US("oh_cpd", "The Plain Dealer", "Cleveland", def: true, k: ("us", "plain_dealer")),
        US("mi_dfp", "Detroit Free Press", "Detroit", def: true),
        US("nj_sl", "The Star-Ledger", "Newark", def: true, k: ("us", "starledger")),
        US("ny_dn", "Daily News", "New York", def: true, k: ("us", "ny_daily_news")),
        US("ny_nd", "Newsday", "Long Island", def: true, k: ("us", "newsday")),
        US("dc_wt", "The Washington Times", "Washington", def: true),
        US("nc_co", "The Charlotte Observer", "Charlotte", def: true),
        US("or_to", "The Oregonian", "Portland", def: true, k: ("us", "oregonian")),
        US("tx_saen", "San Antonio Express-News", "San Antonio", def: true),
        US("fl_os", "Orlando Sentinel", "Orlando", def: true),
        US("il_cst", "Chicago Sun-Times", "Chicago", def: true, k: ("us", "chicago_sun_times")),
        US("ca_ocr", "The Orange County Register", "Santa Ana", def: true, k: ("us", "orange_register")),
        // More US papers
        US("dc_hill", "The Hill", "Washington"),
        US("dc_ss", "Stars and Stripes", "Washington"),
        US("ny_etcny", "The Epoch Times (Chinese, New York)", "New York"),
        US("ny_edlp", "El Diario - La Prensa", "New York", k: ("us", "eldiario")),
        US("ny_wjny", "World Journal - New York", "New York"),
        US("ny_sia", "Staten Island Advance", "New York"),
        US("ny_bn", "The Buffalo News", "Buffalo"),
        US("ny_tu", "Times Union", "Albany"),
        US("ny_rdc", "Rochester Democrat and Chronicle", "Rochester"),
        US("ca_dn", "Daily News (Los Angeles)", "Los Angeles"),
        US("ca_lo", "La Opinión", "Los Angeles", k: ("us", "laopinion")),
        US("ca_wjla", "World Journal - Los Angeles", "Los Angeles"),
        US("ca_db", "Daily Breeze", "Torrance"),
        US("ca_pt", "Press-Telegram", "Long Beach"),
        US("ca_mn", "The Mercury News", "San Jose", k: ("us", "mercure_news")),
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
        US("pa_ppg", "Pittsburgh Post-Gazette", "Pittsburgh", k: ("us", "pittsburgh_post_gazette")),
        US("pa_trw", "Tribune-Review (Westmoreland)", "Greensburg", k: ("us", "tribune_review")),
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
        US("co_tg", "The Gazette", "Colorado Springs", k: ("us", "gazette")),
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
        // Kiosko US papers
        K("k_us_washington_post", "The Washington Post", "Washington", USA, "North America", "us", "washington_post"),
        K("k_us_arizona_daily_star", "Arizona Daily Star", "Tucson", USA, "North America", "us", "arizona_daily_star"),
        K("k_us_times_daily", "Times Daily", "Florence", USA, "North America", "us", "times_daily"),
    ]

    static let canada: [Paper] = [
        CA("can_tgam", "The Globe and Mail", "Toronto", k: ("ca", "ca_globe_mail")),
        CA("can_ts", "Toronto Star", "Toronto", k: ("ca", "ca_toronto_star")),
        CA("can_tsun", "Toronto Sun", "Toronto", k: ("ca", "ca_toronto_sun")),
        CA("can_np", "National Post", "Toronto", k: ("ca", "ca_national_post")),
        CA("can_mg", "Montreal Gazette", "Montreal", k: ("ca", "ca_montreal_gazette")),
        CA("can_jm", "Le Journal de Montréal", "Montreal", k: ("ca", "ca_journal_montreal")),
        CA("can_vs", "The Vancouver Sun", "Vancouver", k: ("ca", "ca_vancouver_sun")),
        CA("can_tp", "The Province", "Vancouver", k: ("ca", "ca_province")),
        CA("can_ch", "Calgary Herald", "Calgary"),
        CA("can_cs", "The Calgary Sun", "Calgary"),
        CA("can_ej", "Edmonton Journal", "Edmonton"),
        CA("can_es", "Edmonton Sun", "Edmonton"),
        CA("can_os", "The Ottawa Sun", "Ottawa"),
        CA("can_wfp", "Winnipeg Free Press", "Winnipeg", k: ("ca", "winnipeg_free_press")),
        CA("can_tws", "The Windsor Star", "Windsor"),
    ]

    static let latinAmerica: [Paper] = [
        LA("mex_eu", "El Universal", "Mexico City", "Mexico", k: ("mx", "mx_universal")),
        LA("mex_ref", "Reforma", "Mexico City", "Mexico", k: ("mx", "mx_reforma")),
        LA("mex_lrdm", "La Razón de México", "Mexico City", "Mexico", k: ("mx", "mx_razon")),
        LA("mex_inf", "El Informador", "Guadalajara", "Mexico", k: ("mx", "mx_informador")),
        LA("mex_pm", "Milenio Jalisco", "Guadalajara", "Mexico", k: ("mx", "mx_milenio_jalisco")),
        LA("mex_mddm", "Milenio Monterrey", "Monterrey", "Mexico", k: ("mx", "mx_milenio_monterrey")),
        LA("arg_cla", "Clarín", "Buenos Aires", "Argentina", k: ("ar", "ar_clarin")),
        LA("bra_fdsp", "Folha de S. Paulo", "São Paulo", "Brazil", k: ("br", "br_folha_spaulo")),
        LA("bra_oe", "O Estado de S. Paulo", "São Paulo", "Brazil", k: ("br", "br_estado_spaulo")),
        LA("bra_cb", "Correio Braziliense", "Brasília", "Brazil"),
        LA("chil_em", "El Mercurio", "Santiago", "Chile", k: ("cl", "cl_mercurio")),
        LA("col_vl", "Vanguardia Liberal", "Bucaramanga", "Colombia"),
        LA("pan_lep", "La Estrella de Panamá", "Panama City", "Panama", k: ("pa", "estrella_panama")),
        // Kiosko Latin America papers
        K("k_ar_nacion", "La Nación", "Buenos Aires", "Argentina", "Latin America", "ar", "nacion"),
        K("k_cl_tercera", "La Tercera", "Santiago", "Chile", "Latin America", "cl", "cl_tercera"),
        K("k_co_espectador", "El Espectador", "Bogotá", "Colombia", "Latin America", "co", "co_espectador"),
        K("k_co_elcolombiano", "El Colombiano", "Medellín", "Colombia", "Latin America", "co", "co_elcolombiano"),
        K("k_co_heraldo", "El Heraldo", "Barranquilla", "Colombia", "Latin America", "co", "co_heraldo"),
        K("k_pe_comercio", "El Comercio", "Lima", "Peru", "Latin America", "pe", "pe_comercio"),
        K("k_pe_republica", "La República", "Lima", "Peru", "Latin America", "pe", "pe_republica"),
        K("k_uy_elpais", "El País", "Montevideo", "Uruguay", "Latin America", "uy", "uy_elpais"),
        K("k_mx_jornada", "La Jornada", "Mexico City", "Mexico", "Latin America", "mx", "mx_jornada"),
        K("k_mx_milenio", "Milenio", "Mexico City", "Mexico", "Latin America", "mx", "mx_milenio"),
        K("k_mx_financiero", "El Financiero", "Mexico City", "Mexico", "Latin America", "mx", "mx_financiero"),
        K("k_cu_granma", "Granma", "Havana", "Cuba", "Latin America", "cu", "cu_granma"),
        K("k_pr_vocero", "El Vocero", "San Juan", "Puerto Rico", "Latin America", "pr", "vocero"),
        K("k_py_nacion", "La Nación", "Asunción", "Paraguay", "Latin America", "py", "nacion"),
        K("k_br_o_dia", "O Dia", "Rio de Janeiro", "Brazil", "Latin America", "br", "o_dia"),
        K("k_br_correio_bahia", "Correio", "Salvador", "Brazil", "Latin America", "br", "correio_bahia"),
    ]

    static let europe: [Paper] = [
        EU("irl_it", "The Irish Times", "Dublin", "Ireland", k: ("ie", "irish_times")),
        EU("irl_ie", "Irish Examiner", "Cork", "Ireland", k: ("ie", "irish_examiner")),
        EU("spa_lv", "La Vanguardia", "Barcelona", "Spain", k: ("es", "lavanguardia")),
        EU("ita_ls", "La Stampa", "Turin", "Italy", k: ("it", "stampa")),
        EU("ger_nw", "Neue Westfälische", "Bielefeld", "Germany"),
        EU("ger_mm", "Mannheimer Morgen", "Mannheim", "Germany"),
        EU("net_dv", "de Volkskrant", "Amsterdam", "Netherlands", k: ("nl", "volkskrant")),
        EU("net_hp", "Het Parool", "Amsterdam", "Netherlands", k: ("nl", "het_parool")),
        EU("net_hfd", "Het Financieele Dagblad", "Amsterdam", "Netherlands", k: ("nl", "financieele_dagblad")),
        EU("swe_dn", "Dagens Nyheter", "Stockholm", "Sweden"),
        EU("swe_ex", "Expressen", "Stockholm", "Sweden", k: ("se", "expressen")),
        EU("den_pol", "Politiken", "Copenhagen", "Denmark"),
        EU("aut_ds", "Der Standard", "Vienna", "Austria"),
        EU("aut_kur", "Kurier", "Vienna", "Austria"),
        EU("bel_dm", "De Morgen", "Brussels", "Belgium", k: ("be", "morgen")),
        EU("gree_tax", "Taxydromos", "Volos", "Greece"),
        EU("cro_vl", "Večernji list", "Zagreb", "Croatia", k: ("hr", "vecernji")),
        EU("slk_den", "Denník N", "Bratislava", "Slovakia"),
        EU("est_slo", "Õhtuleht", "Tallinn", "Estonia"),
        EU("rus_mp", "Moskovskaya Pravda", "Moscow", "Russia"),
        // Kiosko Europe papers
        K("k_uk_daily_telegraph", "The Daily Telegraph", "London", "United Kingdom", "Europe", "uk", "daily_telegraph"),
        K("k_uk_the_independent", "The Independent", "London", "United Kingdom", "Europe", "uk", "the_independent"),
        K("k_uk_daily_mail", "Daily Mail", "London", "United Kingdom", "Europe", "uk", "daily_mail"),
        K("k_uk_daily_express", "Daily Express", "London", "United Kingdom", "Europe", "uk", "daily_express"),
        K("k_uk_evening_standard", "Evening Standard", "London", "United Kingdom", "Europe", "uk", "evening_standard"),
        K("k_uk_scotsman", "The Scotsman", "Edinburgh", "United Kingdom", "Europe", "uk", "scotsman"),
        K("k_uk_western_mail", "Western Mail", "Cardiff", "United Kingdom", "Europe", "uk", "western_mail"),
        K("k_de_die_welt", "Die Welt", "Berlin", "Germany", "Europe", "de", "die_welt"),
        K("k_de_tageszeitung", "die tageszeitung (taz)", "Berlin", "Germany", "Europe", "de", "tageszeitung"),
        K("k_fr_parisien", "Le Parisien", "Paris", "France", "Europe", "fr", "parisien"),
        K("k_fr_echos", "Les Echos", "Paris", "France", "Europe", "fr", "echos"),
        K("k_fr_lacroix", "La Croix", "Paris", "France", "Europe", "fr", "lacroix"),
        K("k_fr_ouestfrance", "Ouest-France", "Rennes", "France", "Europe", "fr", "ouestfrance"),
        K("k_fr_sudouest", "Sud Ouest", "Bordeaux", "France", "Europe", "fr", "sudouest"),
        K("k_fr_telegramme", "Le Télégramme", "Morlaix", "France", "Europe", "fr", "telegramme"),
        K("k_fr_voixdunord", "La Voix du Nord", "Lille", "France", "Europe", "fr", "voixdunord"),
        K("k_fr_provence", "La Provence", "Marseille", "France", "Europe", "fr", "provence"),
        K("k_fr_dna", "Dernières Nouvelles d'Alsace", "Strasbourg", "France", "Europe", "fr", "dna"),
        K("k_fr_depeche", "La Dépêche du Midi", "Toulouse", "France", "Europe", "fr", "depeche"),
        K("k_it_corriere_della_sera", "Corriere della Sera", "Milan", "Italy", "Europe", "it", "corriere_della_sera"),
        K("k_it_sole24ore", "Il Sole 24 Ore", "Milan", "Italy", "Europe", "it", "sole24ore"),
        K("k_es_elpais", "El País", "Madrid", "Spain", "Europe", "es", "elpais"),
        K("k_es_elmundo", "El Mundo", "Madrid", "Spain", "Europe", "es", "elmundo"),
        K("k_es_abc", "ABC", "Madrid", "Spain", "Europe", "es", "abc"),
        K("k_es_larazon", "La Razón", "Madrid", "Spain", "Europe", "es", "larazon"),
        K("k_es_elperiodico", "El Periódico", "Barcelona", "Spain", "Europe", "es", "elperiodico"),
        K("k_es_expansion", "Expansión", "Madrid", "Spain", "Europe", "es", "expansion"),
        K("k_es_elcorreo", "El Correo", "Bilbao", "Spain", "Europe", "es", "elcorreo"),
        K("k_es_lavoz", "La Voz de Galicia", "A Coruña", "Spain", "Europe", "es", "lavoz"),
        K("k_es_diariosur", "Diario Sur", "Málaga", "Spain", "Europe", "es", "diariosur"),
        K("k_es_heraldo_aragon", "Heraldo de Aragón", "Zaragoza", "Spain", "Europe", "es", "heraldo_aragon"),
        K("k_ch_neue_zurcher_zeitung", "Neue Zürcher Zeitung", "Zurich", "Switzerland", "Europe", "ch", "neue_zurcher_zeitung"),
        K("k_ch_le_matin", "Le Matin", "Lausanne", "Switzerland", "Europe", "ch", "le_matin"),
        K("k_nl_nrc", "NRC", "Amsterdam", "Netherlands", "Europe", "nl", "nrc"),
        K("k_nl_ad", "AD (Algemeen Dagblad)", "Rotterdam", "Netherlands", "Europe", "nl", "ad"),
        K("k_ie_irish_independent", "Irish Independent", "Dublin", "Ireland", "Europe", "ie", "irish_independent"),
        K("k_pt_publico", "Público", "Lisbon", "Portugal", "Europe", "pt", "publico"),
        K("k_se_goteborgstidningen", "Göteborgs-Posten", "Gothenburg", "Sweden", "Europe", "se", "goteborgstidningen"),
        K("k_tr_hurriyet", "Hürriyet", "Istanbul", "Turkey", "Europe", "tr", "hurriyet"),
        K("k_tr_sabah", "Sabah", "Istanbul", "Turkey", "Europe", "tr", "sabah"),
    ]

    static let middleEast: [Paper] = [
        P("isr_ha", "Haaretz (English)", "Tel Aviv", "Israel", "Middle East"),
        P("isr_jp", "The Jerusalem Post", "Jerusalem", "Israel", "Middle East"),
        P("uae_gn", "Gulf News", "Dubai", "United Arab Emirates", "Middle East"),
        P("uae_tn", "The National", "Abu Dhabi", "United Arab Emirates", "Middle East"),
        P("kuw_kt", "Kuwait Times", "Kuwait City", "Kuwait", "Middle East"),
        // Kiosko Middle East papers
        K("k_il_yedioth_ahronoth", "Yedioth Ahronoth", "Tel Aviv", "Israel", "Middle East", "il", "yedioth_ahronoth"),
    ]

    static let africa: [Paper] = [
        P("saf_ct", "Cape Times", "Cape Town", "South Africa", "Africa"),
        P("mor_aa", "Alahdath Almaghrebia", "Casablanca", "Morocco", "Africa"),
        // Kiosko Africa papers
        K("k_za_business_day", "Business Day", "Johannesburg", "South Africa", "Africa", "za", "business_day"),
        K("k_za_citizen", "The Citizen", "Johannesburg", "South Africa", "Africa", "za", "citizen"),
        K("k_za_the_times", "The Times", "Johannesburg", "South Africa", "Africa", "za", "the_times"),
    ]

    static let asia: [Paper] = [
        P("chi_cd", "China Daily", "Beijing", "China", "Asia"),
        P("chi_pd", "People's Daily", "Beijing", "China", "Asia"),
        P("skor_ci", "The Chosun Ilbo", "Seoul", "South Korea", "Asia"),
        P("skor_jai", "JoongAng Ilbo", "Seoul", "South Korea", "Asia"),
        P("sing_lz", "Lianhe Zaobao", "Singapore", "Singapore", "Asia"),
        P("ind_nie", "The New Indian Express", "Chennai", "India", "Asia", k: ("in", "new_indian_express")),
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
