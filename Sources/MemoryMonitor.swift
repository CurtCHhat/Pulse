import Darwin
import Foundation

func sysValue<T>(_ key: String, _ initial: T) -> T? {
  var value = initial
  var size = MemoryLayout<T>.size
  return withUnsafeMutableBytes(of: &value) { sysctlbyname(key, $0.baseAddress, &size, nil, 0) }
    == 0 ? value : nil
}
let gib = 1073741824.0
let ram = Double(ProcessInfo.processInfo.physicalMemory) / gib
func decimal(_ value: Double, _ digits: Int = 1) -> String { String(format: "%.*f", digits, value) }
func memoryText(_ value: Double) -> String {
  value < 1 ? decimal(value * 1024, 0) + " MiB" : decimal(value, 2) + " GiB"
}
enum MemoryMonitor {
  static func sample() -> (Double, [(String, String)])? {
    guard ram > 0 else { return nil }
    var vm = vm_statistics64()
    var n = mach_msg_type_number_t(MemoryLayout.size(ofValue: vm) / 4)
    let result = withUnsafeMutablePointer(to: &vm) { ptr in
      ptr.withMemoryRebound(to: integer_t.self, capacity: Int(n)) {
        host_statistics64(pulseHost, HOST_VM_INFO64, $0, &n)
      }
    }
    guard result == KERN_SUCCESS else { return nil }
    let scale = Double(vm_kernel_page_size) / gib
    let wired = Double(vm.wire_count) * scale
    let compressor = Double(vm.compressor_page_count) * scale
    let app = max(0, Double(vm.internal_page_count) - Double(vm.purgeable_count)) * scale
    let free = max(0, Double(vm.free_count) - Double(vm.speculative_count)) * scale
    let swap =
      sysValue("vm.swapusage", xsw_usage()).map { memoryText(Double($0.xsu_used) / gib) } ?? "N/A"
    let pressure =
      [1: "Normal", 2: "Warning", 4: "Critical"][
        Int(sysValue("kern.memorystatus_vm_pressure_level", Int32(0)) ?? 0)] ?? "N/A"
    // Purgeable pages can still be resident. Do not subtract them from used a second time.
    let used = ram - free - Double(vm.external_page_count) * scale
    guard used.isFinite, used >= 0, used <= ram else { return nil }
    return (
      used,
      [
        ("Free pages", memoryText(free)), ("Pressure", pressure), ("App · est.", memoryText(app)),
        ("Wired", memoryText(wired)), ("Compressed", memoryText(compressor)), ("Swap used", swap),
        (
          "Cached · est.",
          memoryText((Double(vm.external_page_count) + Double(vm.purgeable_count)) * scale)
        ), ("Other", memoryText(max(0, used - wired - compressor - app))),
      ]
    )
  }
}
