import Foundation

// one point along a trajectory, in court coordinates
struct Sample: Equatable {
    let x: Double   // metres from the hitter's baseline
    let y: Double   // metres above the floor
    let t: Double   // seconds since the hit
}

// full result of one shot — the shuttle's actual path, plus the same hit
// but with drag turned off (i.e. what a normal ball would do)
struct Flight: Equatable {
    let shuttle: [Sample]
    let ghost: [Sample]
    let hitNet: Bool
    let landingX: Double
    let landingTime: Double
    let launchSpeed: Double      // m/s
    let landingSpeed: Double     // m/s
    // total time the shot took, used for playback
    var duration: Double { shuttle.last?.t ?? 0 }
}

enum Physics {

    // MARK: - Court constants (metres)

    static let gravity = 9.81
    // drag coefficient / mass. I tuned this by hand until a ~110 m/s smash
    // dies out around mid-court, which is roughly what happens in real life
    static let dragConstant = 0.212
    static let netX = 6.7
    static let netHeight = 1.55
    static let courtEnd = 13.4
    static let hitX = 1.0

    // maps power (0 to 1) onto a somewhat realistic racket speed range
    static func launchSpeed(forPower power: Double) -> Double {
        6 + min(max(power, 0), 1) * 104
    }

    // MARK: - Integration

    // integrates the shuttle's flight with quadratic drag: a = -k|v|v - g
    //
    // the key thing is drag scales with velocity SQUARED, which is basically
    // the whole point of this app — hit it harder and the air fights back
    // that much more
    static func simulate(power: Double,
                         angleDegrees: Double,
                         hitHeight: Double) -> Flight {

        let v0 = launchSpeed(forPower: power)
        let angle = angleDegrees * .pi / 180
        let dt = 0.0005
        let sampleGap = 0.008
        let maxTime = 9.0

        var x = hitX, y = hitHeight
        var vx = v0 * cos(angle), vy = v0 * sin(angle)

        var gx = x, gy = y
        var gvx = vx, gvy = vy

        var shuttle: [Sample] = [Sample(x: x, y: y, t: 0)]
        var ghost: [Sample] = [Sample(x: gx, y: gy, t: 0)]

        var shuttleDone = false
        var ghostDone = false
        var hitNet = false
        var landingSpeed = 0.0
        var t = 0.0

        while t < maxTime && !(shuttleDone && ghostDone) {
            if !shuttleDone {
                let speed = (vx * vx + vy * vy).squareRoot()
                vx += -dragConstant * speed * vx * dt
                vy += (-gravity - dragConstant * speed * vy) * dt

                let previousX = x
                x += vx * dt
                y += vy * dt

                // hit the net if we cross it below the tape
                if previousX < netX && x >= netX && y < netHeight {
                    hitNet = true
                    shuttleDone = true
                }
                if y <= 0 {
                    y = 0
                    shuttleDone = true
                }
                if shuttleDone {
                    landingSpeed = (vx * vx + vy * vy).squareRoot()
                }
                if shuttleDone || t - (shuttle.last?.t ?? 0) > sampleGap {
                    shuttle.append(Sample(x: x, y: y, t: t))
                }
            }

            if !ghostDone {
                gvy += -gravity * dt
                gx += gvx * dt
                gy += gvy * dt
                if gy <= 0 || gx > 60 {
                    ghostDone = true
                }
                if ghostDone || t - (ghost.last?.t ?? 0) > sampleGap {
                    ghost.append(Sample(x: gx, y: gy, t: t))
                }
            }

            t += dt
        }

        let landing = shuttle.last ?? Sample(x: hitX, y: hitHeight, t: 0)

        return Flight(shuttle: shuttle,
                      ghost: ghost,
                      hitNet: hitNet,
                      landingX: landing.x,
                      landingTime: landing.t,
                      launchSpeed: v0,
                      landingSpeed: landingSpeed)
    }
}

// the result of a shot, judged against whatever the situation asked for
enum Verdict: Equatable {
    case pending
    case net
    case out(Double)
    case wrongZone(Double)
    case tooSlow(Double)
    case point(distance: Double, time: Double)
    case freePlay

    var cleared: Bool {
        switch self {
        case .point, .freePlay: return true
        default: return false
        }
    }

    var headline: String {
        switch self {
        case .pending:
            return "Drag back from the racket, then release"
        case .net:
            return "Net."
        case .out(let x):
            return String(format: "Out — %.1f m.", x)
        case .wrongZone(let x):
            return String(format: "Landed %.1f m — wrong zone.", x)
        case .tooSlow(let t):
            return String(format: "In, but slow — %.2f s. They got there.", t)
        case .point(let d, let t):
            return String(format: "Point. %.1f m in %.2f s.", d, t)
        case .freePlay:
            return "Nice."
        }
    }
}

extension Situation {
    // checks a finished flight against this situation's target zone
    func judge(_ flight: Flight) -> Verdict {
        if isFreePlay { return .freePlay }
        if flight.hitNet { return .net }
        if flight.landingX > Physics.courtEnd { return .out(flight.landingX) }
        if flight.landingX < zoneStart || flight.landingX > zoneEnd {
            return .wrongZone(flight.landingX)
        }
        if let limit = maxTime, flight.landingTime > limit {
            return .tooSlow(flight.landingTime)
        }
        return .point(distance: flight.landingX, time: flight.landingTime)
    }
}
