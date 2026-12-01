import SwiftUI

// all the colours and fonts for the app in one place. going for a dim,
// lit-up-at-night badminton hall look, and keeping it the same regardless
// of whether the system is in light or dark mode — didn't want to design
// for both so I just picked one look and forced it
enum Theme {

    // MARK: - Court surface

    static let courtFloor = Color(red: 0.078, green: 0.129, blue: 0.114)  // near-black green
    static let courtDeep  = Color(red: 0.043, green: 0.075, blue: 0.067)  // page background
    static let panel      = Color(red: 0.118, green: 0.184, blue: 0.163)  // cards sit above the floor

    // MARK: - Ink

    static let chalk      = Color(red: 0.94, green: 0.95, blue: 0.93)
    static let chalkDim   = chalk.opacity(0.55)
    static let chalkFaint = chalk.opacity(0.22)

    // MARK: - Accents

    static let shuttle = Color(red: 0.93, green: 0.48, blue: 0.24)  // cork and feather
    static let ghost   = Color(red: 0.42, green: 0.68, blue: 0.95)  // the shot without air
    static let zone    = Color(red: 0.38, green: 0.82, blue: 0.60)  // line-judge in
    static let fault   = Color(red: 0.92, green: 0.42, blue: 0.40)  // line-judge out

    // MARK: - Type

    // rounded + heavy weight for headings, used sparingly. built off a text
    // style instead of a fixed size so it still respects Dynamic Type
    static func display(_ style: Font.TextStyle, weight: Font.Weight = .heavy) -> Font {
        .system(style, design: .rounded, weight: weight)
    }

    // small tracked-out caps, for the little scoreboard-style labels
    static func eyebrow(_ style: Font.TextStyle = .caption) -> Font {
        .system(style, design: .monospaced, weight: .medium)
    }
}
