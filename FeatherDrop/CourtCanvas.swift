import SwiftUI

// converts court metres to actual view coordinates and back
struct CourtGeometry {
    let size: CGSize

    private let minX: Double = -0.6
    private let span: Double = 16.2
    private let floorInset: Double = 34

    var scale: Double { Double(size.width) / span }
    var floorY: Double { Double(size.height) - floorInset }

    func point(x: Double, y: Double) -> CGPoint {
        CGPoint(x: (x - minX) * scale, y: floorY - y * scale)
    }

    func point(_ sample: Sample) -> CGPoint {
        point(x: sample.x, y: sample.y)
    }
}

// holds everything the canvas needs to draw one frame
struct CourtScene {
    let situation: Situation
    let flight: Flight?
    // how far into the flight we currently are (simulated seconds)
    let playbackTime: Double
    // where the player's finger currently is, while aiming
    let aimPoint: CGPoint?
    let showGhost: Bool
    // scaled with Dynamic Type so text drawn on the canvas isn't stuck at a
    // fixed size
    let labelFontSize: CGFloat
}

struct CourtCanvas: View {
    let scene: CourtScene

    var body: some View {
        Canvas { context, size in
            let geo = CourtGeometry(size: size)
            drawFloodlight(context, size)
            drawTargetZone(context, geo)
            drawCourt(context, geo)
            drawOpponent(context, geo)
            drawRacket(context, geo)
            drawGhost(context, geo)
            drawShuttleTrail(context, geo)
            drawAim(context, geo)
        }
        .background(Color.courtSurface)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Theme.chalkFaint, lineWidth: 1)
        )
    }

    // MARK: - Layers

    // soft light pool over the court, like an indoor floodlight. this is
    // basically the only "decoration" in the whole app, kept it subtle
    private func drawFloodlight(_ context: GraphicsContext, _ size: CGSize) {
        let gradient = Gradient(colors: [Theme.panel.opacity(0.5), .clear])
        context.fill(
            Path(CGRect(origin: .zero, size: size)),
            with: .radialGradient(gradient,
                                  center: CGPoint(x: size.width * 0.42, y: size.height * 0.3),
                                  startRadius: 4,
                                  endRadius: size.width * 0.75)
        )
    }

    private func drawTargetZone(_ context: GraphicsContext, _ geo: CourtGeometry) {
        guard !scene.situation.isFreePlay else { return }
        let start = geo.point(x: scene.situation.zoneStart, y: 0)
        let end = geo.point(x: scene.situation.zoneEnd, y: 0)
        let band = CGRect(x: start.x, y: start.y - 4, width: end.x - start.x, height: 8)
        context.fill(Path(band), with: .color(Color.zoneGreen.opacity(0.22)))

        var label = context.resolve(Text("land here").font(.system(size: scene.labelFontSize)))
        label.shading = .color(Color.zoneGreen)
        let mid = (start.x + end.x) / 2
        context.draw(label, at: CGPoint(x: mid, y: start.y + 16), anchor: .top)
    }

    private func drawCourt(_ context: GraphicsContext, _ geo: CourtGeometry) {
        var floor = Path()
        floor.move(to: geo.point(x: -0.6, y: 0))
        floor.addLine(to: geo.point(x: 15.6, y: 0))
        context.stroke(floor, with: .color(.courtLine.opacity(0.55)), lineWidth: 1)

        for mark in [0.0, Physics.courtEnd] {
            var tick = Path()
            tick.move(to: geo.point(x: mark, y: 0))
            tick.addLine(to: geo.point(x: mark, y: 0.3))
            context.stroke(tick, with: .color(.courtLine.opacity(0.55)), lineWidth: 1)
        }

        var net = Path()
        net.move(to: geo.point(x: Physics.netX, y: 0))
        net.addLine(to: geo.point(x: Physics.netX, y: Physics.netHeight))
        context.stroke(net,
                       with: .color(.courtLine),
                       style: StrokeStyle(lineWidth: 1, dash: [3, 4]))

        var tape = Path()
        tape.move(to: geo.point(x: Physics.netX - 0.12, y: Physics.netHeight))
        tape.addLine(to: geo.point(x: Physics.netX + 0.12, y: Physics.netHeight))
        context.stroke(tape, with: .color(.courtLine), lineWidth: 2.5)
    }

    private func drawOpponent(_ context: GraphicsContext, _ geo: CourtGeometry) {
        let base = geo.point(x: scene.situation.opponentX, y: 0)
        let unit = geo.scale * 0.36
        var figure = Path()

        figure.addEllipse(in: CGRect(x: base.x - unit * 0.28,
                                     y: base.y - unit * 2.9,
                                     width: unit * 0.56,
                                     height: unit * 0.56))
        figure.move(to: CGPoint(x: base.x, y: base.y - unit * 2.34))
        figure.addLine(to: CGPoint(x: base.x, y: base.y - unit * 1.15))
        figure.move(to: CGPoint(x: base.x, y: base.y - unit * 1.15))
        figure.addLine(to: CGPoint(x: base.x - unit * 0.45, y: base.y))
        figure.move(to: CGPoint(x: base.x, y: base.y - unit * 1.15))
        figure.addLine(to: CGPoint(x: base.x + unit * 0.45, y: base.y))
        figure.move(to: CGPoint(x: base.x, y: base.y - unit * 2.0))
        figure.addLine(to: CGPoint(x: base.x - unit * 0.6, y: base.y - unit * 1.5))
        figure.move(to: CGPoint(x: base.x, y: base.y - unit * 2.0))
        figure.addLine(to: CGPoint(x: base.x + unit * 0.55, y: base.y - unit * 2.5))

        context.stroke(figure, with: .color(.courtInk.opacity(0.7)), lineWidth: 2)
    }

    private func drawRacket(_ context: GraphicsContext, _ geo: CourtGeometry) {
        let contact = geo.point(x: Physics.hitX, y: scene.situation.hitHeight)
        let base = geo.point(x: Physics.hitX, y: 0)

        var shaft = Path()
        shaft.move(to: CGPoint(x: base.x - 2, y: base.y))
        shaft.addLine(to: CGPoint(x: contact.x - 2, y: contact.y + 9))
        context.stroke(shaft, with: .color(.courtInk.opacity(0.7)), lineWidth: 2)

        let head = Path(ellipseIn: CGRect(x: contact.x - 7,
                                          y: contact.y - 11,
                                          width: 15,
                                          height: 22))
        context.stroke(head, with: .color(.courtInk.opacity(0.7)), lineWidth: 2)
    }

    private func drawGhost(_ context: GraphicsContext, _ geo: CourtGeometry) {
        guard scene.showGhost, let flight = scene.flight else { return }
        let points = flight.ghost.filter { $0.t <= scene.playbackTime }
        guard points.count > 1 else { return }

        var path = Path()
        path.move(to: geo.point(points[0]))
        for sample in points.dropFirst() {
            path.addLine(to: geo.point(sample))
        }
        context.stroke(path,
                       with: .color(.ghostBlue),
                       style: StrokeStyle(lineWidth: 2, dash: [5, 5]))
    }

    private func drawShuttleTrail(_ context: GraphicsContext, _ geo: CourtGeometry) {
        guard let flight = scene.flight else { return }
        let points = flight.shuttle.filter { $0.t <= scene.playbackTime }
        guard let last = points.last else { return }

        if points.count > 1 {
            var path = Path()
            path.move(to: geo.point(points[0]))
            for sample in points.dropFirst() {
                path.addLine(to: geo.point(sample))
            }
            context.stroke(path, with: .color(.shuttleOrange), lineWidth: 2.5)
        }

        let head = geo.point(last)
        context.fill(Path(ellipseIn: CGRect(x: head.x - 5, y: head.y - 5, width: 10, height: 10)),
                     with: .color(.shuttleOrange))
    }

    private func drawAim(_ context: GraphicsContext, _ geo: CourtGeometry) {
        guard let aim = scene.aimPoint else { return }
        let contact = geo.point(x: Physics.hitX, y: scene.situation.hitHeight)

        var pull = Path()
        pull.move(to: contact)
        pull.addLine(to: aim)
        context.stroke(pull,
                       with: .color(.courtLine),
                       style: StrokeStyle(lineWidth: 1, dash: [4, 4]))

        let dx = contact.x - aim.x
        let dy = contact.y - aim.y
        let angle = atan2(dy, dx)

        var arrow = Path()
        arrow.move(to: contact)
        arrow.addLine(to: CGPoint(x: contact.x + cos(angle) * 64,
                                  y: contact.y + sin(angle) * 64))
        context.stroke(arrow, with: .color(.shuttleOrange), lineWidth: 2.5)
    }
}

extension Color {
    static let courtSurface = Theme.courtFloor
    static let panel = Theme.panel
    static let courtLine = Theme.chalkDim
    static let courtInk = Theme.chalk
    static let shuttleOrange = Theme.shuttle
    static let ghostBlue = Theme.ghost
    static let zoneGreen = Theme.zone
}
