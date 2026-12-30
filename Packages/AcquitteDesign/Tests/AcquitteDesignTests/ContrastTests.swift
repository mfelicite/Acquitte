import Foundation
import Testing
@testable import AcquitteDesign

@Suite("Contraste des couleurs")
struct ContrastTests {
    private static let textPairs: [(String, ColorToken, [ColorToken])] = [
        ("graphite", Palette.graphite, [Palette.paper, Palette.card, Palette.well, Palette.inkWash, Palette.attentionWash]),
        ("graphiteSoft", Palette.graphiteSoft, [Palette.paper, Palette.card, Palette.well]),
        ("ink", Palette.ink, [Palette.paper, Palette.card, Palette.well, Palette.inkWash]),
        ("onAction", Palette.onAction, [Palette.action, Palette.cobalt]),
        ("onBright", Palette.onBright, [Palette.pink, Palette.yellow]),
        ("attention", Palette.attention, [Palette.paper, Palette.card, Palette.attentionWash]),
        ("sheetInk", Palette.sheetInk, [Palette.sheet]),
        ("sheetSoft", Palette.sheetSoft, [Palette.sheet])
    ]

    @Test("Texte : 4,5:1 au moins, en clair et en sombre", arguments: textPairs.map(\.0))
    func text(name: String) throws {
        let (_, text, grounds) = try #require(Self.textPairs.first { $0.0 == name })
        for ground in grounds {
            #expect(contrast(text.light, ground.light) >= 4.5)
            #expect(contrast(text.dark, ground.dark) >= 4.5)
        }
    }

    @Test("Bords qui ont un sens : 3:1 au moins")
    func edges() {
        for ground in [Palette.paper, Palette.card, Palette.well] {
            #expect(contrast(Palette.edge.light, ground.light) >= 3)
            #expect(contrast(Palette.edge.dark, ground.dark) >= 3)
        }
    }

    /// Rapport de contraste WCAG 2.
    private func contrast(_ first: UInt32, _ second: UInt32) -> Double {
        let values = [luminance(first), luminance(second)].sorted()
        return (values[1] + 0.05) / (values[0] + 0.05)
    }

    private func luminance(_ rgb: UInt32) -> Double {
        func channel(_ shift: UInt32) -> Double {
            let value = Double((rgb >> shift) & 0xFF) / 255
            return value <= 0.03928 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * channel(16) + 0.7152 * channel(8) + 0.0722 * channel(0)
    }
}
