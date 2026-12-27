import SwiftUI

struct MetricCard: View {
  let page: Page
  let wide: Bool
  @EnvironmentObject var m: Model
  @Environment(\.accessibilityReduceMotion) var reduce
  @State private var hover = false
  var body: some View {

    Button {
      m.page = page
    } label: {
      VStack(alignment: .leading, spacing: 10) {
        HStack(spacing: 9) {
          Text(page.number).font(.meter(11)).opacity(0.65)
          Caption(page.title)
          Spacer()
          Image(systemName: "arrow.up.right").font(.system(size: 12)).opacity(hover ? 1 : 0.6)
        }
        if page == .processes {
          if m.tasks.isEmpty { Text("Sampling…").foregroundStyle(.secondary) }
          ForEach(m.tasks.prefix(3)) { row in
            Spacer(minLength: 0)
            ProcessLine(row: row, compact: true)
          }
        } else {
          let d = m.latest(page)
          if !d.available && !(page == .temperature && d.facts.count >= 3) {
            Unavailable(d: d)
          } else {
            switch page {
            case .cpu, .gpu, .energy:
              HStack(alignment: .firstTextBaseline, spacing: 12) {
                NumberLabel(data: d, size: page == .cpu ? 58 : 40)
                Spacer(minLength: 0)
                ForEach(0..<(wide && page == .cpu ? 3 : 1), id: \.self) { i in
                  Stat(pair: d.facts[i], size: 14)
                }
              }
              History(page: page, axis: wide && page == .cpu)
            case .memory:
              HStack(spacing: 10) {
                Dial(fraction: d.current / ram).frame(maxWidth: 175).animation(
                  reduce ? nil : .easeInOut(duration: 0.32), value: Int(d.current / ram * 100))
                Spacer(minLength: 0)
                VStack(alignment: .leading, spacing: 7) {
                  Stat(pair: ("Used", d.value + " GiB"), size: 19)
                  Stat(pair: d.facts[0], size: 16)
                }.fixedSize()
              }
              Divider().overlay(.white.opacity(0.22))
              HStack {
                Text("Memory pressure")
                Spacer()
                Text(d.facts[1].1).font(.meter())
              }
            case .temperature:
              HStack(alignment: .firstTextBaseline) {
                NumberLabel(data: d)
                Caption("CPU").opacity(0.7)
              }
              Spacer(minLength: 0)
              if d.available {
                Segments(fraction: d.current / 100, tint: .primary)
              } else {
                Text("CPU sensor unavailable").font(.callout)
              }
              HStack {
                Text("GPU  " + d.facts[1].1)
                Spacer()
                Text("Batt  " + d.facts[2].1)
              }.font(.meter(11))
            case .storage:
              NumberLabel(data: d, size: 35)
              CapacityGrid(ratio: d.current / max(1, d.capacity))
              HStack {
                Text(d.facts[0].1 + " free")
                Spacer()
                Text(d.facts[1].1)
              }.font(.meter(11))
            case .network:
              HStack {
                Stat(pair: ("↓ Download", speed(d.current)))
                Spacer()
                Stat(pair: ("↑ Upload", d.facts[0].1))
              }
              History(page: page)
            default: EmptyView()
            }
          }
        }
      }.modifier(Panel(blue: page == .memory)).overlay(
        RoundedRectangle(cornerRadius: 9).stroke(.primary.opacity(hover ? 0.27 : 0))
      ).contentShape(Rectangle())
    }.buttonStyle(.plain).offset(y: hover && !reduce ? -2 : 0).onHover { hover = $0 }.animation(
      reduce ? nil : .easeOut(duration: 0.14), value: hover)
  }
}
