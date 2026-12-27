import SwiftUI

@main struct SleepCheck {
  @MainActor static func main() async throws {
    _ = NSApplication.shared
    let id = "PulseSleep." + UUID().uuidString
    let prefs = UserDefaults(suiteName: id)!
    let url = URL.temporaryDirectory.appending(path: id)
    defer {
      prefs.removePersistentDomain(forName: id)
      try? FileManager.default.removeItem(at: url)
    }
    let center = NotificationCenter()
    let model = Model(prefs: prefs, notifications: center, archive: url)
    let long = CommandLine.arguments.contains("--long")
    try await Task.sleep(for: .seconds(long ? 122 : 3))
    let before = model.history.series
    let network = model.upload.series
    precondition((before[.cpu]?.count ?? 0) >= (long ? 100 : 1))
    center.post(name: NSWorkspace.willSleepNotification, object: nil)
    let start = Date.timeIntervalSinceReferenceDate
    try await Task.sleep(for: .seconds(long ? 8 : 2))
    precondition(model.history.series.mapValues(\.count) == before.mapValues(\.count))
    precondition(model.upload.series.mapValues(\.count) == network.mapValues(\.count))
    let end = Date.timeIntervalSinceReferenceDate
    center.post(name: NSWorkspace.didWakeNotification, object: nil)
    center.post(name: NSWorkspace.didWakeNotification, object: nil)
    try await Task.sleep(for: .milliseconds(500))
    precondition(!model.latest(.cpu).available && !model.latest(.network).available)
    precondition(model.tasks.allSatisfy { $0.cpu == nil })
    try await Task.sleep(for: .seconds(3))
    for page in [Page.cpu, .memory, .gpu, .network, .storage, .temperature, .energy] {
      guard let old = before[page], !old.isEmpty else { continue }
      let all = model.history.series[page]!
      precondition(all.first?.time == old.first?.time && all.count > old.count)
      precondition(all[old.count].startsSegment && all[old.count].time >= end)
      precondition(!all.contains { $0.time > start && $0.time < end })
      precondition(
        model.history.reading(page, .minute).points.allSatisfy {
          $0.time >= Date.timeIntervalSinceReferenceDate - 60.1
        })
      print(page.rawValue, old.count, all.count)
    }
    if let old = network[.network], !old.isEmpty {
      precondition(model.upload.series[.network]![old.count].startsSegment)
    }
    center.post(name: NSWorkspace.willSleepNotification, object: nil)
    let copy = Model(prefs: prefs, notifications: NotificationCenter(), archive: url)
    precondition(copy.history.series[.cpu]?.count == model.history.series[.cpu]?.count)
    precondition(copy.history.samples.isEmpty)
    print("SLEEP PASS", end - start)
  }
}
