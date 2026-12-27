import SwiftUI

extension Color {
  static let slate = Color(red: 0.285, green: 0.36, blue: 0.464)
  static let ember = Color(red: 1, green: 0.47, blue: 0.29)
  static let paper = Color(red: 0.95, green: 0.945, blue: 0.91)
  static let graphite = Color(red: 0.073, green: 0.077, blue: 0.084)
  static let coal = Color(red: 0.123, green: 0.128, blue: 0.138)
}
extension Font {
  static func meter(_ size: CGFloat = 12) -> Font {
    .system(size: size, weight: .regular, design: .monospaced)
  }
}
extension Page {
  var number: String { String(format: "%02d", Self.allCases.firstIndex(of: self)!) }
}
struct Caption: View {
  let name: String
  init(_ name: String) { self.name = name }
  var body: some View { Text(name.uppercased()).font(.meter(11)).tracking(0.65) }
}
struct BadgeMark: View {
  var body: some View {
    Image(systemName: "waveform").font(.system(size: 22, weight: .bold)).foregroundStyle(
      Color.ember)
  }
}
struct Panel: ViewModifier {
  var blue = false
  @Environment(\.colorScheme) var theme
  func body(content: Content) -> some View {
    content.padding(18).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
      .background(
        blue ? Color.slate : theme == .dark ? .coal : .white, in: RoundedRectangle(cornerRadius: 9)
      )
      .foregroundStyle(blue || theme == .dark ? Color.paper : .graphite)
      .environment(\.colorScheme, blue ? .dark : theme)
  }
}
struct NumberLabel: View {
  let data: Reading
  var size: CGFloat = 40
  var body: some View {
    HStack(alignment: .firstTextBaseline, spacing: 5) {
      Text(data.value).font(.system(size: size, weight: .regular)).tracking(-size * 0.035)
        .monospacedDigit()
      Text(data.unit).font(.meter(max(12, size * 0.38))).opacity(0.8)
    }.lineLimit(1).minimumScaleFactor(0.8)
  }
}
struct Stat: View {
  let pair: (String, String)
  var size: CGFloat = 16
  var body: some View {
    VStack(alignment: .leading, spacing: 6) {
      Text(pair.0).opacity(0.72).font(.system(size: 12))
      Text(pair.1).font(.meter(size)).lineLimit(1).minimumScaleFactor(0.78)
    }
  }
}
struct Unavailable: View {
  let d: Reading
  var body: some View {
    VStack(alignment: .leading, spacing: 9) {
      Text(d.sample == nil ? "Sampling…" : "Unavailable").font(.title2)
      Text("Waiting for a valid reading").foregroundStyle(.secondary)
    }
  }
}
extension Reading {
  var capacity: Double {
    facts.count > 1 ? Double(facts[1].1.split(separator: " ").first ?? "") ?? 0 : 0
  }
}
