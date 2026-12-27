import SwiftUI

struct MenuBarPopover: View {
  @EnvironmentObject var m: Model
  @Environment(\.openWindow) var openWindow
  @Environment(\.colorScheme) var theme
  @State private var hovered: Page?
  var closePreview: (() -> Void)? = nil
  func show(_ p: Page) {
    if let closePreview {
      closePreview()
    } else if NSApp.keyWindow?.identifier?.rawValue != "dashboard" {
      NSApp.keyWindow?.orderOut(nil)
    }
    m.page = p
    openWindow(id: "dashboard")
    NSApp.activate(ignoringOtherApps: true)
  }
  var body: some View {
    VStack(spacing: 8) {
      HStack(spacing: 7) {
        BadgeMark()
        Text("Pulse").font(.system(size: 18, weight: .semibold))
        Spacer()
        Caption("Live" + " · " + m.span.rawValue).opacity(0.7)
      }.padding(.horizontal, 6).padding(.bottom, 5)
      ForEach(Page.menu.filter { !m.menuHidden.contains($0) }, id: \.self) { p in
        Button {
          show(p)
        } label: {
          HStack {
            VStack(alignment: .leading, spacing: 4) {
              Caption(p.rawValue)
              NumberLabel(data: m.data(p), size: 24)
            }
            Spacer()
            History(page: p).frame(width: 141, height: 39)
          }.padding(12).background(
            Color.primary.opacity(hovered == p ? 0.12 : 0.055),
            in: RoundedRectangle(cornerRadius: 7)
          ).contentShape(Rectangle())
        }.buttonStyle(.plain).onHover { hovered = $0 ? p : nil }
      }
      HStack {
        Button("Open Dashboard") { show(.overview) }.buttonStyle(.borderedProminent).tint(
          Color.slate)
        Spacer()
        Button {
          show(.settings)
        } label: {
          Image(systemName: "gearshape")
        }.help("Settings")
        Button {
          NSApp.terminate(nil)
        } label: {
          Image(systemName: "power")
        }.help("Quit Pulse")
      }.padding(.top, 5)
    }.padding(14).frame(width: 318).background(theme == .dark ? Color.graphite : .paper)
  }
}
