import Foundation

/// L'e-mail qui accompagne un document, prêt à relire dans Mail. En français, comme le document.
public struct ReceiptEmail: Hashable, Sendable {
    public let subject: String
    public let body: String
    public let fileName: String

    public init(_ receipt: ReceiptContent, period: Period) {
        let isFull = receipt.kind == .rentReceipt
        subject = "\(receipt.title), \(FrenchText.period(period))"
        fileName = "\(isFull ? "Quittance" : "Reçu") \(receipt.number).pdf"
        let name = isFull ? "votre quittance de loyer" : "votre reçu de paiement partiel"
        let label = isFull ? "Total payé" : "Somme reçue"
        let amount = receipt.amountLines.first { $0.label == label }?.amount ?? ""
        body = """
        Bonjour \(FrenchText.list(receipt.tenantNames)),

        Vous trouverez ci-joint \(name) \(receipt.periodText), pour un montant de \(amount).

        Bonne journée,
        \(receipt.landlordName)
        """
    }
}
