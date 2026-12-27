import Combine
import SwiftUI

enum Page: String, CaseIterable, Codable {
  case overview = "Overview"
  case cpu = "CPU"
  case memory = "Memory"
  case gpu = "GPU"
  case temperature = "Temperature"
  case energy = "Energy"
  case network = "Network"
  case storage = "Storage"
  case processes = "Processes"
  case settings = "Settings"
  static let metrics = Array(allCases.dropFirst().dropLast())
  static let menu: [Page] = [.cpu, .memory, .gpu]
  var symbol: String {
    switch self {
    case .overview: "square.grid.2x2"
    case .cpu: "cpu"
    case .memory: "memorychip"
    case .gpu: "square.3.layers.3d"
    case .temperature: "thermometer.medium"
    case .energy: "bolt"
    case .network: "arrow.up.arrow.down"
    case .storage: "internaldrive"
    case .processes: "list.bullet.rectangle"
    case .settings: "gearshape"
    }
  }
  var title: String { self == .cpu || self == .gpu ? rawValue + " Usage" : rawValue }

}

enum Span: String, CaseIterable {
  case minute = "1m"
  case five = "5m"
  case quarter = "15m"
  case hour = "1h"
  var seconds: Int { [60, 300, 900, 3600][Self.allCases.firstIndex(of: self)!] }
}
typealias Facts = [(String, String)]
struct Sample {
  let value: Double?
  let unit: String
  let facts: Facts
  init(_ value: Double?, _ unit: String, _ facts: Facts) {
    self.value = value
    self.unit = unit
    self.facts = facts
  }
}
struct Point: Codable {
  let startsSegment: Bool
  let time: Double
  let value: Double
}
struct Reading {
  let sample: Sample?
  let points: [Point]
  var facts: Facts { sample?.facts ?? [] }
  var available: Bool { sample?.value != nil }
  var unit: String { sample?.unit ?? "" }
  var current: Double { sample?.value ?? 0 }
  var value: String { available ? format(current) : "—" }
  func format(_ n: Double) -> String {
    decimal(n, unit == "%" ? 0 : unit == "MB/s" ? 3 : unit == "GiB" ? 2 : 1)
  }
}
struct MetricsHistory {
  var samples: [Page: Sample] = [:]
  var series: [Page: [Point]] = [:]
  mutating func update(_ page: Page, _ sample: Sample, _ time: Double, interval: Int = 1) {
    let cadence = Double(page == .energy || page == .temperature ? max(2, interval) : interval)
    let split =
      samples[page]?.value == nil || time - (series[page]?.last?.time ?? 0) > cadence * 1.7
    samples[page] = sample
    guard let value = sample.value else { return }
    if let previous = series[page]?.last, previous.time >= time { series[page] = [] }
    series[page, default: []].append(Point(startsSegment: split, time: time, value: value))
    if let first = series[page]?.first, first.time < time - 3600 {
      series[page]?.removeAll { $0.time < time - 3600 }
    }
  }
  func reading(_ page: Page, _ span: Span) -> Reading {
    let cutoff = Date.timeIntervalSinceReferenceDate - Double(span.seconds)
    let all = series[page] ?? []
    let start = all.lastIndex { $0.time < cutoff }.map { $0 + 1 } ?? 0
    return Reading(sample: samples[page], points: start == 0 ? all : Array(all[start...]))
  }
}
final class Model: ObservableObject {
  let prefs: UserDefaults
  @Published var page = Page.overview {
    didSet { if page != .overview && page != .processes { tasks = [] } }
  }
  @Published var span: Span { didSet { prefs.set(span.rawValue, forKey: "range") } }
  @Published var hidden: Set<Page> { didSet { prefs.set(hidden.map(\.rawValue), forKey: "cards") } }
  @Published var menuHidden: Set<Page> {
    didSet { prefs.set(menuHidden.map(\.rawValue), forKey: "menu") }
  }
  @Published var theme: String { didSet { prefs.set(theme, forKey: "theme") } }
  @Published var interval: Int {
    didSet {
      prefs.set(interval, forKey: "interval")
      start()
    }
  }
  var scheme: ColorScheme? { theme == "System" ? nil : theme == "Dark" ? .dark : .light }
  var history = MetricsHistory()
  var tasks: [TaskRow] = []
  var cores: [Double] = []
  var dashboard = true
  var chip = ""
  var upload = MetricsHistory()
  private var service = SystemMonitorService()
  private var asleep = false
  private var observers = Set<AnyCancellable>()
  private let archive: URL?
  private var job: Task<Void, Never>?
  private var slow: Task<Void, Never>?
  init(
    prefs: UserDefaults = .standard, run: Bool = true,
    notifications: NotificationCenter = NSWorkspace.shared.notificationCenter,
    archive: URL? = URL.applicationSupportDirectory.appending(path: "Pulse/History.plist")
  ) {
    self.archive = archive
    self.prefs = prefs
    span = Span(rawValue: prefs.string(forKey: "range") ?? "") ?? .minute
    hidden = Set((prefs.stringArray(forKey: "cards") ?? []).compactMap(Page.init))
    menuHidden = Set((prefs.stringArray(forKey: "menu") ?? []).compactMap(Page.init))
    theme = prefs.string(forKey: "theme") ?? "Dark"
    let seconds = prefs.integer(forKey: "interval")
    interval = [1, 2, 5].contains(seconds) ? seconds : 1
    if run {
      restoreHistory()
      notifications.publisher(for: NSWorkspace.willSleepNotification).sink { [weak self] _ in
        self?.sleep()
      }.store(in: &observers)
      notifications.publisher(for: NSWorkspace.didWakeNotification).sink { [weak self] _ in
        self?.wake()
      }.store(in: &observers)
      NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification).sink {
        [weak self] _ in self?.saveHistory()
      }.store(in: &observers)
      start()
    }
  }
  deinit {
    job?.cancel()
    slow?.cancel()
  }
  func latest(_ p: Page) -> Reading { Reading(sample: history.samples[p], points: []) }
  func data(_ p: Page) -> Reading { history.reading(p, span) }
  func apply(_ batch: Batch) {
    objectWillChange.send()
    for (page, sample) in batch.values where dashboard || Page.menu.contains(page) {
      history.update(page, sample, batch.time, interval: interval)
    }
    if dashboard, batch.values[.network] != nil {
      upload.update(.network, Sample(batch.upload, "MB/s", []), batch.time, interval: interval)
    }
    if dashboard, let rows = batch.rows, page == .processes || page == .overview { tasks = rows }
    if let c = batch.cores { cores = c }
    if let name = batch.chip { chip = name }
  }
  private func sleep() {
    guard !asleep else { return }
    asleep = true
    job?.cancel()
    slow?.cancel()
    saveHistory()
  }
  private func wake() {
    guard asleep else { return }
    asleep = false
    objectWillChange.send()
    history.samples.removeAll()
    upload.samples.removeAll()
    tasks = []
    cores = []
    // Mach uptime excludes sleep. A new collector primes every delta independently.
    service = SystemMonitorService()
    start()
  }
  private func start() {
    guard !asleep else { return }
    job?.cancel()
    slow?.cancel()
    slow = nil
    job = Task { @MainActor [weak self, service, interval] in
      var nextSlow = 0.0
      while !Task.isCancelled {
        let now = ProcessInfo.processInfo.systemUptime
        let visible = self?.dashboard == true
        let processes =
          visible
          && (self?.page == .processes
            || (self?.page == .overview && self?.hidden.contains(.processes) == false))
        if visible && now >= nextSlow && self?.slow == nil {
          nextSlow = now + Double(max(2, interval)) - 0.05
          self?.slow = Task { @MainActor [weak self] in
            let batch = await service.sensors.read()
            guard !Task.isCancelled else { return }
            self?.apply(batch)
            self?.slow = nil
          }
        }
        let batch = await service.read(processes: processes, dashboard: visible)
        guard !Task.isCancelled else { return }
        self?.apply(batch)
        let delay = max(0.1, Double(interval) - (ProcessInfo.processInfo.systemUptime - now))
        try? await Task.sleep(nanoseconds: UInt64(delay * 1e9))
      }
    }
  }
}

private struct HistoryArchive: Codable {
  let series: [Page: [Point]]
  let upload: [Point]
}
extension Model {
  fileprivate func saveHistory() {
    guard let archive else { return }
    do {
      let data = try PropertyListEncoder().encode(
        HistoryArchive(series: history.series, upload: upload.series[.network] ?? []))
      try FileManager.default.createDirectory(
        at: archive.deletingLastPathComponent(), withIntermediateDirectories: true)
      try data.write(to: archive, options: .atomic)
    } catch { NSLog("Pulse history save failed: %@", error.localizedDescription) }
  }
  fileprivate func restoreHistory() {
    guard let archive, let data = try? Data(contentsOf: archive),
      let saved = try? PropertyListDecoder().decode(HistoryArchive.self, from: data)
    else { return }
    let now = Date.timeIntervalSinceReferenceDate
    func recent(_ points: [Point]) -> [Point] {
      points.suffix(3601).filter {
        $0.time <= now && $0.time >= now - 3600 && $0.value.isFinite && $0.value >= 0
      }
    }
    history.series = saved.series.mapValues(recent)
    upload.series[.network] = recent(saved.upload)
  }
}
