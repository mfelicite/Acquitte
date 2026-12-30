import Foundation

/// Les versements d'un mois tels qu'on les corrige : pour chaque jour, la part du locataire
/// et celle de l'aide au logement.
public struct CorrectionInput: Hashable, Sendable {
    public struct Day: Hashable, Sendable, Identifiable {
        public let id: Int
        public var receivedOn: CivilDate
        public var tenantText: String
        public var housingAidText: String
    }

    public var days: [Day]

    public init(payments: [PaymentEntry]) {
        let byDay = Dictionary(grouping: payments, by: \.receivedOn).sorted { $0.key < $1.key }
        days = byDay.enumerated().map { index, entry in
            func text(_ source: PaymentSource) -> String {
                let sum = entry.value.filter { $0.source == source }.reduce(Decimal(0)) { $0 + $1.amount }
                return sum == 0 ? "" : HomeInput.fieldText(sum)
            }
            return Day(id: index, receivedOn: entry.key, tenantText: text(.tenant), housingAidText: text(.housingAid))
        }
    }

    /// Les versements corrigés, ou `nil` si un montant ne se lit pas. Un champ vide vaut zéro.
    public var payments: [PaymentEntry]? {
        var entries: [PaymentEntry] = []
        for day in days {
            for (text, source) in [(day.tenantText, PaymentSource.tenant), (day.housingAidText, .housingAid)] where !text.trimmed.isEmpty {
                guard let amount = Money.parse(text) else { return nil }
                if amount > 0 { entries.append(PaymentEntry(amount: amount, receivedOn: day.receivedOn, source: source)) }
            }
        }
        return entries
    }
}

/// L'accord du locataire pour l'e-mail, tel qu'il est saisi.
public struct ConsentInput: Hashable, Sendable {
    public var date: CivilDate
    public var email: String

    public init(date: CivilDate, email: String) {
        self.date = date
        self.email = email
    }

    /// L'adresse à enregistrer, ou `nil` si elle est absente ou incomplète.
    public var validEmail: String? {
        HomeInput.looksLikeEmail(email.trimmed) ? email.trimmed : nil
    }
}
