import Foundation
import IOKit

// Read-only AppleSMC request layout. Only read-info (9) and read-bytes (5).
struct TemperatureMonitor {
  static func read() -> [String: Double] {
    guard (registry("IOAccelerator", "model").first as? String)?.contains("M2") == true else {
      return [:]
    }
    let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSMC"))
    guard service != 0 else { return [:] }
    defer { IOObjectRelease(service) }
    var connection: io_connect_t = 0
    guard IOServiceOpen(service, mach_task_self_, 0, &connection) == KERN_SUCCESS else {
      return [:]
    }
    defer { IOServiceClose(connection) }
    func value(_ key: String) -> Double? {
      var request = [UInt8](repeating: 0, count: 80)
      request.replaceSubrange(0..<4, with: key.utf8.reversed())
      var reply = request
      for command: UInt8 in [9, 5] {
        request[42] = command
        var length = 80
        guard
          IOConnectCallStructMethod(connection, 2, request, 80, &reply, &length) == KERN_SUCCESS,
          length == 80, reply[40] == 0
        else { return nil }
        if command == 9 {
          guard reply[28] == 4, String(decoding: reply[32..<36].reversed(), as: UTF8.self) == "flt "
          else { return nil }
          request[28] = 4
        }
      }
      let v = reply.withUnsafeBytes { Double($0.loadUnaligned(fromByteOffset: 48, as: Float.self)) }
      return v.isFinite && v > 0 && v < 130 ? v : nil
    }
    var readings: [String: Double] = [:]
    for key in [
      "Tp1h", "Tp1t", "Tp1p", "Tp1l", "Tp01", "Tp05", "Tp09", "Tp0D", "Tp0X", "Tp0b", "Tp0f",
      "Tp0j", "Tg0f", "Tg0j", "TB0T", "TB1T", "TH0x", "Ts0P", "PSTR",
    ] {
      readings[key] = value(key)
    }
    return readings
  }
}
