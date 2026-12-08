import AppKit
import Foundation
import FrontPagesCore
import ServiceManagement

@MainActor @Observable
final class AppModel {
    let storage = Storage()

    var config: Config {
        didSet {
            guard config != oldValue else { return }
            do { try storage.save(config) } catch { status = "Couldn't save settings: \(error.localizedDescription)" }
        }
    }
    var status = "Idle"
    var isRunning = false
    var loginItemMessage: String?

    // Settings-window browsing state (kept here rather than in @State; see FrontPagesApp).
    var browseMode: BrowseMode = .region
    var selectedGroup: String?
    var search = ""

    private var timer: Timer?
    private static let stateKey = "runState"
    private static let legacyLastRunKey = "lastRunDay"

    /// What has run today (persisted so relaunching doesn't repeat a download or reset the retry count).
    private var runState: RunState = {
        let d = UserDefaults.standard
        if let data = d.data(forKey: stateKey), let s = try? JSONDecoder().decode(RunState.self, from: data) { return s }
        var s = RunState()
        s.day = d.string(forKey: legacyLastRunKey)
        return s
    }() {
        didSet { UserDefaults.standard.set(try? JSONEncoder().encode(runState), forKey: Self.stateKey) }
    }

    init() {
        config = (try? storage.load()) ?? .defaults
        if let last = runState.day { status = "Last run: \(last)" }
        startScheduler()
    }

    // MARK: Selection

    var enabledSet: Set<String> { Set(config.enabled) }

    func isEnabled(_ id: String) -> Bool { enabledSet.contains(id) }

    func set(_ id: String, enabled: Bool) { set([id], enabled: enabled) }

    func set(_ ids: [String], enabled: Bool) {
        var s = enabledSet
        if enabled { s.formUnion(ids) } else { s.subtract(ids) }
        // Keep catalog order so the JSON stays stable and readable.
        config.enabled = Catalog.all.map(\.id).filter(s.contains)
    }

    // MARK: Running the job

    func runNow() { run(scheduled: false) }

    private func run(scheduled: Bool) {
        guard !isRunning else { return }
        isRunning = true
        status = "Downloading…"
        let cfg = config, storage = storage
        Task {
            let summary = await DailyJob.run(config: cfg, storage: storage) { done, total in
                Task { @MainActor in self.status = "Downloading \(done)/\(total)…" }
            }
            let now = Date()
            runState.record(now: now, incomplete: summary.incomplete, isScheduledRun: scheduled)
            status = "\(FrontPageDownloader.dateString(now)): \(summary.text)"
            if let retry = cfg.schedule.retryTime(runState) {
                status += " · retrying at \(retry.formatted(date: .omitted, time: .shortened))"
            }
            isRunning = false
            armTimer()
        }
    }

    /// One download per calendar day at `config.schedule`, plus a few retries for covers that weren't ready.
    /// No polling: a single one-shot timer is armed for the next moment that matters. Launch and wake each
    /// run one catch-up if a run is due.
    private func startScheduler() {
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.runIfDue(); self?.armTimer() }
        }
        runIfDue()
        armTimer()
    }

    /// Re-arms the one-shot timer; also called after each run and when the user changes the time.
    func armTimer() {
        timer?.invalidate()
        let fire = config.schedule.nextFire(after: Date(), state: runState)
        timer = Timer.scheduledTimer(withTimeInterval: max(1, fire.timeIntervalSinceNow), repeats: false) { [weak self] _ in
            Task { @MainActor in self?.runIfDue(); self?.armTimer() }
        }
        timer?.tolerance = 30
    }

    private func runIfDue() {
        if config.schedule.isDue(now: Date(), state: runState) { run(scheduled: true) }
    }

    /// Settings time picker.
    func setScheduleTime(hour: Int, minute: Int) {
        config.schedule = DailySchedule(hour: hour, minute: minute)
        armTimer()
        runIfDue()   // moving the time earlier than now, before today's run, counts as a missed run
    }

    // MARK: Login item (opt-in, off by default)

    var launchAtLogin: Bool {
        get { SMAppService.mainApp.status == .enabled }
        set {
            do {
                if newValue { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
                loginItemMessage = SMAppService.mainApp.status == .requiresApproval
                    ? "Approve FrontPages in System Settings › General › Login Items." : nil
            } catch {
                loginItemMessage = "Couldn't change login item: \(error.localizedDescription)"
            }
        }
    }

    func openFolder() {
        try? storage.ensureFolder()
        NSWorkspace.shared.open(storage.root)
    }
}
