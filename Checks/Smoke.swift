import SwiftUI

@main struct Smoke {
  @MainActor static func main() async {
    _ = NSApplication.shared
    precondition(HardwareInfo.model != "N/A" && !HardwareInfo.model.isEmpty)
    precondition(HardwareInfo.processor != "N/A" && !HardwareInfo.processor.isEmpty)
    precondition(Int(HardwareInfo.cpuCores) == sysValue("hw.physicalcpu", Int32(0)).map(Int.init))
    precondition(HardwareInfo.memory == decimal(Double(ProcessInfo.processInfo.physicalMemory) / gib, 0) + " GiB RAM")
    precondition(HardwareInfo.macOS.hasPrefix(String(ProcessInfo.processInfo.operatingSystemVersion.majorVersion) + "."))
    #if arch(arm64)
      precondition(HardwareInfo.architecture == "arm64")
    #endif
    if let cores = HardwareInfo.gpuCoreCount, cores > 0 {
      precondition(HardwareInfo.gpuCores == String(cores))
    } else {
      precondition(HardwareInfo.gpuCores == "N/A")
    }
    print("System info:", HardwareInfo.model, HardwareInfo.processor, HardwareInfo.cpuCores,
      HardwareInfo.gpuCores, HardwareInfo.memory, HardwareInfo.macOS, HardwareInfo.architecture)

    let service = SystemMonitorService()
    let suite = "PulseTests." + UUID().uuidString
    let prefs = UserDefaults(suiteName: suite)!
    defer { prefs.removePersistentDomain(forName: suite) }
    let m = Model(prefs: prefs, run: false)
    var counters = Counters()
    precondition(counters.rates(["en0": [100, 500]], 10) == nil)
    precondition(counters.rates(["en0": [2_000_100, 1_000_500]], 12) == [1, 0.5])
    precondition(counters.rates(["en0": [0, 0]], 13) == nil)
    precondition(counters.rates(["en1": [123, 432]], 14) == nil)
    var history = MetricsHistory()
    let now = Date.timeIntervalSinceReferenceDate
    for i in [3700, 1800, 120, 0] {
      history.update(.cpu, Sample(Double(i), "%", []), now - Double(i))
    }
    precondition(
      history.reading(.cpu, .minute).points.count == 1
        && history.reading(.cpu, .hour).points.count == 3)
    for i in 0..<4 {
      let b = await service.read(processes: true)
      m.apply(b)
      m.apply(await service.sensors.read())
      if i > 0 {
        precondition(m.cores.count == ProcessInfo.processInfo.processorCount)
        precondition(m.tasks.contains { $0.id == getpid() && $0.cpu != nil })
        precondition(m.data(.memory).current > 0 && m.data(.memory).current <= ram)
        for page in Page.metrics where page != .processes {
          let r = m.data(page)
          print(page.rawValue, r.value, r.unit, r.facts.map { $0.1 }, r.points.count)
        }
        print("Top", m.tasks.first?.id ?? -1, m.tasks.first?.cpu ?? -1, "total", m.tasks.count)
      }
      try? await Task.sleep(nanoseconds: 1_000_000_000)
    }
    for size in [CGSize(width: 840, height: 580), CGSize(width: 1160, height: 800)] {
      for page in Page.allCases {
        m.page = page
        let view = DashboardView().environmentObject(m).environment(
          \.colorScheme, size.width == 840 ? .light : .dark
        ).frame(width: size.width, height: size.height)
        let host = NSHostingView(rootView: view)
        host.frame = CGRect(origin: .zero, size: size)
        host.layoutSubtreeIfNeeded()
        precondition(host.fittingSize == size)
      }
    }
    for count in [8, 24] {
      m.page = .cpu
      m.cores = Array(repeating: 25, count: count)
      let view = DashboardView().environmentObject(m).frame(width: 840, height: 580)
      let host = NSHostingView(rootView: view)
      host.frame = CGRect(x: 0, y: 0, width: 840, height: 580)
      host.layoutSubtreeIfNeeded()
      precondition(host.fittingSize == CGSize(width: 840, height: 580))
    }
    for hidden in [Set<Page>(), Set(Page.menu)] {
      m.menuHidden = hidden
      let host = NSHostingView(rootView: MenuBarPopover().environmentObject(m))
      precondition(host.fittingSize.width == 318)
    }
    m.span = .quarter
    m.theme = "Light"
    m.hidden = [.memory]
    m.interval = 2
    let copy = Model(prefs: prefs, run: false)
    precondition(
      copy.hidden == [.memory] && copy.menuHidden == Set(Page.menu) && copy.interval == 2
        && copy.span == .quarter && copy.theme == "Light")
    print("PASS")
  }
}
