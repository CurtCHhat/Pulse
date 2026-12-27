import SwiftUI

struct DetailView: View {
  let page: Page
  let label: String
  @EnvironmentObject var m: Model
  var body: some View {
    let d = m.data(page)
    let facts = d.facts
    if (!d.available || d.points.isEmpty)
      && !(page == .temperature && facts.count >= 3 && !d.points.isEmpty)
    {
      VStack(alignment: .leading, spacing: 18) {
        Caption(label)
        Unavailable(d: d)
        ForEach(facts.indices, id: \.self) { i in LabeledContent(facts[i].0, value: facts[i].1) }
      }.modifier(Panel())
    } else {
      let mean = d.points.reduce(0) { $0 + $1.value } / Double(d.points.count)
      VStack(spacing: 10) {
        HStack(spacing: 10) {
          VStack(alignment: .leading, spacing: 15) {
            Caption(label)
            NumberLabel(data: d, size: 54)
            History(page: page, axis: true)
            HStack {
              Stat(pair: ("Average", d.format(mean) + " " + d.unit))
              Spacer()
              Stat(pair: ("Peak", d.format(d.points.map(\.value).max() ?? 0) + " " + d.unit))
            }
          }.modifier(Panel())
          VStack(alignment: .leading, spacing: 15) {
            switch page {
            case .memory, .storage, .cpu, .gpu:
              let total = page == .memory ? ram : page == .storage ? max(1, d.capacity) : 100
              Caption(page == .cpu || page == .gpu ? "Utilization" : "Capacity used")
              Dial(fraction: d.current / total).frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(10)
              Divider()
              HStack {
                Stat(pair: page == .cpu || page == .gpu ? facts[2] : facts[0], size: 21)
                Spacer()
              }
            case .energy:
              Caption("Power source")
              Spacer()
              Text(facts[1].1).font(.title)
              Text(facts[0].1).font(.meter(38))
              Segments(fraction: number(facts[0].1) / 100, tint: .white)
              Spacer()
            case .network:
              Text(facts[1].1).font(.meter())
              Spacer()
              Stat(pair: ("↓ Download", speed(d.current)), size: 22)
              Divider()
              Stat(pair: ("↑ Upload", facts[0].1), size: 22)
              Spacer()
            case .temperature:
              Caption("Sensor means")
              Spacer()
              Stat(pair: ("CPU", facts[0].1), size: 26)
              Divider()
              Stat(pair: ("GPU", facts[1].1), size: 26)
              Spacer()
            default: EmptyView()
            }
          }.modifier(Panel(blue: true)).frame(width: 215)
        }.frame(height: page == .cpu ? 280 : 350)
        switch page {
        case .memory:
          breakdown(
            "Memory allocation · estimates", Array(facts[2...4]) + [facts[7]])
          strip([facts[1], facts[5], facts[6]])
        case .storage:
          strip(Array(facts[1...3]))
          Text("Capacity · APFS container     /     I/O · all block drivers").font(.meter())
        case .energy:
          strip(Array(facts.dropFirst(2)))
          Text("System power · SMC PSTR").font(.meter())
        case .cpu:
          breakdown("CPU time", Array(facts.prefix(3)))
          strip(Array(facts.suffix(2)))
          HStack {
            ForEach(m.cores.indices, id: \.self) { i in
              VStack {
                Text("#" + String(i + 1))
                GeometryReader { g in
                  Rectangle().fill(Color.primary.opacity(0.75)).frame(
                    height: g.size.height * m.cores[i] / 100
                  ).frame(maxHeight: .infinity, alignment: .bottom)
                }.background(.primary.opacity(0.08))
                Text(decimal(m.cores[i], 0) + "%")
              }
            }
          }.font(.meter(10)).frame(height: 73).modifier(Panel())
        case .temperature:
          VStack(alignment: .leading, spacing: 14) {
            let upper = max(100, (facts.map { number($0.1) }.max() ?? 0).rounded(.up))
            Caption("Sensor readings · 0–\(Int(upper)) °C")
            ForEach(facts.indices, id: \.self) { i in
              HStack {
                Text(facts[i].0).lineLimit(1).frame(width: 74, alignment: .leading)
                if facts[i].1 != "N/A" {
                  Segments(fraction: number(facts[i].1) / upper, tint: .primary)
                } else {
                  Spacer()
                }
                Text(facts[i].1).font(.meter()).frame(width: 65, alignment: .trailing)
              }
            }
          }.modifier(Panel())
        case .network:
          VStack(alignment: .leading) {
            Caption("Upload · MB/s")
            History(page: .network, axis: true, upload: true).frame(height: 92)
          }.modifier(Panel())
          breakdown(
            "Interface counters · bytes", Array(facts.suffix(2)))
        case .gpu:
          strip([facts[1], facts[3]])
          HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 20) {
              Caption("GPU cores")
              HStack(spacing: 4) {
                ForEach(0..<Int(number(facts[0].1)), id: \.self) { _ in
                  Rectangle().fill(.primary.opacity(0.75))
                }
              }.frame(height: 45)
              Text(facts[0].1).font(.meter(22))
            }.modifier(Panel())
            Stat(pair: ("Source", "IOAccelerator"), size: 18).modifier(Panel()).frame(width: 215)
          }.frame(height: 160)
        default: EmptyView()
        }
      }
    }
  }
  func number(_ string: String) -> Double {
    let value = Double(string.prefix { $0.isNumber || $0 == "." }) ?? 0
    return string.hasSuffix("MiB") ? value / 1024 : value
  }
  func strip(_ pairs: [(String, String)]) -> some View {
    HStack(spacing: 10) {
      ForEach(pairs.indices, id: \.self) { i in Stat(pair: pairs[i], size: 20).modifier(Panel()) }
    }.frame(height: 95)
  }
  func breakdown(_ title: String, _ pairs: [(String, String)]) -> some View {
    VStack(alignment: .leading, spacing: 20) {
      Caption(title)
      GeometryReader { geo in
        let sum = pairs.reduce(0) { $0 + number($1.1) }
        HStack(spacing: 3) {
          ForEach(pairs.indices, id: \.self) { i in
            Rectangle().fill(.primary.opacity(0.94 - Double(i) * 0.225))
              .frame(
                width: max(0, geo.size.width - CGFloat(pairs.count - 1) * 3) * number(pairs[i].1)
                  / max(0.001, sum))
          }
        }
      }.frame(height: 28)
      HStack {
        ForEach(pairs.indices, id: \.self) { i in
          HStack(alignment: .top) {
            Rectangle().fill(.primary.opacity(0.94 - Double(i) * 0.225)).frame(width: 8, height: 8)
              .padding(.top, 4)
            Stat(pair: pairs[i], size: 19)
            Spacer(minLength: 0)
          }
        }
      }
    }.modifier(Panel())
  }
}
