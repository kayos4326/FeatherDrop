import Foundation

// what kind of shot was just hit, worked out from the launch angle/power
// and where it ended up landing
enum ShotType: String, Codable {
    case smash
    case drive
    case clear
    case drop
    case net
    case out
    case general
}

// one piece of actual badminton advice, tied to a shot type
struct Tip: Codable, Identifiable, Equatable {
    let id: Int
    let type: ShotType
    let title: String
    let text: String
}

enum TipLoader {
    static func load() -> [Tip] {
        guard let url = Bundle.main.url(forResource: "tips", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let tips = try? JSONDecoder().decode([Tip].self, from: data) else {
            assertionFailure("tips.json is missing or malformed")
            return []
        }
        return tips
    }
}

enum ShotClassifier {

    // figures out what type of shot this was. order matters here — net/out
    // get checked first, then it looks at angle + power to guess the shape
    static func classify(flight: Flight, angleDegrees: Double, power: Double) -> ShotType {
        if flight.hitNet { return .net }
        if flight.landingX > Physics.courtEnd { return .out }

        if power > 0.7 && angleDegrees < 12 && flight.landingTime < 1.6 {
            return .smash
        }
        if angleDegrees < 18 && power > 0.45 {
            return .drive
        }
        if angleDegrees >= 32 && flight.landingX > 9.5 {
            return .clear
        }
        if power < 0.35 && flight.landingX < 9.5 {
            return .drop
        }
        return .general
    }
}

extension Array where Element == Tip {
    // grabs a tip for this shot type, falls back to the general pool if
    // there's nothing specific. random pick so you don't see the same line
    // every time in free play
    func tip(for type: ShotType) -> Tip? {
        let matches = filter { $0.type == type }
        if let pick = matches.randomElement() { return pick }
        return filter { $0.type == .general }.randomElement()
    }
}
