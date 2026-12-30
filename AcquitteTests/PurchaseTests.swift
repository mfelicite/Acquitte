import Foundation
import StoreKitTest
import Testing
@testable import Acquitte

/// Les vrais échanges avec StoreKit, sur l'App Store de test d'Xcode.
/// Sur le simulateur iOS 18, ce magasin met une demi-minute à répondre à chaque achat, et peut bloquer
/// toute la série. Ces tests ne tournent donc d'eux-mêmes que sur une version récente.
@MainActor
@Suite("Achats", .serialized, .enabled(if: ProcessInfo.processInfo.isOperatingSystemAtLeast(.init(majorVersion: 26, minorVersion: 0, patchVersion: 0))))
struct PurchaseTests {
    private final class Here {}

    private let session: SKTestSession
    private let entitlements = Entitlements(system: .system)

    init() throws {
        let url = try #require(Bundle(for: Here.self).url(forResource: "Acquitte", withExtension: "storekit"))
        session = try SKTestSession(contentsOf: url)
        session.resetToDefaultState()
        session.clearTransactions()
        session.disableDialogs = true
    }

    @Test("Les deux offres arrivent avec leur prix, l'annuelle d'abord")
    func offers() async throws {
        let offers = try await entitlements.offers()
        #expect(offers.map(\.plan) == [.yearly, .lifetime])
        #expect(offers.map { $0.price.contains("9") && $0.price.contains("99") } == [true, true])
    }

    @Test("L'achat à vie ouvre les droits ; un remboursement les retire")
    func lifetimeAndRefund() async throws {
        await entitlements.refresh()
        #expect(entitlements.plan == nil)
        let transaction = try await session.buyProduct(identifier: Plan.lifetime.rawValue)
        try await wait { entitlements.plan == .lifetime }
        try session.refundTransaction(identifier: UInt(transaction.id))
        try await wait { entitlements.plan == nil }
    }

    @Test("L'abonnement ouvre les droits tant qu'il court ; l'achat à vie l'emporte")
    func subscription() async throws {
        try await session.buyProduct(identifier: Plan.yearly.rawValue)
        try await wait { entitlements.plan == .yearly }
        #expect(entitlements.canExportSummary)
        try await session.buyProduct(identifier: Plan.lifetime.rawValue)
        try await wait { entitlements.plan == .lifetime }
    }

    @Test("Un abonnement expiré ne donne plus de droit")
    func expired() async throws {
        let transaction = try await session.buyProduct(identifier: Plan.yearly.rawValue)
        try await wait { entitlements.plan == .yearly }
        try session.disableAutoRenewForTransaction(identifier: UInt(transaction.id))
        try session.expireSubscription(productIdentifier: Plan.yearly.rawValue)
        try await wait { entitlements.plan == nil }
    }

    /// Le magasin de test annonce parfois un changement avec quinze secondes de retard.
    private func wait(for condition: () -> Bool) async throws {
        for _ in 0..<200 {
            await entitlements.refresh()
            if condition() { return }
            try await Task.sleep(for: .milliseconds(100))
        }
        #expect(condition())
    }
}
