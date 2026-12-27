import Darwin
import Foundation

struct Batch {
  let time = Date.timeIntervalSinceReferenceDate
  var values: [Page: Sample] = [:]
  var cores: [Double]?
  var rows: [TaskRow]?
  var chip: String?
  var upload: Double?
}
actor SystemMonitorService {
  nonisolated let sensors = SensorMonitor()
  var cpu = CPUMonitor(), net = NetworkMonitor(), disk = DiskMonitor(), process = ProcessMonitor()
  var last = 0.0
  var processTime = 0.0
  func read(processes: Bool, dashboard: Bool = true) -> Batch {
    var batch = Batch()
    let now = ProcessInfo.processInfo.systemUptime
    if now - last > 10 || now <= last {
      cpu = CPUMonitor()
      net = NetworkMonitor()
      disk = DiskMonitor()
    }
    last = now
    if processes {
      if now - processTime > 6 { process = ProcessMonitor() }
      processTime = now
      batch.rows = process.sample(now)
    } else {
      process = ProcessMonitor()
    }
    let count = batch.rows?.count ?? Int(proc_listallpids(nil, 0))
    if let (totals, cores) = cpu.sample() {
      batch.cores = cores
      batch.values[.cpu] = Sample(
        totals[0] + totals[1], "%",
        zip(["User", "System", "Idle"], totals).map { ($0, decimal($1) + "%") } + [
          ("Processes", count > 0 ? String(count) : "—"), ("Cores", String(cores.count)),
        ])
    } else {
      batch.values[.cpu] = Sample(nil, "%", [])
      batch.cores = []
    }
    let memory = MemoryMonitor.sample()
    batch.values[.memory] = Sample(memory?.0, "GiB", memory?.1 ?? [])
    if dashboard {
      let network = net.sample(now)
      batch.upload = net.upload
      batch.values[.network] = Sample(network?.0, "MB/s", network?.1 ?? [])
      let storage = disk.sample(now)
      batch.values[.storage] = Sample(storage?.0, "GB", storage?.1 ?? [])
    } else {
      net = NetworkMonitor()
      disk = DiskMonitor()
    }
    let gpu = registry("IOAccelerator", "PerformanceStatistics").first as? [String: NSNumber]
    let load = gpu?["Device Utilization %"]?.doubleValue
    if let load, (0...100).contains(load) {
      let cores = registry("IOAccelerator", "gpu-core-count").first as? NSNumber
      func stat(_ key: String) -> String {
        gpu?[key + " Utilization %"].map { decimal($0.doubleValue, 0) + "%" } ?? "—"
      }
      batch.values[.gpu] = Sample(
        load, "%",
        [
          ("GPU cores", cores?.stringValue ?? "—"), ("Renderer", stat("Renderer")),
          ("Idle", decimal(100 - load, 0) + "%"), ("Tiler", stat("Tiler")),
        ])
    } else {
      batch.values[.gpu] = Sample(nil, "%", [])
    }
    return batch
  }
}
actor SensorMonitor {
  func read() -> Batch {
    var b = Batch()
    b.chip = registry("IOAccelerator", "model").first as? String
    let values = TemperatureMonitor.read()
    func average(_ prefix: String) -> Double? {
      let group = values.filter { $0.key.hasPrefix(prefix) && $0.value > 10 }.values
      return group.isEmpty ? nil : group.reduce(0, +) / Double(group.count)
    }
    func temp(_ n: Double?) -> String { n.map { decimal($0) + " °C" } ?? "—" }
    let cpu = average("Tp")
    b.values[.temperature] = Sample(
      cpu, "°C",
      [
        ("CPU", temp(cpu)), ("GPU", temp(average("Tg"))), ("Battery", temp(average("TB"))),
        ("TH0x", temp(average("TH"))), ("Ts0P", temp(average("Ts"))),
      ])
    func battery(_ key: String) -> NSNumber? {
      registry("AppleSmartBattery", key).first as? NSNumber
    }
    let level = battery("CurrentCapacity").map { $0.stringValue + "%" } ?? "—"
    let power = battery("ExternalConnected").map { $0.boolValue ? "Adapter" : "Battery" } ?? "—"
    let status =
      battery("IsCharging").map {
        $0.boolValue ? "Charging" : power == "Battery" ? "Discharging" : "Not charging"
      } ?? "—"
    let thermal =
      ["Nominal", "Fair", "Serious", "Critical"][
        safe: ProcessInfo.processInfo.thermalState.rawValue] ?? "—"
    b.values[.energy] = Sample(
      values["PSTR"], "W",
      [
        ("Battery", level), ("Source", power), ("Status", status),
        ("Cycles", battery("CycleCount")?.stringValue ?? "—"), ("Thermal state", thermal),
      ])
    return b
  }
}
extension Array {
  fileprivate subscript(safe index: Int) -> Element? { indices.contains(index) ? self[index] : nil }
}
