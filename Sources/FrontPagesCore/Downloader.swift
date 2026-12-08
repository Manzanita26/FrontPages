import Foundation

public enum DownloadResult: Equatable {
    case downloaded(date: String)
    case alreadyHave(date: String)
    case failed(String)
}

public struct FrontPageDownloader {
    public var baseURL: URL
    public var session: URLSession
    /// How many days back to look if today's cover isn't published: today, -1, -2.
    public var maxFallbackDays = 2

    public init(baseURL: URL = URL(string: "https://d2dr22b2lm4tvw.cloudfront.net")!,
                session: URLSession = FrontPageDownloader.makeSession()) {
        self.baseURL = baseURL
        self.session = session
    }

    public static func makeSession() -> URLSession {
        let cfg = URLSessionConfiguration.ephemeral
        cfg.timeoutIntervalForRequest = 30
        cfg.timeoutIntervalForResource = 90
        return URLSession(configuration: cfg)
    }

    public static func dateString(_ date: Date, calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
    }

    public func url(for id: String, date: String) -> URL {
        baseURL.appendingPathComponent(id).appendingPathComponent(date).appendingPathComponent("front-page-large.jpg")
    }

    public static func fileName(id: String, date: String) -> String { "\(id)_\(date).jpg" }

    /// Downloads the newest available cover for one paper into `folder`.
    public func download(id: String, into folder: URL, now: Date = Date(), calendar: Calendar = .current) async -> DownloadResult {
        var lastError = "no cover found"
        for back in 0...maxFallbackDays {
            guard let day = calendar.date(byAdding: .day, value: -back, to: now) else { continue }
            let date = Self.dateString(day, calendar: calendar)
            let dest = folder.appendingPathComponent(Self.fileName(id: id, date: date))
            if let size = (try? dest.resourceValues(forKeys: [.fileSizeKey]))?.fileSize, size > 0 {
                return .alreadyHave(date: date)
            }
            do {
                var req = URLRequest(url: url(for: id, date: date))
                req.setValue("FrontPages/1.0 (personal screensaver downloader)", forHTTPHeaderField: "User-Agent")
                let (data, resp) = try await session.data(for: req)
                guard let http = resp as? HTTPURLResponse else { lastError = "bad response"; continue }
                // The CDN answers 403 (not 404) for covers that don't exist, so any non-200 is a miss.
                guard http.statusCode == 200 else { lastError = "HTTP \(http.statusCode) for \(date)"; continue }
                guard Self.looksLikeJPEG(data) else { lastError = "not a JPEG for \(date)"; continue }
                try data.write(to: dest, options: .atomic)
                return .downloaded(date: date)
            } catch {
                lastError = error.localizedDescription
            }
        }
        return .failed(lastError)
    }

    static func looksLikeJPEG(_ data: Data) -> Bool {
        data.count > 10_000 && data[data.startIndex] == 0xFF && data[data.startIndex + 1] == 0xD8
    }
}
