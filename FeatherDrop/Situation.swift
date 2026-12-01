import Foundation

// one of the six situations, loaded from situations.json which ships in the
// app bundle — no network calls involved
struct Situation: Codable, Identifiable, Equatable {
    let id: Int
    let prompt: String
    let hint: String
    // start/end of the target zone in metres. nil = free play, no target,
    // ghost ball always shows
    let zone: [Double]?
    // where the opponent is standing, in metres
    let opponentX: Double
    // height of the racket contact point, in metres
    let hitHeight: Double
    // optional time limit for the shot in seconds (only used for the smash one)
    let maxTime: Double?
    // the line you unlock once you clear this situation
    let lesson: String

    var isFreePlay: Bool { zone == nil }

    var zoneStart: Double { zone?.first ?? 0 }
    var zoneEnd: Double { zone?.last ?? 0 }
}

enum SituationLoader {
    // loads and decodes situations.json from the bundle. asserts in debug if
    // it's missing/broken since that means something went wrong in the
    // Xcode project setup, not something that should happen at runtime
    static func load() -> [Situation] {
        guard let url = Bundle.main.url(forResource: "situations", withExtension: "json") else {
            assertionFailure("situations.json is missing from the app bundle")
            return []
        }
        do {
            let data = try Data(contentsOf: url)
            return try JSONDecoder().decode([Situation].self, from: data)
        } catch {
            assertionFailure("Could not decode situations.json: \(error)")
            return []
        }
    }
}
