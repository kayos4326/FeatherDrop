# FeatherDrop

A SwiftUI badminton game about air drag. You aim and hit a shuttlecock across a court, and the shuttle flies with real quadratic drag, so it slows down hard and drops far steeper than you aimed. Each level teaches one idea about why badminton shots behave the way they do.

## Gameplay

- **Pull back to aim.** One continuous drag sets the shot's angle and power at the same time, with a live aim arrow. Sliders are also available.
- **Five situations and free play.** Each situation puts the opponent somewhere different and gives you a target zone to land in:
  1. Warm up: just get it over the net.
  2. They're camped at the net: push them back.
  3. They're stuck at the back: bring them forward.
  4. They're out of position: finish it, with a time limit.
  5. Match point: they read your clear.
  6. Free play: no target, pinch to zoom, double-tap to reset.
- **A lesson for each cleared level.** Clearing a situation unlocks a short line explaining the physics behind it.
- **Ghost ball.** After a clear (and always in free play) the app draws the same shot *without* drag, so you can see how much the air changed the flight.
- **Coaching tips.** In free play the app works out what kind of shot you hit (smash, clear, drop, and so on) and shows a matching tip from 15 bundled tips.

## The physics

`Physics.simulate` integrates

```
a = -k·|v|·v - g
```

in 0.5 ms steps. Because drag grows with the *square* of speed, hitting harder gives sharply diminishing returns. In situation 2 a full-power flat drive dies mid-court while a half-power lift travels about twice as far. The drag constant (`k = 0.212`) is tuned to feel right and is roughly ½·ρ·Cd·A / m for a 5 g shuttle. Shots play back at about a third of real speed so the drag is visible.

## Built with

- **SwiftUI only, no UIKit.** Stacks and `AnyLayout` for the UI, plus `Canvas` with `TimelineView(.animation)` for the court and frame-by-frame flight.
- **Swift Observation.** `@Observable` game model with `@State` and `@Binding` for the views.
- **Gestures.** `DragGesture` for aiming, `MagnifyGesture` for pinch-to-zoom, double-tap to reset.
- **Local data only.** Levels and tips load from bundled `situations.json` and `tips.json`. No networking. The court, opponent, racket and shuttle are all drawn in code.
- **Accessibility.** Dynamic Type with `@ScaledMetric`, layouts that re-stack at accessibility text sizes, VoiceOver labels, values and hints on every control, and spoken verdicts via `AccessibilityNotification.Announcement`.

## Project structure

| File | Role |
|---|---|
| `GameModel.swift` | Game state: progress, current shot, verdicts, zoom |
| `Physics.swift` | Flight simulation with and without drag |
| `CourtCanvas.swift` | Draws the court, players, shuttle trail and ghost ball |
| `ContentView.swift` | Main screen and layout |
| `AimControlsView.swift` | Angle and power sliders |
| `Situation.swift`, `Tip.swift` | Data models and JSON loaders |
| `Theme.swift` | Colors and styling |

## Running it

Open `FeatherDrop.xcodeproj` in Xcode and run on an iPhone or iPad simulator. Build notes are in [`FeatherDrop/README.md`](FeatherDrop/README.md).
