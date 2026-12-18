import Foundation
import FrontPagesCore

// Run with: swift run fp-selftest        (pass --offline to skip the live-network checks)
let offline = CommandLine.arguments.contains("--offline")
var failures = 0
func check(_ ok: Bool, _ what: String) {
    print(ok ? "  ok   " : "  FAIL ", what)
    if !ok { failures += 1 }
}

let fm = FileManager.default
let cal = Calendar(identifier: .gregorian)
func at(_ d: Int, _ h: Int, _ m: Int = 0) -> Date { cal.date(from: DateComponents(year: 2026, month: 10, day: d, hour: h, minute: m))! }
func tempDir() -> URL {
    let d = fm.temporaryDirectory.appendingPathComponent("fp-selftest-\(UUID().uuidString)")
    try! fm.createDirectory(at: d, withIntermediateDirectories: true)
    return d
}
func touch(_ dir: URL, _ name: String, bytes: Int = 100) { try! Data(count: bytes).write(to: dir.appendingPathComponent(name)) }
func exists(_ dir: URL, _ name: String) -> Bool { fm.fileExists(atPath: dir.appendingPathComponent(name).path) }

print("Catalog")
check(Set(Catalog.all.map(\.id)).count == Catalog.all.count, "paper IDs are unique")
check(Catalog.all.count == 220, "catalog total is 220")
check(Catalog.defaultIDs.count == 30, "30 default papers")
check(Catalog.all.allSatisfy { Catalog.regions.contains($0.region) }, "every paper has a known region")
do {
    let byRegion = Dictionary(grouping: Catalog.all, by: \.region).mapValues(\.count)
    let expectedRegions: [String: Int] = [
        "North America": 108, "Latin America": 29, "Europe": 60,
        "Middle East": 6, "Africa": 5, "Asia": 9, "Oceania": 3,
    ]
    check(byRegion == expectedRegions, "region counts match (NA 108 / LA 29 / EU 60 / ME 6 / AF 5 / AS 9 / OC 3)")
    let kPapers = Catalog.all.filter { $0.id.hasPrefix("k_") }
    check(kPapers.count == 63, "63 new Kiosko-primary (k_) papers")
    check(kPapers.allSatisfy {
        if case .kiosko(let ref) = $0.primarySource {
            return !ref.country.isEmpty && !ref.slug.isEmpty && !$0.isDefault && $0.kioskoFallback == nil
        }
        return false
    }, "every k_ paper is Kiosko-primary (non-default, non-empty country/slug)")
    check(Catalog.all.filter { !$0.id.hasPrefix("k_") }.allSatisfy { $0.primarySource == .freedomForum },
          "all non-k_ papers are Freedom Forum primary")
    let fallbacks = Catalog.all.compactMap { p -> (Paper, KioskoRef)? in
        guard let fb = p.kioskoFallback else { return nil }
        return (p, fb)
    }
    check(fallbacks.count == 58, "58 existing Freedom Forum papers have a Kiosko fallback")
    check(fallbacks.allSatisfy { $0.0.primarySource == .freedomForum && !$0.1.country.isEmpty && !$0.1.slug.isEmpty },
          "every Kiosko fallback is on a Freedom Forum paper with non-empty country/slug")
    let sampleDL = FrontPageDownloader()
    check(sampleDL.kioskoURL(for: KioskoRef(country: "es", slug: "elpais"), date: "2026-12-18").absoluteString
          == "https://img.kiosko.net/2026/12/18/es/elpais.750.jpg",
          "Kiosko URL format matches YYYY/MM/DD/<country>/<slug>.750.jpg")
    check(sampleDL.urls(for: "ny_nyt", date: "2026-12-18").map(\.absoluteString) == [
        "https://d2dr22b2lm4tvw.cloudfront.net/ny_nyt/2026-12-18/front-page-large.jpg",
        "https://img.kiosko.net/2026/12/18/us/newyork_times.750.jpg",
    ], "Freedom Forum paper with fallback tries Freedom Forum then Kiosko for the same day")
    check(sampleDL.urls(for: "k_es_elpais", date: "2026-12-18").map(\.absoluteString)
          == ["https://img.kiosko.net/2026/12/18/es/elpais.750.jpg"],
          "Kiosko-primary paper only tries Kiosko URL")
    check(sampleDL.urls(for: "tx_dmnhn", date: "2026-12-18").map(\.absoluteString)
          == ["https://d2dr22b2lm4tvw.cloudfront.net/tx_dmnhn/2026-12-18/front-page-large.jpg"],
          "Freedom Forum paper without fallback tries Freedom Forum only")
    check(FrontPageDownloader.userAgent.hasPrefix("FrontPages/1.1"), "User-Agent is FrontPages/1.1")
}
check(Catalog.byID["fl_times"]?.leaning == .centrist && Catalog.byID["ca_dn"]?.leaning == .centrist
      && Catalog.byID["nh_ul"]?.leaning == .centrist, "leaning tags corrected after AllSides check")
check(Catalog.byID["nv_lvrj"] == nil && Catalog.byID["lux_lw"] == nil, "papers that stopped publishing are dropped")

print("Political leaning")
do {
    func ev(_ src: RatingSource, _ text: String) -> LeaningEvidence {
        LeaningEvidence(source: src, ratingText: text, checked: "2026-10-28", url: URL(string: "https://example.com/")!)
    }
    // Mapping per source
    let asMap: [(String, Leaning)] = [("Left", .liberal), ("Lean Left", .liberal), ("Center", .centrist), ("Lean Right", .conservative), ("Right", .conservative)]
    check(asMap.allSatisfy { RatingSource.allSides.tag(forRating: $0.0) == $0.1 }, "AllSides: Left/Lean Left -> Liberal, Center -> Centrist, Lean Right/Right -> Conservative")
    check(RatingSource.allSides.tag(forRating: "Not Rated") == nil && RatingSource.allSides.tag(forRating: "Left-Center") == nil, "labels we don't map (Not Rated, wrong source) give no tag")
    // Combining sources
    check(LeaningEvidence.leaning(from: []) == .unrated, "no evidence -> Unrated")
    check(LeaningEvidence.leaning(from: [ev(.allSides, "Lean Left"), ev(.adFontes, "Skews Left")]) == .liberal, "sources that agree -> that tag")
    let clash = [ev(.allSides, "Center"), ev(.adFontes, "Skews Right")]
    check(LeaningEvidence.leaning(from: clash) == .unrated && LeaningEvidence.conflict(in: clash), "sources that disagree -> Unrated, flagged as conflict")
    check(!LeaningEvidence.conflict(in: [ev(.allSides, "Center")]), "a single source is not a conflict")

    let tagged = Catalog.all.filter { $0.leaning != .unrated }
    check(tagged.allSatisfy { !$0.evidence.isEmpty }, "every tagged paper carries its evidence")
    check(Catalog.all.filter { $0.leaning == .unrated }.allSatisfy { $0.evidence.isEmpty && !$0.hasConflict }, "Unrated means nothing stored and no conflict")
    check(Catalog.all.flatMap(\.evidence).allSatisfy { $0.tag != nil }, "every stored rating maps to a tag")
    check(Set(LeaningData.allSides.keys).isSubset(of: Set(Catalog.byID.keys)), "every rating belongs to a paper in the catalog")
    check(Catalog.all.flatMap(\.evidence).allSatisfy { $0.checked == "2026-10-28" }, "every rating has a check date")
    let hosts: [RatingSource: String] = [.allSides: "www.allsides.com", .adFontes: "adfontesmedia.com"]
    check(Catalog.all.flatMap(\.evidence).allSatisfy { $0.url.scheme == "https" && $0.url.host == hosts[$0.source] }, "every rating links to its own source's site")
    check(Catalog.all.flatMap(\.evidence).allSatisfy { $0.source == .allSides }, "only sources with stored pages are cited")

    // Spot checks
    check(Catalog.byID["ny_nyt"]?.leaning == .liberal && Catalog.byID["ny_nyt"]?.evidence.first?.ratingText == "Lean Left", "NYT: AllSides Lean Left -> Liberal")
    // Papers that only had an MBFC rating are now Unrated
    let formerMBFCOnly = ["az_ar", "ak_adn", "can_ch", "arg_cla", "irl_ie", "aut_kur", "ita_ls", "can_jm", "phi_mb", "can_mg", "den_pol", "ny_sia", "pak_dawn", "bel_dm", "net_dv", "aut_ds", "tx_ept", "bra_fdsp", "spa_lv", "nc_co", "ms_cl", "ca_fb", "ind_nie", "fl_pbp", "nj_sl", "va_vp", "swe_dn", "can_ej", "can_es", "swe_ex", "uae_gn", "mex_ref", "can_cs", "skor_ci", "ca_ds", "uae_tn", "can_os", "can_vs", "aus_wa", "can_tws", "can_tsun", "can_wfp"]
    check(formerMBFCOnly.allSatisfy { Catalog.byID[$0]?.leaning == .unrated && Catalog.byID[$0]?.evidence.isEmpty == true }, "papers that only had an MBFC rating are Unrated")
    // Stay Unrated: state media, and outlets with no exact-outlet rating
    let mustBeUnrated = ["chi_cd", "chi_pd", "rus_mp",                       // state media
                         "ny_edlp", "can_tp", "la_tpnoa", "newz_dp",         // no exact-outlet page
                         "ny_etcny", "pa_trw"]                               // near-matches, no exact-outlet page
    check(mustBeUnrated.allSatisfy { Catalog.byID[$0]?.leaning == .unrated && Catalog.byID[$0]?.evidence.isEmpty == true }, "state media and differently-named outlets stay Unrated")
    let counts = Dictionary(grouping: Catalog.all, by: \.leaning).mapValues(\.count)
    print("       tags: \(counts[.liberal] ?? 0) Liberal, \(counts[.centrist] ?? 0) Centrist, \(counts[.conservative] ?? 0) Conservative, \(counts[.unrated] ?? 0) Unrated")
}

print("Storage")
do {
    let d = tempDir(); defer { try? fm.removeItem(at: d) }
    let s = Storage(root: d.appendingPathComponent("nested"))
    let cfg = try s.load()
    check(Set(cfg.enabled) == Catalog.defaultIDs, "first run creates folder + defaults")
    var changed = cfg; changed.enabled = ["ny_nyt"]; changed.schedule = DailySchedule(hour: 18, minute: 45)
    try s.save(changed)
    check(try s.load() == changed, "save/load round-trips, including the chosen time")
    try Data("{not json".utf8).write(to: s.configURL)
    check(try s.load() == Config.defaults && exists(s.root, "newspapers.json.corrupt"), "corrupt config is backed up, not lost")
    let legacy = Data(#"{"version":1,"enabled":["ny_nyt"],"cleanup":{"mode":"last7Days","customDays":9}}"#.utf8)
    let old = try JSONDecoder().decode(Config.self, from: legacy)
    check(old.schedule == DailySchedule() && old.enabled == ["ny_nyt"], "old config with a cleanup block (and no schedule) still loads")
}

print("Schedule")
do {
    let sch = DailySchedule()
    check(sch.hour == 8 && sch.minute == 0, "default time is 8:00 AM")
    var st = RunState(); st.day = "2026-10-15"
    check(!sch.isDue(now: at(16, 7, 59), state: st, calendar: cal), "not due before the chosen time")
    check(sch.isDue(now: at(16, 8), state: st, calendar: cal), "due at the chosen time")
    check(sch.isDue(now: at(16, 22), state: st, calendar: cal), "launch/wake after the time with no run today: catch-up due")
    check(sch.nextFire(after: at(16, 7), state: st, calendar: cal) == at(16, 8), "next fire is later today when the time hasn't come")
    check(sch.nextFire(after: at(16, 9), state: RunState(day: "2026-10-16", complete: true), calendar: cal) == at(17, 8), "next fire is tomorrow once today is done")
    check(DailySchedule(hour: 99, minute: -5) == DailySchedule(hour: 23, minute: 0), "out-of-range time is clamped")
}

print("Retries")
do {
    let sch = DailySchedule()
    var st = RunState()
    st.record(now: at(16, 8), incomplete: true, isScheduledRun: true, calendar: cal)
    check(st.day == "2026-10-16" && st.retriesUsed == 0 && st.incomplete, "first run of the day records day, uses no retry")
    check(!sch.isDue(now: at(16, 8, 30), state: st, calendar: cal), "not due again right after the run (no constant polling)")
    check(sch.retryTime(st, calendar: cal) == at(16, 9), "first retry is 1h after the run")
    check(sch.nextFire(after: at(16, 8, 5), state: st, calendar: cal) == at(16, 9), "timer is armed for the retry")
    check(sch.isDue(now: at(16, 9), state: st, calendar: cal), "retry becomes due")
    st.record(now: at(16, 9), incomplete: true, isScheduledRun: true, calendar: cal)
    check(st.retriesUsed == 1 && sch.retryTime(st, calendar: cal) == at(16, 11), "second retry is 2h later")
    st.record(now: at(16, 11), incomplete: true, isScheduledRun: false, calendar: cal)
    check(st.retriesUsed == 1, "manual Download Now does not use up a retry")
    st.record(now: at(16, 11, 5), incomplete: true, isScheduledRun: true, calendar: cal)
    st.record(now: at(16, 14), incomplete: true, isScheduledRun: true, calendar: cal)
    check(st.retriesUsed == DailySchedule.retryDelays.count && sch.retryTime(st, calendar: cal) == nil, "retries stop after the small fixed limit")
    check(!sch.isDue(now: at(16, 23), state: st, calendar: cal) && sch.nextFire(after: at(16, 15), state: st, calendar: cal) == at(17, 8),
          "after the limit, next fire is tomorrow's scheduled time")
    var done = RunState(); done.record(now: at(16, 8), incomplete: false, isScheduledRun: true, calendar: cal)
    check(sch.retryTime(done, calendar: cal) == nil && !sch.isDue(now: at(16, 12), state: done, calendar: cal), "complete run schedules no retry")
    var late = RunState(); late.record(now: at(16, 23), incomplete: true, isScheduledRun: true, calendar: cal)
    check(sch.retryTime(late, calendar: cal) == nil, "a retry never slips past midnight")
    var next = st; next.record(now: at(17, 8), incomplete: true, isScheduledRun: true, calendar: cal)
    check(next.day == "2026-10-17" && next.retriesUsed == 0, "a new day resets the retry count")
}

print("Cleanup")
let known = Set(Catalog.byID.keys)
do {
    let d = tempDir(); defer { try? fm.removeItem(at: d) }
    ["ny_nyt_2026-10-16.jpg", "ny_nyt_2026-10-15.jpg", "ny_nyt_2026-10-01.jpg",   // resolved paper + two old covers
     "wsj_2026-10-15.jpg", "wsj_2026-10-10.jpg",                                   // failed paper: newest kept, older dropped
     "usat_2026-10-14.jpg",                                                        // paper not in this run (disabled)
     "my_vacation_2026-10-16.jpg", "notes.txt", "newspapers.json", "ny_nyt_final.jpg"].forEach { touch(d, $0) }
    let r = Cleaner.run(folder: d, keep: ["ny_nyt_2026-10-16.jpg"], failedIDs: ["wsj"], knownIDs: known)
    check(exists(d, "ny_nyt_2026-10-16.jpg"), "today's cover is kept")
    check(!exists(d, "ny_nyt_2026-10-15.jpg") && !exists(d, "ny_nyt_2026-10-01.jpg"), "earlier covers of a refreshed paper are removed")
    check(exists(d, "wsj_2026-10-15.jpg") && !exists(d, "wsj_2026-10-10.jpg"), "a failed paper keeps only its previous (newest) image")
    check(!exists(d, "usat_2026-10-14.jpg"), "images of papers not in the run are removed")
    check(exists(d, "my_vacation_2026-10-16.jpg") && exists(d, "ny_nyt_final.jpg"), "the user's own .jpg files are never touched")
    check(exists(d, "notes.txt") && exists(d, "newspapers.json"), "non-image files are never touched")
    check(Set(r.deleted) == ["ny_nyt_2026-10-15.jpg", "ny_nyt_2026-10-01.jpg", "wsj_2026-10-10.jpg", "usat_2026-10-14.jpg"], "report lists exactly what was deleted")
}
do {
    let d = tempDir(); defer { try? fm.removeItem(at: d) }
    ["ny_nyt_2026-10-15.jpg", "wsj_2026-10-15.jpg"].forEach { touch(d, $0) }
    let r = Cleaner.run(folder: d, keep: [], failedIDs: ["ny_nyt", "wsj"], knownIDs: known)
    check(r.deleted.isEmpty && exists(d, "ny_nyt_2026-10-15.jpg") && exists(d, "wsj_2026-10-15.jpg"), "a run with zero covers deletes nothing")
}

if offline { print("(skipping live checks)") } else {
    print("Live download (frontpages CDN)")
    let d = tempDir(); defer { try? fm.removeItem(at: d) }
    let dl = FrontPageDownloader()
    let today = Date()
    let r1 = await dl.download(id: "ny_nyt", into: d, now: today)
    if case .downloaded(let date) = r1 { check(true, "downloaded ny_nyt for \(date)") } else { check(false, "ny_nyt download: \(r1)") }
    let again = await dl.download(id: "ny_nyt", into: d, now: today)
    if case .alreadyHave = again { check(true, "second run does not re-download") } else { check(false, "second run: \(again)") }
    let bogus = await dl.download(id: "zz_definitely_not_a_paper", into: d, now: today)
    if case .failed = bogus { check(true, "unknown paper fails gracefully") } else { check(false, "bogus id: \(bogus)") }
    // Ask as if it were tomorrow: tomorrow's cover doesn't exist, so the downloader must fall back to whatever
    // date it resolves for today (today's cover may not be out yet, e.g. shortly after local midnight).
    let tomorrow = cal.date(byAdding: .day, value: 1, to: today)!
    let dRef = tempDir(); defer { try? fm.removeItem(at: dRef) }
    let ref = await dl.download(id: "wsj", into: dRef, now: today)
    let d2 = tempDir(); defer { try? fm.removeItem(at: d2) }
    let r2 = await dl.download(id: "wsj", into: d2, now: tomorrow)
    if case .downloaded = r2 { check(r2 == ref, "falls back when the newer cover 403s (\(r2))") } else { check(false, "fallback download: \(r2)") }

    // Full job: a stale image + a failing paper. Old image of the good paper goes, failed paper keeps its old one.
    let d3 = tempDir(); defer { try? fm.removeItem(at: d3) }
    touch(d3, "ny_nyt_2020-01-01.jpg"); touch(d3, "usat_2020-01-01.jpg")
    let summary = await DailyJob.run(config: Config(enabled: ["ny_nyt", "zz_nope", "wsj"]), storage: Storage(root: d3), now: today)
    check(summary.failures.count == 1 && summary.failures[0].id == "zz_nope", "a failing paper doesn't stop the others")
    check(!exists(d3, "ny_nyt_2020-01-01.jpg") && !exists(d3, "usat_2020-01-01.jpg"), "job clears covers from earlier days")
    check(summary.incomplete && summary.notCurrent.contains("zz_nope"), "job reports the paper that still needs a retry")

    // Whole run fails (unreachable host): nothing may be deleted.
    let d4 = tempDir(); defer { try? fm.removeItem(at: d4) }
    touch(d4, "ny_nyt_2026-10-01.jpg")
    let dead = FrontPageDownloader(baseURL: URL(string: "http://127.0.0.1:9")!,
                                   kioskoBaseURL: URL(string: "http://127.0.0.1:9")!)
    let s4 = await DailyJob.run(config: Config(enabled: ["ny_nyt"]), storage: Storage(root: d4), downloader: dead, now: today)
    check(s4.downloaded == 0 && exists(d4, "ny_nyt_2026-10-01.jpg") && s4.incomplete, "total failure keeps existing images and flags a retry")

    print("Live download (Kiosko + fallback)")
    func isSavedJPEG(_ dir: URL, id: String, date: String) -> Bool {
        let file = dir.appendingPathComponent(FrontPageDownloader.fileName(id: id, date: date))
        guard let data = try? Data(contentsOf: file), data.count > 10_000 else { return false }
        return data[data.startIndex] == 0xFF && data[data.startIndex + 1] == 0xD8
    }
    let dk = tempDir(); defer { try? fm.removeItem(at: dk) }
    let rElPais = await dl.download(id: "k_es_elpais", into: dk, now: today)
    if case .downloaded(let date) = rElPais {
        check(isSavedJPEG(dk, id: "k_es_elpais", date: date), "downloaded Kiosko-primary k_es_elpais JPEG for \(date)")
        let againElPais = await dl.download(id: "k_es_elpais", into: dk, now: today)
        check(againElPais == .alreadyHave(date: date), "second run for k_es_elpais does not re-download")
    } else {
        check(false, "k_es_elpais download: \(rElPais)")
    }
    let rTelegraph = await dl.download(id: "k_uk_daily_telegraph", into: dk, now: today)
    if case .downloaded(let date) = rTelegraph {
        check(isSavedJPEG(dk, id: "k_uk_daily_telegraph", date: date), "downloaded Kiosko-primary k_uk_daily_telegraph JPEG for \(date)")
    } else {
        check(false, "k_uk_daily_telegraph download: \(rTelegraph)")
    }
    // Exercise Kiosko fallback path: Freedom Forum host unreachable, real Kiosko host active.
    let dfb = tempDir(); defer { try? fm.removeItem(at: dfb) }
    let fallbackDL = FrontPageDownloader(baseURL: URL(string: "http://127.0.0.1:9")!)
    let rFallback = await fallbackDL.download(id: "ny_nyt", into: dfb, now: today)
    if case .downloaded(let date) = rFallback {
        check(isSavedJPEG(dfb, id: "ny_nyt", date: date), "Freedom Forum failure fell back to Kiosko for ny_nyt (\(date))")
    } else {
        check(false, "ny_nyt Kiosko fallback download: \(rFallback)")
    }
}

print(failures == 0 ? "\nAll checks passed." : "\n\(failures) check(s) FAILED.")
exit(failures == 0 ? 0 : 1)
