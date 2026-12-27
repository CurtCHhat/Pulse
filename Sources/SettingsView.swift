import SwiftUI

struct VisibilityToggle: View {
  let page: Page
  @Binding var hidden: Set<Page>
  var body: some View {
    Toggle(
      page.rawValue,
      isOn: Binding(
        get: { !hidden.contains(page) },
        set: { show in
          if show { hidden.remove(page) } else { hidden.insert(page) }
        }))
  }
}
struct SettingsView: View {
  @EnvironmentObject var m: Model
  @State private var preview = false
  var body: some View {
    VStack(alignment: .leading, spacing: 18) {
      VStack(alignment: .leading, spacing: 16) {
        Caption("Appearance")
        Picker("Appearance", selection: $m.theme) {
          ForEach(["System", "Light", "Dark"], id: \.self) { Text($0) }
        }.labelsHidden().pickerStyle(.segmented).frame(width: 340)
      }.modifier(Panel())
      VStack(alignment: .leading, spacing: 20) {
        HStack {
          Caption("Menu bar")
          Spacer()
          Button {
            preview.toggle()
          } label: {
            MenuBarView().padding(6).background(
              Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 5))
          }.buttonStyle(.plain).help("Preview menu bar").popover(isPresented: $preview) {
            MenuBarPopover(closePreview: { preview = false }).environmentObject(m)
          }
        }
        HStack(spacing: 24) {
          ForEach(Page.menu, id: \.self) { VisibilityToggle(page: $0, hidden: $m.menuHidden) }
        }
      }.modifier(Panel())
      VStack(alignment: .leading, spacing: 20) {
        Caption("Overview cards")
        LazyVGrid(columns: [GridItem(), GridItem()], alignment: .leading, spacing: 16) {
          ForEach(Page.metrics, id: \.self) { p in
            VisibilityToggle(page: p, hidden: $m.hidden).frame(
              maxWidth: .infinity, alignment: .leading)
          }
        }
      }.modifier(Panel())
      Picker("Refresh every", selection: $m.interval) {
        ForEach([1, 2, 5], id: \.self) { Text("\($0) s") }
      }.pickerStyle(.segmented).frame(width: 320).modifier(Panel())
    }.toggleStyle(.switch).controlSize(.small)
  }
}
