import AcquitteCore
import AcquitteData
import AcquitteDocuments
import Foundation

/// Un document rédigé et mis en page, pas encore émis.
struct DocumentDraft {
    let request: ReceiptRequest
    let content: ReceiptContent
    let pdf: Data
}

enum DraftProblem: Error, Equatable {
    /// Rien n'est encore saisi.
    case missingAmount
    case unreadableAmount
    case missingLandlord
    /// Les noms et les adresses ne tiennent pas sur une page.
    case tooLong
    case other
}

extension RentalStore {
    func draft(_ request: ReceiptRequest) -> Result<DocumentDraft, DraftProblem> {
        guard let signature = landlord?.signature else { return .failure(.missingLandlord) }
        do {
            let content = try ReceiptBuilder.content(for: request)
            return .success(DocumentDraft(request: request, content: content, pdf: try ReceiptPDF.data(for: content, signature: signature)))
        } catch ReceiptError.nothingReceived {
            return .failure(.missingAmount)
        } catch ReceiptError.missingLandlordName, ReceiptPDFError.unreadableSignature {
            return .failure(.missingLandlord)
        } catch ReceiptPDFError.tooLong {
            return .failure(.tooLong)
        } catch {
            return .failure(.other)
        }
    }

    func nextNumber(for period: Period) -> String {
        DocumentRules.nextNumber(for: period, existingNumbers: documents.map(\.number))
    }

    func home(_ id: UUID) -> Home? { homes.first { $0.id == id } }
}
