import Foundation

/// Time of day for the daily download (local time), plus the rules for retrying covers that weren't ready.
public struct DailySchedule: Codable, Equatable {
    public var hour: Int = 8
    public var minute: Int = 0

    /// Extra attempts allowed per day when some covers aren't published yet, each waiting this long after the
    /// previous attempt. With an 8:00 AM start that is 9:00, 11:00 and 14:00 — a small, fixed number, not polling.
    public static let retryDelays: [TimeInterval] = [1, 2, 3].map { $0 * 3600 }

    public init(hour: Int = 8, minute: Int = 0) {
        self.hour = min(max(hour, 0), 23)
        self.minute = min(max(minute, 0), 59)
    }

    /// The scheduled moment on `day`.
    public func time(on day: Date, calendar: Calendar = .current) -> Date {
        calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day) ?? day
    }

    /// When the next retry may run, or nil if none is pending (complete, out of retries, or it would slip past midnight).
    public func retryTime(_ state: RunState, calendar: Calendar = .current) -> Date? {
        guard state.incomplete, state.retriesUsed < Self.retryDelays.count, let last = state.lastAttempt else { return nil }
        let t = last.addingTimeInterval(Self.retryDelays[state.retriesUsed])
        return FrontPageDownloader.dateString(t, calendar: calendar) == state.day ? t : nil
    }

    /// True when a download should run right now: the first run of the day once the scheduled time has passed
    /// (covers launch catch-up and waking after a missed time), or a pending retry whose time has come.
    public func isDue(now: Date, state: RunState, calendar: Calendar = .current) -> Bool {
        if state.day != FrontPageDownloader.dateString(now, calendar: calendar) {
            return now >= time(on: now, calendar: calendar)
        }
        return retryTime(state, calendar: calendar).map { now >= $0 } ?? false
    }

    /// The next moment to arm a one-shot timer for.
    public func nextFire(after now: Date, state: RunState, calendar: Calendar = .current) -> Date {
        let today = FrontPageDownloader.dateString(now, calendar: calendar)
        if state.day == today, let retry = retryTime(state, calendar: calendar) { return retry }
        let todayTime = time(on: now, calendar: calendar)
        if state.day != today && todayTime > now { return todayTime }
        return time(on: calendar.date(byAdding: .day, value: 1, to: now) ?? now, calendar: calendar)
    }
}

/// What has happened today. Persisted by the app so launches and wakes don't repeat work.
public struct RunState: Codable, Equatable {
    public var day: String?
    public var lastAttempt: Date?
    public var retriesUsed = 0
    /// Some enabled paper still lacks today's cover.
    public var incomplete = false

    public init() {}

    /// Convenience for tests: a state for `day`, either finished or with covers still missing.
    public init(day: String, complete: Bool) {
        self.day = day
        self.incomplete = !complete
    }

    /// `isScheduledRun`: a timer/launch/wake-triggered run. When it is not the first run of the day it uses up a retry.
    /// Manual "Download Now" runs update the state without using a retry.
    public mutating func record(now: Date, incomplete: Bool, isScheduledRun: Bool, calendar: Calendar = .current) {
        let today = FrontPageDownloader.dateString(now, calendar: calendar)
        if day != today {
            day = today
            retriesUsed = 0
        } else if isScheduledRun {
            retriesUsed += 1
        }
        lastAttempt = now
        self.incomplete = incomplete
    }
}

/// Contents of newspapers.json. (Files written by older versions may also contain a "cleanup" key; it is ignored.)
public struct Config: Codable, Equatable {
    public var version: Int = 1
    public var enabled: [String]
    public var schedule: DailySchedule

    public static var defaults: Config {
        Config(enabled: Catalog.all.filter(\.isDefault).map(\.id))
    }

    public init(enabled: [String], schedule: DailySchedule = DailySchedule()) {
        self.enabled = enabled
        self.schedule = schedule
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        version = try c.decodeIfPresent(Int.self, forKey: .version) ?? 1
        enabled = try c.decode([String].self, forKey: .enabled)
        schedule = try c.decodeIfPresent(DailySchedule.self, forKey: .schedule) ?? DailySchedule()
    }
}

/// Locations and persistence. `root` is overridable so tests never touch ~/Pictures.
public struct Storage {
    public let root: URL
    public var configURL: URL { root.appendingPathComponent("newspapers.json") }

    public static var defaultRoot: URL {
        FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Pictures/FrontPages", isDirectory: true)
    }

    public init(root: URL = Storage.defaultRoot) { self.root = root }

    public func ensureFolder() throws {
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    }

    /// Loads the config, creating the folder and a defaults file on first run.
    public func load() throws -> Config {
        try ensureFolder()
        guard let data = try? Data(contentsOf: configURL) else {
            let cfg = Config.defaults
            try save(cfg)
            return cfg
        }
        do {
            return try JSONDecoder().decode(Config.self, from: data)
        } catch {
            // Corrupt file: keep a copy rather than silently destroying the user's selections.
            let backup = root.appendingPathComponent("newspapers.json.corrupt")
            try? FileManager.default.removeItem(at: backup)
            try? FileManager.default.moveItem(at: configURL, to: backup)
            let cfg = Config.defaults
            try save(cfg)
            return cfg
        }
    }

    public func save(_ config: Config) throws {
        try ensureFolder()
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        try enc.encode(config).write(to: configURL, options: .atomic)
    }
}
