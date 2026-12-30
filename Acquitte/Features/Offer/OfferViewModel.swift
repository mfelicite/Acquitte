import AcquitteCore
import AcquitteData
import Foundation
import Observation

/// L'état de l'écran d'achat : les offres, celle qui est choisie, et où en est l'achat.
@Observable
final class OfferViewModel: Identifiable {
    enum Offers: Equatable {
        case loading
        case ready([Offer])
        case unavailable
    }

    enum Message: Equatable {
        case pending
        case purchaseFailed
        case nothingToRestore
        case restoreFailed
    }

    private(set) var offers = Offers.loading
    var selection = Plan.yearly
    var message: Message?
    private(set) var isWorking = false

    @ObservationIgnored private let entitlements: Entitlements
    @ObservationIgnored private let store: RentalStore
    /// L'achat est fait : l'écran se referme, et ce qui l'attendait reprend.
    @ObservationIgnored private let onUnlocked: () -> Void

    init(entitlements: Entitlements, store: RentalStore, onUnlocked: @escaping () -> Void) {
        self.entitlements = entitlements
        self.store = store
        self.onUnlocked = onUnlocked
    }

    var plan: Plan? { entitlements.plan }
    var freeDocumentsLeft: Int { entitlements.freeDocumentsLeft(store) ?? 0 }

    var selectedOffer: Offer? {
        if case .ready(let offers) = offers { offers.first { $0.plan == selection } } else { nil }
    }

    func load() async {
        guard plan == nil else { return }
        offers = .loading
        let loaded = (try? await entitlements.offers()) ?? []
        offers = loaded.isEmpty ? .unavailable : .ready(loaded)
        if let first = loaded.first, !loaded.contains(where: { $0.plan == selection }) { selection = first.plan }
    }

    func buy() async {
        guard let offer = selectedOffer else { return }
        await work(failure: .purchaseFailed) {
            switch try await entitlements.buy(offer.plan) {
            case .bought: finish(otherwise: .purchaseFailed)
            case .pending: message = .pending
            case .cancelled: break
            }
        }
    }

    func restore() async {
        await work(failure: .restoreFailed) {
            try await entitlements.restore()
            finish(otherwise: .nothingToRestore)
        }
    }

    private func finish(otherwise problem: Message) {
        if plan == nil { message = problem } else { onUnlocked() }
    }

    private func work(failure: Message, _ action: () async throws -> Void) async {
        guard !isWorking else { return }
        isWorking = true
        defer { isWorking = false }
        do { try await action() } catch { message = failure }
    }
}
