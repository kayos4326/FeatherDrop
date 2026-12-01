import Foundation
import Observation
import CoreGraphics

// all the game state lives in here. using @Observable (swift 6) instead of
// the old ObservableObject/@Published stuff — views only update for the
// specific properties they actually read
@Observable
final class GameModel {

    // MARK: - Progress

    private(set) var situations: [Situation] = SituationLoader.load()
    private(set) var index = 0
    // furthest situation we've reached so far — lets you jump back to replay
    // anything without losing progress
    private(set) var furthestReached = 0
    var started = false

    var situation: Situation {
        situations.indices.contains(index) ? situations[index] : Situation.placeholder
    }

    var isLastSituation: Bool { index >= situations.count - 1 }

    // MARK: - Current shot

    private(set) var flight: Flight?
    private(set) var verdict: Verdict = .pending
    private(set) var flightStart: Date?

    // saving the angle/power we launched with so free play can figure out
    // what kind of shot it was after
    private(set) var lastAngle: Double = 0
    private(set) var lastPower: Double = 0

    private let tips: [Tip] = TipLoader.load()
    // the tip that matches whatever shot you just hit in free play
    private(set) var currentTip: Tip?

    // finger position while aiming
    var aimPoint: CGPoint?
    var canvasSize: CGSize = .zero

    // zoom level for free play, comes from the pinch gesture
    var zoom: Double = 1
    var committedZoom: Double = 1

    // playing shots back slower than real time so you can actually see the
    // drag effect happening
    let playbackRate = 0.34

    var isFlying: Bool { flightStart != nil }
    var canShoot: Bool { flightStart == nil }
    var showGhost: Bool { situation.isFreePlay || verdict.cleared }
    var hasResult: Bool { flight != nil && flightStart == nil }

    // MARK: - Actions

    func launch(power: Double, angleDegrees: Double) {
        guard canShoot else { return }
        flight = Physics.simulate(power: power,
                                  angleDegrees: angleDegrees,
                                  hitHeight: situation.hitHeight)
        lastAngle = angleDegrees
        lastPower = power
        currentTip = nil
        verdict = .pending
        flightStart = Date()
    }

    // gets called once the shuttle's finished its flight
    func finishFlight() {
        guard let flight, flightStart != nil else { return }
        flightStart = nil
        verdict = situation.judge(flight)

        if situation.isFreePlay {
            let type = ShotClassifier.classify(flight: flight,
                                               angleDegrees: lastAngle,
                                               power: lastPower)
            currentTip = tips.tip(for: type)
        }
    }

    func resetShot() {
        flight = nil
        flightStart = nil
        aimPoint = nil
        verdict = .pending
        currentTip = nil
    }

    func advance() {
        guard !isLastSituation else { return }
        jump(to: index + 1)
    }

    // jumps to a situation you've already unlocked. won't let you skip ahead
    // to something locked on a first playthrough
    func jump(to newIndex: Int) {
        guard situations.indices.contains(newIndex), newIndex <= furthestReached + 1 else { return }
        index = newIndex
        furthestReached = max(furthestReached, newIndex)
        resetZoom()
        resetShot()
    }

    func isUnlocked(_ position: Int) -> Bool { position <= furthestReached }

    func resetZoom() {
        zoom = 1
        committedZoom = 1
    }

    // how much simulated time has passed for a given frame
    func playbackTime(at date: Date) -> Double {
        guard let flightStart else { return .greatestFiniteMagnitude }
        return date.timeIntervalSince(flightStart) * playbackRate
    }

    func hasFinished(at playbackTime: Double) -> Bool {
        guard let flight, flightStart != nil else { return false }
        return playbackTime > flight.duration
    }
}

extension Situation {
    // fallback in case situations.json fails to load, so the app doesn't
    // just crash on launch
    static let placeholder = Situation(id: 0,
                                       prompt: "Situations unavailable.",
                                       hint: "Check situations.json is in the app bundle.",
                                       zone: [6.9, 13.4],
                                       opponentX: 10,
                                       hitHeight: 2.6,
                                       maxTime: nil,
                                       lesson: "")
}
