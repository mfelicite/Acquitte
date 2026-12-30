import Foundation
import Testing
@testable import AcquitteCore

@Suite("Point du mois, pour le widget")
struct RentRoundupTests {
    @Test("Singulier et pluriel", arguments: [
        (0, 2, "0 loyer sur 2", "reçu en janvier"),
        (1, 2, "1 loyer sur 2", "reçu en janvier"),
        (2, 3, "2 loyers sur 3", "reçus en janvier")
    ])
    func words(paid: Int, due: Int, headline: String, detail: String) {
        let roundup = RentRoundup(period: period(2027, 1), due: due, paid: paid)
        #expect(roundup.headline == headline)
        #expect(roundup.detail == detail)
        #expect(!roundup.isComplete)
    }

    @Test("Complet quand tout est reçu, jamais quand rien n'est dû")
    func complete() {
        #expect(RentRoundup(period: period(2027, 1), due: 2, paid: 2).isComplete)
        #expect(!RentRoundup(period: period(2027, 1), due: 0, paid: 0).isComplete)
    }

    @Test("Le fichier n'est réécrit que s'il change, et chaque mois se retrouve")
    func file() throws {
        let file = URL.temporaryDirectory.appending(path: "\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: file) }
        #expect(SharedRoundups.read(from: file) == nil)
        let shared = SharedRoundups(months: [
            RentRoundup(period: period(2026, 12), due: 2, paid: 1), RentRoundup(period: period(2027, 1), due: 2, paid: 0)
        ])
        #expect(try shared.write(to: file))
        #expect(try !shared.write(to: file))
        let read = try #require(SharedRoundups.read(from: file))
        #expect(read[period(2027, 1)]?.paid == 0)
        #expect(read[period(2027, 2)] == nil)
    }
}
