import SwiftUI

/// Où l'on en est dans une suite de questions : les perforations du carnet, celle du moment s'étire.
/// Un seul élément pour VoiceOver : lui donner « Étape 2 sur 5 ».
public struct StepDots: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let step: Int
    private let count: Int

    /// `step` commence à 0.
    public init(step: Int, count: Int) {
        self.step = step
        self.count = count
    }

    public var body: some View {
        HStack(spacing: Spacing.xs) {
            ForEach(0..<count, id: \.self) { index in
                Capsule()
                    .fill(index <= step ? Color.ink : Color.edge)
                    .frame(width: index == step ? 24 : 7, height: 7)
            }
        }
        .frame(minHeight: 44)
        .animation(reduceMotion ? nil : .smooth(duration: 0.38), value: step)
        .accessibilityElement(children: .ignore)
    }
}
