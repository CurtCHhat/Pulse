import Darwin
import Foundation

let pulseHost = mach_host_self()
struct CPUMonitor {
  private var previous: [UInt32] = []
  mutating func sample() -> ([Double], [Double])? {
    var count: natural_t = 0
    var length: mach_msg_type_number_t = 0
    var info: processor_info_array_t?
    guard
      host_processor_info(pulseHost, PROCESSOR_CPU_LOAD_INFO, &count, &info, &length)
        == KERN_SUCCESS, let info
    else { return nil }
    defer {
      vm_deallocate(mach_task_self_, vm_address_t(UInt(bitPattern: info)), vm_size_t(length) * 4)
    }
    let ticks = UnsafeBufferPointer(start: info, count: Int(length)).map { UInt32(bitPattern: $0) }
    defer { previous = ticks }
    guard ticks.count == previous.count, ticks.count == Int(count) * 4 else { return nil }
    var sums = [0.0, 0.0, 0.0]
    var cores: [Double] = []
    for i in stride(from: 0, to: ticks.count, by: 4) {
      func diff(_ j: Int) -> Double { Double(ticks[i + j] &- previous[i + j]) }
      let values = [diff(0) + diff(3), diff(1), diff(2)]
      let total = values.reduce(0, +)
      guard total > 0 else { return nil }
      for k in 0...2 { sums[k] += values[k] }
      cores.append(100 * (values[0] + values[1]) / total)
    }
    let total = sums.reduce(0, +)
    return (sums.map { $0 * 100 / total }, cores)
  }
}
