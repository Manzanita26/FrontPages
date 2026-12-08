import Foundation

public struct CleanupReport: Equatable {
    public var deleted: [String] = []
    public var bytesFreed: Int64 = 0
}

public enum Cleaner {
    /// Matches `<paper_id>_<YYYY-MM-DD>.jpg`, the names this app writes.
    static let pattern = try! NSRegularExpression(pattern: #"^(.+)_(\d{4}-\d{2}-\d{2})\.jpg$"#)

    struct Item { let url: URL; let paperID: String; let date: String; let size: Int64 }

    static func items(in folder: URL, knownIDs: Set<String>) -> [Item] {
        let urls = (try? FileManager.default.contentsOfDirectory(
            at: folder, includingPropertiesForKeys: [.fileSizeKey], options: [.skipsHiddenFiles])) ?? []
        return urls.compactMap { url in
            let name = url.lastPathComponent
            let range = NSRange(name.startIndex..., in: name)
            guard let m = pattern.firstMatch(in: name, range: range),
                  let r1 = Range(m.range(at: 1), in: name), let r2 = Range(m.range(at: 2), in: name) else { return nil }
            let id = String(name[r1])
            // A user's own "something_2024-01-01.jpg" is only ours if "something" is a paper ID we know.
            guard knownIDs.contains(id) else { return nil }
            let size = Int64((try? url.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? 0)
            return Item(url: url, paperID: id, date: String(name[r2]), size: size)
        }
    }

    /// Clears everything except the covers from this run, so the folder only holds the current day's images.
    ///
    /// - `keep`: file names resolved by this run (new downloads or ones already on disk).
    /// - `failedIDs`: papers that couldn't be fetched this run. Their newest earlier image is kept until they succeed.
    /// - `knownIDs`: IDs of papers this app manages (catalog + enabled). Files for other IDs are never touched.
    ///
    /// If `keep` is empty (the whole run failed) nothing is deleted, so the screensaver is never left empty.
    @discardableResult
    public static func run(folder: URL, keep: Set<String>, failedIDs: Set<String>, knownIDs: Set<String>) -> CleanupReport {
        var report = CleanupReport()
        guard !keep.isEmpty else { return report }
        let all = items(in: folder, knownIDs: knownIDs)

        var newestOfFailed: [String: String] = [:]
        for i in all where failedIDs.contains(i.paperID) && i.date > (newestOfFailed[i.paperID] ?? "") {
            newestOfFailed[i.paperID] = i.date
        }

        for i in all {
            if keep.contains(i.url.lastPathComponent) { continue }
            if newestOfFailed[i.paperID] == i.date { continue }
            if (try? FileManager.default.removeItem(at: i.url)) != nil {
                report.deleted.append(i.url.lastPathComponent)
                report.bytesFreed += i.size
            }
        }
        return report
    }
}
