import SwiftUI

struct ProcessLine: View {
  let row: TaskRow
  var compact = false
  var memory = false
  var top = false
  var body: some View {
    HStack(spacing: 8) {
      if compact { Image(systemName: "macwindow").opacity(0.7) }
      Text(row.name).lineLimit(1).truncationMode(.middle).help(row.name)
      Spacer(minLength: 0)
      if !compact { Text(String(row.id)).frame(width: 58, alignment: .trailing) }
      Text(row.cpu.map { decimal($0) + "%" } ?? "N/A").frame(width: 77, alignment: .trailing)
        .foregroundStyle(top && !memory ? Color.ember : .primary)
      if !compact {
        Text(row.change.map { String(format: "%+.1f", $0) } ?? "N/A").frame(
          width: 76, alignment: .trailing)
        Text(row.rss.map { decimal($0) } ?? "N/A").frame(width: 86, alignment: .trailing)
          .foregroundStyle(top && memory ? Color.ember : .primary)
        Text(row.growth.map { String(format: "%+.1f", $0) } ?? "N/A").frame(
          width: 80, alignment: .trailing)
      }
    }.font(.meter(12)).lineLimit(1)
  }
}
struct ProcessesView: View {
  @EnvironmentObject var m: Model
  @State private var memory = false
  @State private var query = ""
  var body: some View {
    let filtered = m.tasks.filter {
      query.isEmpty || $0.name.localizedCaseInsensitiveContains(query)
        || String($0.id).contains(query)
    }
    let rows = memory ? filtered.sorted { ($0.rss ?? -1) > ($1.rss ?? -1) } : filtered
    VStack(spacing: 12) {
      HStack {
        Caption("Processes · \(rows.count)")
        Spacer()
        TextField("Name or PID", text: $query).frame(maxWidth: 175)
        Picker("Sort by", selection: $memory) {
          Text("CPU").tag(false)
          Text("Memory").tag(true)
        }.pickerStyle(.segmented).frame(width: 209)
      }
      Text(
        "100% CPU = one core. RSS includes shared pages. N/A indicates no access or no prior sample."
      ).font(.callout).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading)
      LazyVStack(spacing: 0, pinnedViews: .sectionHeaders) {
        Section {
          ForEach(rows) { row in
            ProcessLine(row: row, memory: memory, top: row.id == rows.first?.id).frame(height: 33)
            Divider()
          }
        } header: {
          HStack(spacing: 8) {
            Text("Name")
            Spacer()
            Text("PID").frame(width: 58, alignment: .trailing)
            Text("CPU").frame(width: 77, alignment: .trailing)
            Text("Δ pp").frame(width: 76, alignment: .trailing)
            Text("RSS MiB").frame(width: 86, alignment: .trailing)
            Text("Δ MiB").frame(width: 80, alignment: .trailing)
          }.font(.meter(11)).frame(height: 32).background(.regularMaterial)
        }
      }
    }.modifier(Panel())
  }
}
