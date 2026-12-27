import SwiftUI

struct OverviewView: View {
  let width: CGFloat
  let height: CGFloat
  @EnvironmentObject var m: Model
  var body: some View {
    let pages = Page.metrics.filter { !m.hidden.contains($0) }
    let large = width >= 820
    let count = large ? 3 : 2
    let first = Array(pages.prefix(2))
    let rest = Array(pages.dropFirst(2))
    let groups =
      [first]
      + stride(from: 0, to: rest.count, by: count).map {
        Array(rest[$0..<min($0 + count, rest.count)])
      }
    let space = max(0, height - 663) / 3
    VStack(spacing: 10) {
      if pages.isEmpty {
        ContentUnavailableView {
          Label("All cards hidden", systemImage: "square.grid.2x2")
        } actions: {
          Button("Show all") { m.hidden.removeAll() }
        }
      } else {
        ForEach(groups.indices, id: \.self) { i in
          let group = groups[i]
          let available = width - CGFloat(group.count - 1) * 10
          HStack(spacing: 10) {
            ForEach(group, id: \.self) { p in
              let weight =
                group.count == 3
                ? (p == (i == 1 ? group.first : group.last) ? 0.40 : 0.30)
                : group.count == 2 && large
                  ? (p == group.first ? 0.59 : 0.41) : 1 / CGFloat(group.count)
              MetricCard(page: p, wide: available * weight >= 420).frame(width: available * weight)
            }
          }.frame(height: (i == 0 ? 249 : 195) + space)
        }
      }
    }
  }
}
