import Foundation
@testable import AcquitteCore

func date(_ year: Int, _ month: Int, _ day: Int) -> CivilDate {
    CivilDate(year: year, month: month, day: day)!
}

func period(_ year: Int, _ month: Int) -> RentPeriod {
    RentPeriod(year: year, month: month)!
}

func decimal(_ text: String) -> Decimal {
    Decimal(string: text, locale: Locale(identifier: "en_US_POSIX"))!
}

func paid(_ amount: String, on day: CivilDate = date(2027, 1, 5), from source: PaymentSource = .tenant) -> PaymentEntry {
    PaymentEntry(amount: decimal(amount), receivedOn: day, source: source)!
}

/// The lease of the specification: 650 € of rent and 70 € of charges.
func lease(
    rent: String = "650",
    start: CivilDate = date(2025, 9, 1),
    end: CivilDate? = nil,
    dueDay: Int = 5
) throws -> LeaseTerms {
    try LeaseTerms(rent: decimal(rent), charges: 70, chargesKind: .provision, dueDay: dueDay, start: start, end: end)
}

let landlord = LandlordDetails(name: "Camille Martin", address: "3 rue de la Paix, 69002 Lyon", city: "Lyon")
let tenancy = TenancyDetails(tenantNames: ["Alex Durand"], propertyAddress: "12 rue des Lilas, 69003 Lyon")

func issue(
    _ payments: [PaymentEntry],
    lease terms: LeaseTerms,
    existing: [DocumentNumber] = [],
    replacing replaced: RentDocument.Reference? = nil,
    today: CivilDate = date(2027, 1, 5)
) throws -> RentDocument {
    let settlement = Settlement(due: terms.amountDue(for: period(2027, 1))!, payments: payments)
    return try RentDocument.issue(
        for: settlement, landlord: landlord, tenancy: tenancy,
        existingNumbers: existing, replacing: replaced, today: today
    )
}
