import AcquitteCore
import AcquitteData
import Foundation
import Observation
import StoreKit
import UIKit

/// Les deux façons d'acheter Acquitte.
enum Plan: String, CaseIterable {
    case yearly = "fr.acquitte.abonnement.annuel"
    case lifetime = "fr.acquitte.avie"
}

/// Un achat proposé, au prix donné par l'App Store.
struct Offer: Identifiable, Hashable {
    let plan: Plan
    /// « 9,99 € »
    let price: String

    var id: Plan { plan }
}

/// Ce que l'app demande à l'App Store. Remplacé par des réponses choisies dans les tests.
struct PurchaseServices {
    enum Outcome {
        case bought
        case cancelled
        /// L'achat attend l'accord d'un parent, ou de la banque.
        case pending
    }

    var offers: () async throws -> [Offer]
    var buy: (Plan) async throws -> Outcome
    /// Relit les achats du compte Apple.
    var sync: () async throws -> Void
    /// L'achat en cours de validité.
    var currentPlan: () async -> Plan?
    /// Un signal à chaque achat, renouvellement ou remboursement.
    var updates: () -> AsyncStream<Void>
}

/// Ce que la personne a le droit de faire : l'unique endroit qui le décide.
@Observable
final class Entitlements {
    /// `nil` sans achat.
    private(set) var plan: Plan?

    @ObservationIgnored private let system: PurchaseServices
    @ObservationIgnored private var listening: Task<Void, Never>?

    init(system: PurchaseServices = .system) {
        self.system = system
    }

    isolated deinit { listening?.cancel() }

    /// À l'ouverture : lit les achats, puis suit leurs changements.
    func start() async {
        if listening == nil {
            let updates = system.updates()
            listening = Task { [weak self] in
                for await _ in updates { await self?.refresh() }
            }
        }
        await refresh()
    }

    func refresh() async { plan = await system.currentPlan() }

    // MARK: Droits

    /// `nil` si l'achat est fait : il n'y a plus rien à compter.
    func freeDocumentsLeft(_ store: RentalStore) -> Int? {
        plan == nil ? FreeAllowance.remaining(after: store.documents) : nil
    }

    func canIssue(_ store: RentalStore) -> Bool { freeDocumentsLeft(store) != 0 }
    var canExportSummary: Bool { plan != nil }

    // MARK: Achats

    func offers() async throws -> [Offer] { try await system.offers() }

    func buy(_ plan: Plan) async throws -> PurchaseServices.Outcome {
        let outcome = try await system.buy(plan)
        if outcome == .bought { await refresh() }
        return outcome
    }

    func restore() async throws {
        try await system.sync()
        await refresh()
    }
}

extension PurchaseServices {
    static let system = PurchaseServices(
        offers: { try await Storefront.offers() },
        buy: { try await Storefront.buy($0) },
        sync: { try await Storefront.sync() },
        currentPlan: { await Storefront.currentPlan() },
        updates: { Storefront.updates() }
    )
}

/// L'App Store, par StoreKit 2.
private enum Storefront {
    static func offers() async throws -> [Offer] {
        let products = try await Product.products(for: Plan.allCases.map(\.rawValue))
        return Plan.allCases.compactMap { plan in
            products.first { $0.id == plan.rawValue }.map { Offer(plan: plan, price: $0.displayPrice) }
        }
    }

    static func buy(_ plan: Plan) async throws -> PurchaseServices.Outcome {
        guard let product = try await Product.products(for: [plan.rawValue]).first,
              let scene = UIApplication.shared.connectedScenes.first else { throw StoreKitError.notAvailableInStorefront }
        switch try await product.purchase(confirmIn: scene) {
        case .success(let verification):
            // Une transaction que l'App Store n'a pas signée n'ouvre aucun droit.
            try await verification.payloadValue.finish()
            return .bought
        case .pending: return .pending
        case .userCancelled: return .cancelled
        @unknown default: return .cancelled
        }
    }

    static func sync() async throws { try await AppStore.sync() }

    static func currentPlan() async -> Plan? {
        var plan: Plan?
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result, transaction.revocationDate == nil else { continue }
            // L'achat à vie l'emporte sur l'abonnement.
            if plan != .lifetime, let bought = Plan(rawValue: transaction.productID) { plan = bought }
        }
        return plan
    }

    static func updates() -> AsyncStream<Void> {
        AsyncStream { continuation in
            let task = Task {
                for await result in Transaction.updates {
                    guard case .verified(let transaction) = result else { continue }
                    await transaction.finish()
                    continuation.yield()
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }
}
