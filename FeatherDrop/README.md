# Feather Drop — build notes

## Setting it up in Xcode

1. New project → iOS → App → SwiftUI, product name `FeatherDrop`. Deployment target **iOS 17 or later** (required by `@Observable`, `MagnifyGesture`, and the two-parameter `onChange`).
2. Delete the generated `ContentView.swift` and `FeatherDropApp.swift`.
3. Drag in all eight Swift files: `FeatherDropApp`, `ContentView`, `AimControlsView`, `CourtCanvas`, `GameModel`, `Physics`, `Situation`, `Theme`, `Tip`.
4. Drag in `situations.json` and `tips.json`. **Tick "Copy items if needed"**, then confirm both appear under Target → Build Phases → Copy Bundle Resources. If either's missing, the app falls back gracefully instead of crashing — but you'd be demoing a broken game.
5. Run on an iPad simulator.

## How each requirement is met

| Requirement | Where |
|---|---|
| SwiftUI only, no UIKit | `VStack` / `HStack` / `ZStack` / `AnyLayout` throughout; zero UIKit imports or types |
| `@State` | `ContentView` owns the model, the two aim values, and the controls toggle |
| `@Binding` | `AimControlsView` takes `angle` and `power` as bindings it reads and writes without owning |
| `@Observable` (Swift 6) | `GameModel` — all shot and progress state, observed per-property with no `ObservableObject` |
| Zero networking | No `URLSession`, no remote anything |
| Local assets only | Bundled `situations.json`, one SF Symbol; court, opponent, racket and shuttle are all `Path`s drawn in code |
| Custom animations | `withAnimation` on verdict, advance, zoom reset and panel toggle; `.transition` on the lesson line and controls panel; the flight itself is driven frame-by-frame by `TimelineView(.animation)` |
| Complex gesture | `DragGesture` pull-back sets angle **and** power from one continuous drag, with a live aim arrow. Plus `MagnifyGesture` for pinch-to-zoom in free play, double-tap to reset |
| Accessibility — Dynamic Type | Semantic fonts everywhere; `@ScaledMetric` for the canvas label, which is drawn rather than laid out; footer and aim rows re-stack via `AnyLayout` at accessibility sizes |
| Accessibility — labels | Labels, values and hints on the court, progress dots, both sliders and every button; verdicts announced with `AccessibilityNotification.Announcement` |

## Where the physics lives

`Physics.simulate` integrates `a = -k·|v|·v - g` at 0.5 ms steps and returns two paths: the shuttle, and the same hit with drag switched off — that second one is the ghost ball.

Drag scaling with the *square* of speed is the entire point. Situation 2 is the hinge: a full-power flat drive dies mid-court, while a lazy half-power lift travels twice as far.

`dragConstant = 0.212` is tuned, not derived. If you want a defensible number on camera, it's roughly ½·ρ·Cd·A / m for a 5 g shuttle with a ~6.5 cm skirt.

## Before recording

- Play situation 2 badly on purpose, then correctly. That contrast is the demo.
- The ghost ball only appears once a situation is cleared, and in free play. Save it.
- Demo the accessibility work explicitly — bump Dynamic Type in Settings and show the layout re-stacking, then show the slider controls. Markers rarely see anyone actually do this.
- Have an answer ready for "why a Canvas instead of stacks": the trajectory is computed, not composed, and Canvas is pure SwiftUI. The surrounding UI is all stack-based.
