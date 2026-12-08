import FrontPagesCore
import SwiftUI

struct SettingsView: View {
    @Bindable var model: AppModel

    var body: some View {
        TabView {
            PapersView(model: model).tabItem { Label("Newspapers", systemImage: "newspaper") }
            GeneralView(model: model).tabItem { Label("General", systemImage: "gearshape") }
        }
        .padding()
        .frame(minWidth: 760, minHeight: 520)
    }
}

// MARK: - Newspapers

enum BrowseMode: String, CaseIterable, Identifiable {
    case region = "Region", country = "Country", city = "City", leaning = "Political Leaning"
    var id: String { rawValue }

    func key(for p: Paper) -> String {
        switch self {
        case .region: p.region
        case .country: p.country
        case .city: p.cityKey
        case .leaning: p.leaning.label
        }
    }

    func sortedKeys(_ papers: [Paper]) -> [String] {
        let keys = Set(papers.map(key(for:)))
        switch self {
        case .region: return Catalog.regions.filter(keys.contains)
        case .leaning: return Leaning.allCases.map(\.label).filter(keys.contains)
        default: return keys.sorted()
        }
    }
}

struct PapersView: View {
    @Bindable var model: AppModel
    private var mode: BrowseMode { model.browseMode }

    private var searching: Bool { !model.search.trimmingCharacters(in: .whitespaces).isEmpty }

    private var groups: [String] { mode.sortedKeys(Catalog.all) }

    private var visiblePapers: [Paper] {
        if searching {
            let q = model.search.lowercased()
            return Catalog.all.filter { [$0.name, $0.city, $0.country].contains { s in s.lowercased().contains(q) } }
        }
        guard let g = model.selectedGroup else { return [] }
        return Catalog.all.filter { mode.key(for: $0) == g }.sorted { $0.name < $1.name }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Picker("Browse by", selection: $model.browseMode) {
                    ForEach(BrowseMode.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                TextField("Search all papers", text: $model.search)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 200)
            }

            if model.browseMode == .leaning {
                Text("Leaning tags come from AllSides ratings. Papers they haven't rated are Unrated.")
                    .font(.caption).foregroundStyle(.secondary)
            }

            HStack(spacing: 12) {
                List(groups, id: \.self, selection: $model.selectedGroup) { g in
                    let ids = Catalog.all.filter { mode.key(for: $0) == g }.map(\.id)
                    let on = ids.filter(model.isEnabled).count
                    HStack {
                        Text(g)
                        Spacer()
                        Text("\(on)/\(ids.count)").foregroundStyle(.secondary).monospacedDigit()
                    }
                    .tag(g)
                }
                .frame(width: 230)
                .disabled(searching)

                VStack(alignment: .leading, spacing: 6) {
                    if !searching, let g = model.selectedGroup {
                        HStack {
                            Text(g).font(.headline)
                            Spacer()
                            Button("Select All") { model.set(visiblePapers.map(\.id), enabled: true) }
                            Button("Select None") { model.set(visiblePapers.map(\.id), enabled: false) }
                        }
                    } else if searching {
                        Text("Search results").font(.headline)
                    }
                    if visiblePapers.isEmpty {
                        Spacer()
                        Text(searching ? "No matches." : "Choose a group on the left.")
                            .foregroundStyle(.secondary).frame(maxWidth: .infinity)
                        Spacer()
                    } else {
                        List(visiblePapers) { p in
                            Toggle(isOn: Binding(get: { model.isEnabled(p.id) }, set: { model.set(p.id, enabled: $0) })) {
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(p.name)
                                    Text("\(p.city), \(p.country)" + (p.evidence.isEmpty ? "" : " · \(p.leaning.label) (" + p.evidence.map { "\($0.source.shortName): \($0.ratingText)" }.joined(separator: "; ") + ")"))
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
            }

            Text("\(model.config.enabled.count) papers enabled. Selections from every view combine, and save immediately.")
                .font(.caption).foregroundStyle(.secondary)
        }
        .onAppear { model.selectedGroup = model.selectedGroup ?? groups.first }
        .onChange(of: model.browseMode) { model.selectedGroup = groups.first }
    }
}

// MARK: - General

struct GeneralView: View {
    @Bindable var model: AppModel

    var body: some View {
        Form {
            Toggle("Launch FrontPages at login", isOn: Binding(
                get: { model.launchAtLogin }, set: { model.launchAtLogin = $0 }))
            if let msg = model.loginItemMessage {
                Text(msg).font(.caption).foregroundStyle(.orange)
            }
            Text("Off by default. When on, FrontPages starts at login so the daily download can run.")
                .font(.caption).foregroundStyle(.secondary)

            DatePicker("Download daily at", selection: Binding(
                get: {
                    Calendar.current.date(bySettingHour: model.config.schedule.hour, minute: model.config.schedule.minute,
                                          second: 0, of: Date()) ?? Date()
                },
                set: {
                    let c = Calendar.current.dateComponents([.hour, .minute], from: $0)
                    model.setScheduleTime(hour: c.hour ?? 7, minute: c.minute ?? 0)
                }), displayedComponents: .hourAndMinute)
            Text("Covers are fetched once a day at this time while FrontPages is running. If some aren't published yet, it retries up to \(DailySchedule.retryDelays.count) more times that day. If the Mac was off or asleep, one catch-up download runs at launch or wake.")
                .font(.caption).foregroundStyle(.secondary)

            Section {
                Label("The FrontPages folder is cleared daily", systemImage: "exclamationmark.triangle")
                Text("After each successful download, covers from earlier days are deleted so the folder only holds the current ones. Copy any covers you want to keep into another folder. Other files you put in the folder are never touched.")
                    .font(.caption).foregroundStyle(.secondary)
            }

            LabeledContent("Folder") {
                Button("Open ~/Pictures/FrontPages") { model.openFolder() }
            }
            LabeledContent("Status") { Text(model.status).foregroundStyle(.secondary) }
            Button("Download Now") { model.runNow() }.disabled(model.isRunning)
        }
        .formStyle(.grouped)
    }
}
