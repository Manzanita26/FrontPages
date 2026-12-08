import Foundation
import FrontPagesCore

// Headless runner for testing the download + cleanup logic end to end.
// Usage: fp-cli [--folder PATH] [--ids a,b,c]
var args = Array(CommandLine.arguments.dropFirst())
func value(_ flag: String) -> String? {
    guard let i = args.firstIndex(of: flag), i + 1 < args.count else { return nil }
    return args[i + 1]
}
let storage = value("--folder").map { Storage(root: URL(fileURLWithPath: $0, isDirectory: true)) } ?? Storage()
var config = try storage.load()
if let ids = value("--ids") { config.enabled = ids.split(separator: ",").map(String.init) }

print("Folder: \(storage.root.path)\nPapers: \(config.enabled.count)")
let summary = await DailyJob.run(config: config, storage: storage)
print(summary.text)
for f in summary.failures { print("  unavailable: \(f.id) — \(f.reason)") }
for d in summary.cleanup.deleted { print("  removed: \(d)") }
