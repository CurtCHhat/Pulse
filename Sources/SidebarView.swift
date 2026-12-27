import SwiftUI

struct SidebarView: View {
  @EnvironmentObject var m: Model
  @State private var hovered: Page?
  func row(_ p: Page) -> some View {
    Button {
      m.page = p
    } label: {
      HStack(spacing: 8) {
        if Page.metrics.contains(p) {
          Text(p.number).font(.meter(11)).opacity(0.65).frame(width: 17)
        } else {
          Image(systemName: p.symbol).frame(width: 17)
        }
        Text(p.rawValue).lineLimit(1).minimumScaleFactor(0.9).font(
          .system(size: 13, weight: p == m.page ? .medium : .regular))
        Spacer(minLength: 0)
        if p == m.page { Circle().fill(Color.ember).frame(width: 6, height: 6) }
      }.padding(.horizontal, 10).frame(height: 34).background(
        Color.primary.opacity(p == m.page ? 0.10 : hovered == p ? 0.05 : 0),
        in: RoundedRectangle(cornerRadius: 6)
      ).contentShape(Rectangle())
    }.buttonStyle(.plain).onHover { hovered = $0 ? p : nil }.accessibilityAddTraits(
      m.page == p ? .isSelected : [])
  }
  var body: some View {
    VStack(alignment: .leading, spacing: 2) {
      HStack(spacing: 8) {
        BadgeMark()
        Text("Pulse").font(.system(size: 24, weight: .semibold)).tracking(-0.7)
      }.padding(.leading, 10).padding(.bottom, 19)
      row(.overview)
      Divider().padding(.vertical, 10)
      ForEach(Page.metrics, id: \.self) { row($0) }
      Spacer(minLength: 6)
      row(.settings)
      Divider().padding(.vertical, 10)
      VStack(alignment: .leading, spacing: 5) {
        Text(HardwareInfo.processor).fontWeight(.medium)
        VStack(alignment: .leading, spacing: 3) {
          Text(HardwareInfo.model)
          Text("CPU \(HardwareInfo.cpuCores) · GPU \(HardwareInfo.gpuCores)")
          Text(HardwareInfo.memory)
          Text("macOS \(HardwareInfo.macOS) · \(HardwareInfo.architecture)")
        }.font(.meter(11)).opacity(0.7)
      }.lineLimit(1).minimumScaleFactor(0.75).padding(.leading, 10)
    }.padding(.horizontal, 11).padding(.top, 40).padding(.bottom, 22)
  }
}
