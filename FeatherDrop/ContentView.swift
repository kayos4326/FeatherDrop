import SwiftUI

struct ContentView: View {
    // model is @Observable, owned with @State (this is the swift 6 way now,
    // replaces the old StateObject/ObservableObject pattern)
    @State private var model = GameModel()

    // owned here, passed down to AimControlsView as a @Binding
    @State private var accessibleAngle: Double = 35
    @State private var accessiblePower: Double = 0.5
    @State private var showAimControls = false

    // text drawn inside the Canvas doesn't auto-scale like normal Text does,
    // so this handles that manually
    @ScaledMetric(relativeTo: .caption) private var canvasLabelSize: CGFloat = 12

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        ZStack {
            Theme.courtDeep.ignoresSafeArea()
            if model.started {
                game.transition(.opacity)
            } else {
                TitleView { model.started = true }
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.4), value: model.started)
        .preferredColorScheme(.dark)
    }

    // MARK: - Game

    private var game: some View {
        // single column, always — the verdict and controls sit under the
        // court, not beside the header. tried a side-by-side layout for
        // ipad but it just left the header row crowded and everything
        // else empty, so back to the simple version
        VStack(alignment: .leading, spacing: 16) {
            header
            prompt
            courtArea
            footer
            if let tip = model.currentTip {
                TipCard(tip: tip)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
            if showAimControls {
                AimControlsView(angle: $accessibleAngle,
                                power: $accessiblePower,
                                canShoot: model.canShoot) {
                    model.launch(power: accessiblePower, angleDegrees: accessibleAngle)
                }
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
        }
        .padding(24)
        .frame(maxWidth: 900)
    }

    private var header: some View {
        HStack(spacing: 12) {
            HStack(spacing: 2) {
                ForEach(Array(model.situations.enumerated()), id: \.element.id) { position, _ in
                    Button {
                        withAnimation(.easeOut(duration: 0.35)) { model.jump(to: position) }
                    } label: {
                        Circle()
                            .fill(dotColor(at: position))
                            .frame(width: model.index == position ? 10 : 8,
                                   height: model.index == position ? 10 : 8)
                            .frame(width: 28, height: 28)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .disabled(!model.isUnlocked(position))
                    .accessibilityLabel(dotLabel(at: position))
                    .accessibilityHint(model.isUnlocked(position) ? "Replays this situation" : "Not unlocked yet")
                }
            }
            .animation(.easeOut(duration: 0.25), value: model.index)

            Spacer()

            Button {
                withAnimation(.easeOut(duration: 0.3)) { showAimControls.toggle() }
            } label: {
                Image(systemName: "slider.horizontal.3")
            }
            .accessibilityLabel(showAimControls ? "Hide aim controls" : "Show aim controls")
            .accessibilityHint("Aim and hit using sliders instead of dragging")

            Text(model.situation.isFreePlay ? "Free play" : "Situation \(model.index + 1)")
                .font(Theme.eyebrow())
                .foregroundStyle(Theme.shuttle)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Theme.shuttle.opacity(0.16), in: Capsule())
        }
    }

    private var prompt: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(model.situation.prompt)
                .font(Theme.display(.title2, weight: .semibold))
            Text(model.situation.hint)
                .font(.subheadline)
                .foregroundStyle(Theme.chalkDim)
        }
        .fixedSize(horizontal: false, vertical: true)
        .animation(.easeOut(duration: 0.3), value: model.index)
    }

    // MARK: - Court

    private var courtArea: some View {
        TimelineView(.animation(paused: !model.isFlying)) { timeline in
            let elapsed = model.playbackTime(at: timeline.date)

            CourtCanvas(scene: CourtScene(
                situation: model.situation,
                flight: model.flight,
                playbackTime: elapsed,
                aimPoint: model.aimPoint,
                showGhost: model.showGhost,
                labelFontSize: canvasLabelSize
            ))
            .onChange(of: elapsed) { _, newValue in
                if model.hasFinished(at: newValue) {
                    withAnimation(.easeOut(duration: 0.4)) { model.finishFlight() }
                    announce(model.verdict.headline)
                }
            }
        }
        .aspectRatio(680.0 / 430.0, contentMode: .fit)
        .scaleEffect(model.zoom, anchor: .bottomTrailing)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .contentShape(Rectangle())
        .gesture(aimGesture)
        .simultaneousGesture(model.situation.isFreePlay ? zoomGesture : nil)
        .onTapGesture(count: 2) {
            withAnimation(.easeOut(duration: 0.3)) { model.resetZoom() }
        }
        .background {
            GeometryReader { proxy in
                Color.clear
                    .onAppear { model.canvasSize = proxy.size }
                    .onChange(of: proxy.size) { _, newValue in model.canvasSize = newValue }
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Badminton court")
        .accessibilityValue(courtDescription)
        .accessibilityHint("Drag back from the racket and release to hit, or open the aim controls")
    }

    private var footer: some View {
        let layout = typeSize < .accessibility1
            ? AnyLayout(HStackLayout(alignment: .top, spacing: 16))
            : AnyLayout(VStackLayout(alignment: .leading, spacing: 12))

        return layout {
            VStack(alignment: .leading, spacing: 3) {
                Text(model.verdict.headline)
                    .font(.body.weight(.medium))
                    .foregroundStyle(verdictColor)
                if model.verdict.cleared, !model.situation.lesson.isEmpty {
                    Text(model.situation.lesson)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .animation(.easeOut(duration: 0.35), value: model.verdict)

            if model.situation.isFreePlay {
                Text("Tap a dot above to replay any situation.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .transition(.opacity)
            }

            if model.hasResult {
                if model.verdict.cleared, !model.isLastSituation {
                    Button("Next") {
                        withAnimation(.easeOut(duration: 0.35)) { model.advance() }
                    }
                    .buttonStyle(.borderedProminent)
                } else {
                    Button("Try again") { model.resetShot() }
                        .buttonStyle(.bordered)
                }
            }
        }
        .frame(minHeight: 52, alignment: .top)
    }

    // MARK: - Gestures

    // this is the main gesture — one drag sets both angle and power at once
    private var aimGesture: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                guard model.canShoot else { return }
                model.aimPoint = value.location
            }
            .onEnded { value in
                defer { model.aimPoint = nil }
                guard model.canShoot, model.canvasSize != .zero else { return }

                let geo = CourtGeometry(size: model.canvasSize)
                let contact = geo.point(x: Physics.hitX, y: model.situation.hitHeight)
                let dx = contact.x - value.location.x
                let dy = contact.y - value.location.y
                let distance = (dx * dx + dy * dy).squareRoot()
                guard distance > 12 else { return }

                let reference = model.canvasSize.width * 0.34
                model.launch(power: min(1, distance / reference),
                             angleDegrees: atan2(-dy, dx) * 180 / .pi)
            }
    }

    // only in free play — pinch to zoom in on where it landed (this was in
    // the original wireframe so keeping it)
    private var zoomGesture: some Gesture {
        MagnifyGesture()
            .onChanged { value in
                model.zoom = min(max(model.committedZoom * value.magnification, 1), 4)
            }
            .onEnded { _ in
                model.committedZoom = model.zoom
            }
    }

    // MARK: - Helpers

    private func announce(_ message: String) {
        var announcement = AttributedString(message)
        announcement.accessibilitySpeechAnnouncementPriority = .high
        AccessibilityNotification.Announcement(announcement).post()
    }

    private func dotColor(at position: Int) -> Color {
        if position == model.index { return .primary }
        if model.isUnlocked(position) { return .zoneGreen }
        return .secondary.opacity(0.35)
    }

    private func dotLabel(at position: Int) -> String {
        let name = model.situations[position].isFreePlay
            ? "Free play"
            : "Situation \(position + 1)"
        if position == model.index { return name + ", current" }
        return model.isUnlocked(position) ? name + ", unlocked" : name + ", locked"
    }

    private var verdictColor: Color {
        switch model.verdict {
        case .point, .freePlay: return .zoneGreen
        case .net, .out, .wrongZone, .tooSlow: return Theme.fault
        case .pending: return Theme.chalk
        }
    }

    private var courtDescription: String {
        let situation = model.situation
        if situation.isFreePlay {
            return "Free play. No target zone. Pinch to zoom."
        }
        return String(format: "Opponent at %.0f metres. Target zone from %.1f to %.1f metres.",
                      situation.opponentX, situation.zoneStart, situation.zoneEnd)
    }
}

// MARK: - Title

struct TitleView: View {
    let onStart: () -> Void
    @State private var dropped = false
    @State private var lit = false

    var body: some View {
        ZStack {
            // faint ring behind the title, ties back to the floodlight look
            // on the actual court screen
            Circle()
                .stroke(Theme.chalkFaint, lineWidth: 1)
                .frame(width: 340, height: 340)
                .scaleEffect(lit ? 1 : 0.94)
                .opacity(lit ? 1 : 0)

            VStack(spacing: 6) {
                Text("FEATHER DROP")
                    .font(Theme.display(.largeTitle))
                    .tracking(1.5)
                    .foregroundStyle(Theme.chalk)

                Text("SIX SHOTS · REAL DRAG PHYSICS")
                    .font(Theme.eyebrow())
                    .tracking(2)
                    .foregroundStyle(Theme.shuttle)
                    .padding(.top, 2)

                dropIndicator
                    .padding(.vertical, 36)

                Button {
                    withAnimation(.easeOut(duration: 0.4)) { onStart() }
                } label: {
                    Text("Tap to start")
                        .font(Theme.display(.title3, weight: .semibold))
                        .padding(.horizontal, 8)
                }
                .buttonStyle(.borderedProminent)
                .tint(Theme.shuttle)
                .accessibilityHint("Begins the first situation")
            }
            .multilineTextAlignment(.center)
        }
        .padding(24)
        .onAppear {
            dropped = true
            withAnimation(.easeOut(duration: 0.9)) { lit = true }
        }
    }

    // little falling dot on the title screen, basically a preview of what
    // the physics does before you've even played a shot
    private var dropIndicator: some View {
        ZStack {
            Rectangle()
                .fill(Theme.chalkFaint)
                .frame(width: 1, height: 64)
            Circle()
                .fill(Theme.shuttle)
                .frame(width: 12, height: 12)
                .offset(y: dropped ? 32 : -32)
                .animation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true),
                           value: dropped)
        }
        .accessibilityHidden(true)
    }
}

#Preview {
    ContentView()
}


// shows a real badminton tip after a free play shot
struct TipCard: View {
    let tip: Tip

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "lightbulb")
                .font(.subheadline)
                .foregroundStyle(Color.shuttleOrange)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text(tip.title)
                    .font(.subheadline.weight(.medium))
                Text(tip.text)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
        }
        .padding(16)
        .background(Color.panel,
                    in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Badminton tip. \(tip.title). \(tip.text)")
    }
}
