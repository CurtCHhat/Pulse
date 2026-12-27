import Darwin
import Foundation

struct TaskRow: Identifiable {
  let id: Int32
  let name: String
  let cpu: Double?
  let rss: Double?
  let change: Double?
  let growth: Double?
}
struct ProcessMonitor {
  struct Entry {
    let start: UInt64
    let time: UInt64
    let rss: Double
    let cpu: Double?
  }
  private var old: [Int32: Entry] = [:]
  private var last = 0.0
  private let nsPerTick: Double = {
    var tb = mach_timebase_info_data_t()
    mach_timebase_info(&tb)
    return Double(tb.numer) / Double(tb.denom)
  }()
  mutating func sample(_ now: Double) -> [TaskRow] {
    let capacity = Int(proc_listallpids(nil, 0)) + 128
    guard capacity > 128 else { return [] }
    var ids = [Int32](repeating: 0, count: capacity)
    let count = proc_listallpids(&ids, Int32(capacity * 4))
    guard count > 0 else { return [] }
    var next: [Int32: Entry] = [:]
    var rows: [TaskRow] = []
    for pid in ids.prefix(Int(count)) where pid >= 0 {
      var info = proc_taskallinfo()
      let size = Int32(MemoryLayout.size(ofValue: info))
      guard proc_pidinfo(pid, PROC_PIDTASKALLINFO, 0, &info, size) == size else {
        var name = [CChar](repeating: 0, count: 256)
        let available = proc_name(pid, &name, 256) > 0
        rows.append(
          TaskRow(
            id: pid, name: available ? String(cString: name) : "Restricted", cpu: nil, rss: nil,
            change: nil, growth: nil))
        continue
      }
      var name = withUnsafeBytes(of: info.pbsd.pbi_name) {
        String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self)
      }
      if name.utf8.count >= 31 {
        var path = [CChar](repeating: 0, count: 4096)
        if proc_pidpath(pid, &path, 4096) > 0 {
          name = (String(cString: path) as NSString).lastPathComponent
        }
      }
      let short = withUnsafeBytes(of: info.pbsd.pbi_comm) {
        String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self)
      }
      let t = info.ptinfo
      let start = info.pbsd.pbi_start_tvsec * 1_000_000 + info.pbsd.pbi_start_tvusec
      let time = t.pti_total_user + t.pti_total_system
      let rss = Double(t.pti_resident_size) / 1_048_576
      var cpu: Double?
      var change: Double?
      var growth: Double?
      if let prev = old[pid], prev.start == start, time >= prev.time, now > last {
        let load = Double(time - prev.time) * nsPerTick / 1e7 / (now - last)
        cpu = load
        change = prev.cpu.map { load - $0 }
        growth = rss - prev.rss
      }
      next[pid] = Entry(start: start, time: time, rss: rss, cpu: cpu)
      rows.append(
        TaskRow(
          id: pid, name: name.isEmpty ? short : name, cpu: cpu, rss: rss, change: change,
          growth: growth))
    }
    old = next
    last = now
    return rows.sorted { ($0.cpu ?? -1) > ($1.cpu ?? -1) }
  }
}
