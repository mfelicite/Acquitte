import AcquitteCore
import Foundation
import UIKit

func day(_ year: Int, _ month: Int, _ day: Int) -> CivilDate {
    CivilDate(year: year, month: month, day: day)!
}

@MainActor
enum Samples {
    static func content(
        number: String = "2027-01-001",
        issuedOn: CivilDate = day(2027, 1, 5),
        tenants: [String] = ["Hugo Lemaire"],
        landlord: LandlordIdentity = LandlordIdentity(
            name: "Claire Vasseur", kind: .person, address: PostalAddress(street: "8 rue du Moulin", city: "69003 Lyon")
        ),
        address: PostalAddress = PostalAddress(street: "12 rue des Lilas", city: "69007 Lyon"),
        payments: [PaymentEntry],
        replaces: ReplacedDocument? = nil
    ) throws -> ReceiptContent {
        let terms = LeaseTerms(rent: 650, charges: 70, chargesKind: .provision, dueDay: 5, start: day(2025, 9, 1))
        return try ReceiptBuilder.content(for: ReceiptRequest(
            number: number, issuedOn: issuedOn, landlord: landlord, tenantNames: tenants, propertyAddress: address,
            chargesKind: .provision, due: RentCalculator.amountDue(for: day(2027, 1, 1).period, terms: terms)!,
            payments: payments, replaces: replaces
        ))
    }

    static func full() throws -> ReceiptContent {
        try content(payments: [PaymentEntry(amount: 720, receivedOn: day(2027, 1, 5), source: .tenant)])
    }

    static func partial() throws -> ReceiptContent {
        try content(payments: [PaymentEntry(amount: 400, receivedOn: day(2027, 1, 5), source: .tenant)])
    }

    static func correction() throws -> ReceiptContent {
        try content(
            number: "2027-01-002", issuedOn: day(2027, 1, 6),
            payments: [
                PaymentEntry(amount: 500, receivedOn: day(2027, 1, 5), source: .tenant),
                PaymentEntry(amount: 220, receivedOn: day(2027, 1, 5), source: .housingAid)
            ],
            replaces: ReplacedDocument(number: "2027-01-001", kind: .rentReceipt)
        )
    }

    /// Trois locataires, des adresses longues, plusieurs versements et une correction.
    static func longest() throws -> ReceiptContent {
        try content(
            number: "2027-01-012", issuedOn: day(2027, 1, 28),
            tenants: ["Marie-Antoinette de La Rochefoucauld-Montmorency", "Jean-Christophe Vandenbroucke", "Alexandrine Bouchard-Desrosiers"],
            landlord: LandlordIdentity(
                name: "Les Terrasses du Vieux Moulin de Saint-Rambert", kind: .sci,
                address: PostalAddress(street: "Résidence Les Terrasses du Parc, bâtiment C, escalier 4, 128 bis avenue du Général de Gaulle", city: "69450 Saint-Cyr-au-Mont-d’Or")
            ),
            address: PostalAddress(street: "Résidence universitaire Les Jardins de la Croix-Rousse, bâtiment B, 3e étage, appartement 312, 245 boulevard de la Croix-Rousse", city: "69004 Lyon"),
            payments: [
                PaymentEntry(amount: 200, receivedOn: day(2027, 1, 5), source: .tenant),
                PaymentEntry(amount: 150, receivedOn: day(2027, 1, 12), source: .tenant),
                PaymentEntry(amount: 150, receivedOn: day(2027, 1, 19), source: .tenant),
                PaymentEntry(amount: 220, receivedOn: day(2027, 1, 25), source: .housingAid)
            ],
            replaces: ReplacedDocument(number: "2027-01-009", kind: .partialPaymentReceipt)
        )
    }

    /// Un tracé bleu sur fond transparent, comme celui de l'écran Signature.
    static var signature: Data {
        let format = UIGraphicsImageRendererFormat()
        format.opaque = false
        format.scale = 3
        return UIGraphicsImageRenderer(size: CGSize(width: 250, height: 100), format: format).pngData { _ in
            let path = UIBezierPath()
            path.move(to: CGPoint(x: 50, y: 14))
            path.addCurve(to: CGPoint(x: 48, y: 78), controlPoint1: CGPoint(x: 0, y: 10), controlPoint2: CGPoint(x: 5, y: 95))
            path.addCurve(to: CGPoint(x: 92, y: 60), controlPoint1: CGPoint(x: 75, y: 65), controlPoint2: CGPoint(x: 92, y: 5))
            for step in 0..<4 {
                let x = 92 + CGFloat(step) * 26
                path.addCurve(to: CGPoint(x: x + 26, y: 60), controlPoint1: CGPoint(x: x + 6, y: 90), controlPoint2: CGPoint(x: x + 16, y: 25))
            }
            path.addCurve(to: CGPoint(x: 240, y: 40), controlPoint1: CGPoint(x: 205, y: 85), controlPoint2: CGPoint(x: 220, y: 50))
            path.lineWidth = 3
            path.lineCapStyle = .round
            UIColor(red: 0x1F / 255, green: 0x22 / 255, blue: 0xD6 / 255, alpha: 1).setStroke()
            path.stroke()
        }
    }
}
