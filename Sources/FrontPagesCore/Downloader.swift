import Foundation

public enum DownloadResult: Equatable {
    case downloaded(date: String)
    case alreadyHave(date: String)
    case failed(String)
}

private final class NoRedirectDelegate: NSObject, URLSessionTaskDelegate, @unchecked Sendable {
    func urlSession(_ session: URLSession, task: URLSessionTask,
                    willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest,
                    completionHandler: @escaping (URLRequest?) -> Void) {
        // Kiosko returns 302 for missing covers; refusing redirects lets us treat 302 directly as a miss.
        completionHandler(nil)
    }
}

public struct FrontPageDownloader {
    public static let userAgent = "FrontPages/1.1 (personal screensaver downloader)"
    private static let noRedirect = NoRedirectDelegate()

    public var baseURL: URL
    public var kioskoBaseURL: URL
    public var session: URLSession
    /// How many days back to look if today's cover isn't published: today, -1, -2.
    public var maxFallbackDays = 2

    public init(baseURL: URL = URL(string: "https://d2dr22b2lm4tvw.cloudfront.net")!,
                kioskoBaseURL: URL = URL(string: "https://img.kiosko.net")!,
                session: URLSession = FrontPageDownloader.makeSession()) {
        self.baseURL = baseURL
        self.kioskoBaseURL = kioskoBaseURL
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

    public func kioskoURL(for ref: KioskoRef, date: String) -> URL {
        var u = kioskoBaseURL
        for part in date.split(separator: "-") {
            u = u.appendingPathComponent(String(part))
        }
        return u.appendingPathComponent(ref.country).appendingPathComponent("\(ref.slug).750.jpg")
    }

    /// Ordered cover URLs to try for `id` on `date` (YYYY-MM-DD).
    public func urls(for id: String, date: String) -> [URL] {
        guard let paper = Catalog.byID[id] else {
            return [url(for: id, date: date)]
        }
        switch paper.primarySource {
        case .freedomForum:
            var list = [url(for: id, date: date)]
            if let fallback = paper.kioskoFallback {
                list.append(kioskoURL(for: fallback, date: date))
            }
            return list
        case .kiosko(let ref):
            return [kioskoURL(for: ref, date: date)]
        }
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
            for candidateURL in urls(for: id, date: date) {
                do {
                    var req = URLRequest(url: candidateURL)
                    req.setValue(Self.userAgent, forHTTPHeaderField: "User-Agent")
                    let (data, resp) = try await session.data(for: req, delegate: Self.noRedirect)
                    guard let http = resp as? HTTPURLResponse else { lastError = "bad response"; continue }
                    // Freedom Forum returns 403 and Kiosko returns 302 or 404 for missing covers, so any non-200 is a miss.
                    guard http.statusCode == 200 else { lastError = "HTTP \(http.statusCode) for \(date)"; continue }
                    guard Self.looksLikeJPEG(data) else { lastError = "not a JPEG for \(date)"; continue }
                    try data.write(to: dest, options: .atomic)
                    return .downloaded(date: date)
                } catch {
                    lastError = error.localizedDescription
                }
            }
        }
        return .failed(lastError)
    }

    static func looksLikeJPEG(_ data: Data) -> Bool {
        data.count > 10_000 && data[data.startIndex] == 0xFF && data[data.startIndex + 1] == 0xD8
    }
}
