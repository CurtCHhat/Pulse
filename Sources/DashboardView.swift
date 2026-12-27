import SwiftUI

struct DashboardView: View {
  @EnvironmentObject var m: Model
  @Environment(\.colorScheme) var theme
  @Environment(\.accessibilityReduceMotion) var reduce
  var body: some View {
    HStack(spacing: 0) {
      SidebarView().frame(width: 169)
      Divider()
      VStack(spacing: 17) {
        HStack(spacing: 12) {
          Text(m.page.rawValue).font(.system(size: 29, weight: .medium)).tracking(-0.9)
          HStack(spacing: 6) {
            Circle().fill(Color.ember).frame(width: 6, height: 6)
            Caption("Live").opacity(0.8)
          }
          Spacer()
          if m.page != .settings && m.page != .processes {
            HStack(spacing: 2) {
              ForEach(Span.allCases, id: \.self) { span in
                Button {
                  m.span = span
                } label: {
                  Text(span.rawValue).font(.meter()).frame(width: 43, height: 26)
                    .background(
                      Color.primary.opacity(span == m.span ? 0.13 : 0),
                      in: RoundedRectangle(cornerRadius: 5)
                    ).contentShape(Rectangle())
                }.buttonStyle(.plain).accessibilityAddTraits(span == m.span ? .isSelected : [])
              }
            }.padding(3).background(
              Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 7))
            if m.page == .overview {
              Menu {
                ForEach(Page.metrics, id: \.self) { p in
                  VisibilityToggle(page: p, hidden: $m.hidden)
                }
              } label: {
                Image(systemName: "slider.horizontal.3")
              }
              .menuIndicator(.hidden).fixedSize().help("Customize cards")
            }
          }
        }
        GeometryReader { geo in
          ScrollView {
            Group {
              switch m.page {
              case .overview: OverviewView(width: geo.size.width, height: geo.size.height)
              case .cpu: CPUView()
              case .memory: MemoryView()
              case .gpu: GPUView()
              case .temperature: TemperatureView()
              case .energy: EnergyView()
              case .network: NetworkView()
              case .storage: StorageView()
              case .processes: ProcessesView()
              case .settings: SettingsView()
              }
            }.frame(maxWidth: .infinity).padding(.vertical, 2)
          }.id(m.page).transition(.opacity)
        }
      }.padding(22)
    }.frame(minWidth: 840, minHeight: 580).background(theme == .dark ? Color.graphite : Color.paper)
      .foregroundStyle(theme == .dark ? Color.paper : .graphite)
      .tint(Color.slate).ignoresSafeArea().onAppear { m.dashboard = true }.onDisappear {
        m.dashboard = false
        m.tasks = []
        for page in [Page.network, .storage, .temperature, .energy] {
          m.history.samples[page] = nil
        }
        m.upload.samples[.network] = nil
      }
      .animation(reduce ? nil : .easeInOut(duration: 0.16), value: m.page)
      .animation(reduce ? nil : .easeOut(duration: 0.2), value: m.span)
  }
}
