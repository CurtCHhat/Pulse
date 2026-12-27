import Darwin
import Foundation

enum HardwareInfo {
  static let model = sysString("hw.model") ?? "N/A"
  static let processor = sysString("machdep.cpu.brand_string") ?? "N/A"
  static let cpuCores = count(sysValue("hw.physicalcpu", Int32(0)).map(Int.init))
  static let gpuCores = count(gpuCoreCount)
  static let memory = ram > 0 ? decimal(ram, 0) + " GiB RAM" : "RAM N/A"
  static let macOS: String = {
    let version = ProcessInfo.processInfo.operatingSystemVersion
    guard version.majorVersion > 0 else { return "N/A" }
    return "\(version.majorVersion).\(version.minorVersion).\(version.patchVersion)"
  }()
  static let architecture: String = {
    var info = utsname()
    guard uname(&info) == 0 else { return "N/A" }
    return withUnsafeBytes(of: info.machine) {
      let name = String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self)
      return name.isEmpty ? "N/A" : name
    }
  }()
  static let gpuCoreCount: Int? = (registry("IOAccelerator", "gpu-core-count").first as? NSNumber)?
    .intValue

  private static func count(_ value: Int?) -> String {
    guard let value, value > 0 else { return "N/A" }
    return String(value)
  }

  private static func sysString(_ key: String) -> String? {
    var size = 0
    guard sysctlbyname(key, nil, &size, nil, 0) == 0, size > 1 else { return nil }
    var bytes = [UInt8](repeating: 0, count: size)
    guard sysctlbyname(key, &bytes, &size, nil, 0) == 0 else { return nil }
    let value = String(decoding: bytes.prefix { $0 != 0 }, as: UTF8.self)
      .trimmingCharacters(in: .whitespacesAndNewlines)
    return value.isEmpty ? nil : value
  }
}
