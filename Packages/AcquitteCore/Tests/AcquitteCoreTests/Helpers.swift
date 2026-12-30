import Foundation
@testable import AcquitteCore

/// Montant exact à partir de centimes, pour éviter les littéraux flottants.
func euros(_ cents: Int) -> Decimal { Money.fromCents(cents) }

/// Jour civil de test. Les dates des tests sont toujours valides.
func day(_ year: Int, _ month: Int, _ day: Int) -> CivilDate {
    guard let date = CivilDate(year: year, month: month, day: day) else {
        preconditionFailure("Date de test invalide : \(year)-\(month)-\(day)")
    }
    return date
}

func period(_ year: Int, _ month: Int) -> Period {
    guard let period = Period(year: year, month: month) else {
        preconditionFailure("Période de test invalide : \(year)-\(month)")
    }
    return period
}

/// Bail de référence du spec : 650 € de loyer, 70 € de charges.
func standardTerms(start: CivilDate = day(2026, 1, 1), end: CivilDate? = nil) -> LeaseTerms {
    LeaseTerms(rent: euros(65_000), charges: euros(7_000), chargesKind: .provision, dueDay: 5, start: start, end: end)
}
