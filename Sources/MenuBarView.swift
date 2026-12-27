import SwiftUI

struct MenuBarView: View {
  @EnvironmentObject var m: Model
  var body: some View {
    let labels = Page.menu.filter { !m.menuHidden.contains($0) }.map { p in
      let d = m.latest(p)
      guard d.available else { return (p == .memory ? "RAM" : p.rawValue) + " N/A" }
      return p == .memory
        ? "RAM \(Int((d.current/ram*100).rounded()))%" : p.rawValue + " " + d.value + "%"
    }
    let text = labels.joined(separator: "   ")
    Image(nsImage: Self.icon(text)).accessibilityLabel("Pulse " + text)
  }
  static func icon(_ text: String) -> NSImage {
    let attrs: [NSAttributedString.Key: Any] = [
      .font: NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .medium),
      .foregroundColor: NSColor.black,
    ]
    let size = NSSize(
      width: ceil(text.size(withAttributes: attrs).width) + (text.isEmpty ? 17 : 23), height: 18)
    let result = NSImage(size: size, flipped: false) { _ in
      NSImage(systemSymbolName: "waveform", accessibilityDescription: nil)?.draw(
        in: NSRect(x: 0, y: 1, width: 17, height: 16))
      text.draw(at: NSPoint(x: 23, y: 2), withAttributes: attrs)
      return true
    }
    result.isTemplate = true
    return result
  }
}
