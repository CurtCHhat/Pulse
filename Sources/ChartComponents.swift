import SwiftUI

struct History: View {
  let page: Page
  var axis = false
  var upload = false
  @EnvironmentObject var m: Model
  @Environment(\.accessibilityReduceMotion) var reduce
  var body: some View {
    let r = upload ? m.upload.reading(.network, m.span) : m.data(page)
    if let last = r.points.last?.time {
      let end = r.available ? last : Date.timeIntervalSinceReferenceDate
      let seconds = Double(m.span.seconds)
      VStack(spacing: 6) {
        Trace(
          page: page, reading: r, axis: axis, seconds: seconds,
          end: end
        )
        .modifier(Slide(time: end, stamp: end, span: seconds)).animation(
          reduce || seconds >= 900 ? nil : .linear(duration: 0.16), value: end
        ).clipped()
        if axis {
          HStack {
            ForEach((0...4).reversed(), id: \.self) { i in
              let s = m.span.seconds * i / 4
              Text(
                i == 0
                  ? "Now" : s % 60 == 0 ? "−\(s/60)m" : s < 60 ? "−\(s)s" : "−\(s/60)m \(s%60)s")
              if i != 0 { Spacer() }
            }
          }.font(.meter(10)).opacity(0.7)
        }
      }.id(m.span).accessibilityElement(children: .ignore).accessibilityLabel(
        page.title + " history")
    } else {
      Text("N/A").foregroundStyle(.secondary)
    }
  }
}

struct Slide: GeometryEffect {
  var time: Double
  let stamp: Double
  let span: Double
  var animatableData: Double {
    get { time }
    set { time = newValue }
  }
  func effectValue(size: CGSize) -> ProjectionTransform {
    let delta = stamp - time
    return ProjectionTransform(
      CGAffineTransform(translationX: delta > 6 ? 0 : delta * size.width / span, y: 0))
  }
}
struct Trace: View {
  let page: Page
  let reading: Reading
  let axis: Bool
  let seconds: Double
  var end: Double
  @State private var cursor: CGFloat?
  var body: some View {
    let samples = reading.points
    let values = samples.map(\.value)
    let zoom = [.storage, .memory, .temperature].contains(page)
    let margin = page == .storage ? 0.05 : page == .memory ? 0.25 : 4
    let low = zoom ? max(0, (values.min() ?? 0) - margin) : 0
    let peak = values.max() ?? 0
    let high = page == .gpu ? 100 : zoom ? peak + margin : max(0.001, peak * 1.12)
    GeometryReader { g in
      let w = max(1, g.size.width - 6)
      let h = max(1, g.size.height - 6)
      let pts = samples.map { p in
        CGPoint(x: w * (1 - (end - p.time) / seconds), y: h * (1 - (p.value - low) / (high - low)))
      }
      let target = cursor ?? w
      let index =
        cursor == nil
        ? pts.count - 1 : pts.indices.min { abs(pts[$0].x - target) < abs(pts[$1].x - target) } ?? 0
      let pt = pts[index]
      let next = target < pt.x ? index : index + 1
      let insideGap = next == 0 || next == pts.count || samples[next].startsSegment
      let inspecting = cursor != nil && (!insideGap || abs(target - pt.x) <= 2)
      Canvas { ctx, size in
        if axis {
          for i in 0...4 {
            var grid = Path()
            let k = CGFloat(i) / 4
            grid.move(to: .init(x: 0, y: h * k))
            grid.addLine(to: .init(x: w, y: h * k))
            grid.move(to: .init(x: w * k, y: 0))
            grid.addLine(to: .init(x: w * k, y: h))
            ctx.stroke(
              grid, with: .color(.primary.opacity(0.14)),
              style: StrokeStyle(lineWidth: 0.8, dash: [3, 3]))
          }
        }
        if page == .gpu || page == .energy {
          var lastX = CGFloat.infinity
          for i in pts.indices.reversed() {
            let p = pts[i]
            if p.x > w + 1 || lastX - p.x < 5 { continue }
            lastX = p.x
            let color = i == pts.count - 1 ? Color.ember : .primary.opacity(0.84)
            if page == .gpu {
              let n = max(1, Int(h / 6))
              for j in 0..<n {
                let y = h - (CGFloat(j) + 0.5) * h / CGFloat(n)
                ctx.fill(
                  Path(ellipseIn: CGRect(x: p.x - 1.8, y: y - 1.8, width: 3.6, height: 3.6)),
                  with: .color(y >= p.y ? color : .primary.opacity(0.12)))
              }
            } else {
              ctx.fill(
                Path(CGRect(x: p.x - 1.5, y: p.y, width: 3, height: h - p.y)), with: .color(color))
            }
          }
        } else {
          var path = Path()
          for i in pts.indices {
            if i == 0 || samples[i].startsSegment {
              path.move(to: pts[i])
            } else {
              path.addLine(to: pts[i])
            }
          }
          ctx.stroke(
            path, with: .color(.primary.opacity(0.88)),
            style: StrokeStyle(lineWidth: 1.55, lineJoin: .round))
        }
        if inspecting {
          ctx.fill(Path(CGRect(x: pt.x, y: 0, width: 1, height: h)), with: .color(.secondary))
        }
        if inspecting || (reading.available && cursor == nil) {
          ctx.fill(
            Path(ellipseIn: CGRect(x: min(w, pt.x) - 3, y: pt.y - 3, width: 6, height: 6)),
            with: .color(.ember))
        }
      }.offset(x: 3, y: 3)
      if inspecting && h > 28 {
        Text(reading.format(values[index]) + " " + reading.unit).font(.meter(11)).padding(4)
          .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 5)).position(
            x: min(w - 46, max(46, pt.x)), y: pt.y < 29 ? pt.y + 16 : pt.y - 16
          ).allowsHitTesting(false)
      }
    }.clipped().contentShape(Rectangle()).onContinuousHover { phase in
      if case .active(let point) = phase { cursor = point.x - 3 } else { cursor = nil }
    }
  }
}
struct Segments: View {
  var fraction: Double
  let tint: Color
  var body: some View {
    HStack(spacing: 3) {
      ForEach(0..<36, id: \.self) { i in
        RoundedRectangle(cornerRadius: 1.5).fill(
          Double(i) / 36 < fraction ? tint : Color.secondary.opacity(0.22))
      }
    }.frame(height: 23)
  }
}

struct Dial: View, Animatable {
  var animatableData: Double {
    get { fraction }
    set { fraction = newValue }
  }
  var fraction: Double
  var body: some View {
    ZStack {
      Canvas { ctx, s in
        let radius = min(s.width, s.height) / 2
        ctx.translateBy(x: s.width / 2, y: s.height / 2)
        for i in 0..<100 {
          let on = i < Int((fraction * 100).rounded())
          let length = radius * (i % 5 == 0 ? 0.21 : 0.13)
          ctx.fill(
            Path(CGRect(x: -1, y: -radius, width: 2, height: length)),
            with: .color(.white.opacity(on ? 0.95 : 0.24)))
          ctx.fill(
            Path(ellipseIn: CGRect(x: -1, y: -radius * 0.72, width: 2, height: 2)),
            with: .color(.white.opacity(on ? 0.75 : 0.18)))
          ctx.rotate(by: .degrees(3.6))
        }
      }
      Text(String(format: "%.0f%%", fraction * 100)).font(.meter(21)).foregroundStyle(.white)
    }.aspectRatio(1, contentMode: .fit)
  }
}
struct CapacityGrid: View {
  let ratio: Double
  var body: some View {
    Canvas { ctx, s in
      let dx = s.width / 25
      let dy = s.height / 4
      for i in 0..<100 {
        let rect = CGRect(
          x: CGFloat(i % 25) * dx, y: CGFloat(i / 25) * dy, width: dx - 2, height: dy - 2)
        ctx.fill(
          Path(rect), with: .color(.primary.opacity(i < Int((ratio * 100).rounded()) ? 0.79 : 0.14))
        )
      }
    }
  }
}
