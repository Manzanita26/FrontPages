import Foundation

public struct JobSummary {
    public var downloaded = 0
    public var alreadyHad = 0
    public var failures: [(id: String, reason: String)] = []
    /// Papers that don't have today's cover yet (failed, or only an earlier day's cover was available).
    public var notCurrent: [String] = []
    public var cleanup = CleanupReport()

    /// True when a retry later in the day could still help.
    public var incomplete: Bool { !notCurrent.isEmpty }

    public var text: String {
        var s = "\(downloaded) new, \(alreadyHad) already up to date"
        if !notCurrent.isEmpty { s += ", \(notCurrent.count) waiting for today's cover" }
        if !cleanup.deleted.isEmpty { s += ", \(cleanup.deleted.count) old removed" }
        return s
    }
}

public enum DailyJob {
    /// Downloads every enabled paper's current cover (failures are recorded, never fatal), then clears older images.
    public static func run(config: Config, storage: Storage = Storage(), downloader: FrontPageDownloader = FrontPageDownloader(),
                           now: Date = Date(), maxConcurrent: Int = 6,
                           progress: (@Sendable (Int, Int) -> Void)? = nil) async -> JobSummary {
        var summary = JobSummary()
        try? storage.ensureFolder()
        let ids = config.enabled
        let today = FrontPageDownloader.dateString(now)
        var done = 0
        var keep = Set<String>()
        var failed = Set<String>()

        await withTaskGroup(of: (String, DownloadResult).self) { group in
            var iterator = ids.makeIterator()
            func addNext() {
                guard let id = iterator.next() else { return }
                group.addTask { (id, await downloader.download(id: id, into: storage.root, now: now)) }
            }
            for _ in 0..<maxConcurrent { addNext() }
            while let (id, result) = await group.next() {
                switch result {
                case .downloaded(let date):
                    summary.downloaded += 1
                    keep.insert(FrontPageDownloader.fileName(id: id, date: date))
                    if date != today { summary.notCurrent.append(id) }
                case .alreadyHave(let date):
                    summary.alreadyHad += 1
                    keep.insert(FrontPageDownloader.fileName(id: id, date: date))
                    if date != today { summary.notCurrent.append(id) }
                case .failed(let why):
                    summary.failures.append((id, why))
                    summary.notCurrent.append(id)
                    failed.insert(id)
                }
                done += 1
                progress?(done, ids.count)
                addNext()
            }
        }
        let known = Set(Catalog.byID.keys).union(ids)
        summary.cleanup = Cleaner.run(folder: storage.root, keep: keep, failedIDs: failed, knownIDs: known)
        return summary
    }
}
