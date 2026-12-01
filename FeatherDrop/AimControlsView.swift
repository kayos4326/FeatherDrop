import SwiftUI

// Backup way to aim if you can't do the drag gesture (or just don't want to).
// angle/power are owned by ContentView as @State, this view just gets them
// as @Binding so it can read + write without owning the data itself.
struct AimControlsView: View {
    @Binding var angle: Double
    @Binding var power: Double
    let canShoot: Bool
    let onHit: () -> Void

    // at bigger accessibility text sizes the label/slider/value row gets
    // too cramped, so we switch to stacking it vertically instead
    @Environment(\.dynamicTypeSize) private var typeSize

    private var isCompact: Bool { typeSize < .accessibility1 }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            control(title: "Angle",
                    value: $angle,
                    range: -20...80,
                    step: 1,
                    readout: "\(Int(angle))°",
                    spokenValue: "\(Int(angle)) degrees")

            control(title: "Power",
                    value: $power,
                    range: 0...1,
                    step: 0.01,
                    readout: "\(Int(power * 100))%",
                    spokenValue: "\(Int(power * 100)) percent")

            Button("Hit", action: onHit)
                .buttonStyle(.bordered)
                .disabled(!canShoot)
                .accessibilityLabel("Hit the shuttle")
                .accessibilityHint("Plays the shot at the chosen angle and power")
        }
        .padding(16)
        .background(Color.panel,
                    in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    @ViewBuilder
    private func control(title: String,
                         value: Binding<Double>,
                         range: ClosedRange<Double>,
                         step: Double,
                         readout: String,
                         spokenValue: String) -> some View {
        let slider = Slider(value: value, in: range, step: step)
            .accessibilityLabel(title)
            .accessibilityValue(spokenValue)

        let label = Text(title)
            .font(.footnote)
            .foregroundStyle(.secondary)

        let number = Text(readout)
            .font(.footnote)
            .monospacedDigit()

        if isCompact {
            HStack(spacing: 12) {
                label.frame(minWidth: 52, alignment: .leading)
                slider
                number.frame(minWidth: 44, alignment: .trailing)
            }
        } else {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    label
                    Spacer()
                    number
                }
                slider
            }
        }
    }
}
