import Darwin
import Foundation
import IOKit

func registry(_ kind: String, _ key: String) -> [Any] {
  registryEntries(kind, key).map { $0.1 }
}
private func registryEntries(_ kind: String, _ key: String) -> [(UInt64, Any)] {
  var iterator: io_iterator_t = 0
  guard
    IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching(kind), &iterator)
      == KERN_SUCCESS
  else { return [] }
  defer { IOObjectRelease(iterator) }
  var results: [(UInt64, Any)] = []
  while true {
    let service = IOIteratorNext(iterator)
    if service == 0 { break }
    defer { IOObjectRelease(service) }
    if let value = IORegistryEntryCreateCFProperty(
      service, key as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue()
    {
      var id: UInt64 = 0
      if IORegistryEntryGetRegistryEntryID(service, &id) == KERN_SUCCESS {
        results.append((id, value))
      }
    }
  }
  return results
}
struct Counters {
  var last: [String: [UInt64]] = [:]
  var time = 0.0
  mutating func rates(_ values: [String: [UInt64]], _ now: Double) -> [Double]? {
    defer {
      last = values
      time = now
    }
    guard now > time, !values.isEmpty else { return nil }
    var result = [0.0, 0.0]
    var valid = false
    for (key, current) in values {
      guard let before = last[key], current[0] >= before[0], current[1] >= before[1] else {
        continue
      }
      valid = true
      for i in 0...1 { result[i] += Double(current[i] - before[i]) / (now - time) / 1e6 }
    }
    return valid ? result : nil
  }
}
func speed(_ v: Double) -> String {
  v < 1 ? decimal(v * 1000, 1) + " kB/s" : decimal(v, 2) + " MB/s"
}
struct NetworkMonitor {
  var upload: Double?
  var counter = Counters()
  mutating func sample(_ now: Double) -> (Double, [(String, String)])? {
    var mib: [Int32] = [CTL_NET, PF_ROUTE, 0, 0, NET_RT_IFLIST2, 0]
    var length = 0
    guard sysctl(&mib, 6, nil, &length, nil, 0) == 0 else { return nil }
    var bytes = [UInt8](repeating: 0, count: length)
    guard sysctl(&mib, 6, &bytes, &length, nil, 0) == 0 else { return nil }
    var links: [String: [UInt64]] = [:]
    bytes.withUnsafeBytes { buf in
      var offset = 0
      while offset + 4 <= length {
        let len = Int(buf.loadUnaligned(fromByteOffset: offset, as: UInt16.self))
        guard len >= 4, offset + len <= length else { break }
        defer { offset += len }
        guard buf[offset + 3] == RTM_IFINFO2, len >= MemoryLayout<if_msghdr2>.size else { continue }
        let msg = buf.loadUnaligned(fromByteOffset: offset, as: if_msghdr2.self)
        var name = [CChar](repeating: 0, count: Int(IFNAMSIZ))
        guard if_indextoname(UInt32(msg.ifm_index), &name) != nil, msg.ifm_flags & IFF_UP != 0
        else { continue }
        let key = String(cString: name)
        guard key.hasPrefix("en"), msg.ifm_data.ifi_ibytes > 0 || msg.ifm_data.ifi_obytes > 0 else {
          continue
        }
        links[key] = [msg.ifm_data.ifi_ibytes, msg.ifm_data.ifi_obytes]
      }
    }
    guard let rates = counter.rates(links, now) else {
      upload = nil
      return nil
    }
    upload = rates[1]
    func sum(_ index: Int) -> String {
      String(links.values.reduce(UInt64(0)) { $0 + $1[index] }) + " B"
    }
    return (
      rates[0],
      [
        ("Upload", speed(rates[1])), ("Interfaces", links.keys.sorted().joined(separator: ", ")),
        ("Received", sum(0)), ("Sent", sum(1)),
      ]
    )
  }
}
struct DiskMonitor {
  var counter = Counters()
  mutating func sample(_ now: Double) -> (Double, [(String, String)])? {
    guard let fs = try? FileManager.default.attributesOfFileSystem(forPath: "/System/Volumes/Data"),
      let size = fs[.systemSize] as? NSNumber, let free = fs[.systemFreeSize] as? NSNumber,
      size.doubleValue > 0
    else { return nil }
    var drivers: [String: [UInt64]] = [:]
    let stats = registryEntries("IOBlockStorageDriver", "Statistics")
    for (id, entry) in stats {
      guard let data = entry as? [String: NSNumber], let read = data["Bytes (Read)"],
        let write = data["Bytes (Write)"]
      else { continue }
      drivers[String(id)] = [read.uint64Value, write.uint64Value]
    }
    let rates = counter.rates(drivers, now)
    return (
      (size.doubleValue - free.doubleValue) / 1e9,
      [
        ("Free", decimal(free.doubleValue / 1e9) + " GB"),
        ("Total", decimal(size.doubleValue / 1e9) + " GB"),
        ("Read", rates.map { speed($0[0]) } ?? "N/A"), ("Write", rates.map { speed($0[1]) } ?? "N/A"),
      ]
    )
  }
}
