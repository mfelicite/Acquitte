import AcquitteCore
import AcquitteDesign
import SwiftUI

/// Un document émis. Il ne change plus : « Corriger » en crée un autre.
struct DocumentView: View {
    @Bindable var model: DocumentViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if !model.canEmail {
                    ConsentNotice(tenants: model.tenants, action: model.askForConsent)
                        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                        .padding(.horizontal, Spacing.m)
                        .padding(.top, Spacing.xs)
                }
                if let pdf = model.pdf {
                    DocumentReader(pdf: pdf)
                } else {
                    ContentUnavailableView(
                        "Ce document ne s’ouvre pas", systemImage: "doc", description: Text("Déverrouillez votre iPhone, puis rouvrez-le.")
                    )
                }
            }
            .background(Color.paper)
            .navigationTitle(model.receipt?.shortName ?? "")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Fermer") { dismiss() }.barGlass() }
                if let receipt = model.receipt {
                    ToolbarItem(placement: .principal) {
                        ScreenTitle(title: receipt.shortName, subtitle: receipt.monthTitle)
                    }
                }
                if model.canCorrect {
                    ToolbarItem(placement: .primaryAction) {
                        Button(action: model.correct) {
                            HStack(spacing: Spacing.xxs) {
                                Image(systemName: "pencil").accessibilityHidden(true)
                                Text("Corriger")
                            }
                        }
                        .barGlass()
                    }
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                DeliveryBar(note: note, isResend: model.receipt?.delivery != nil, document: model.outgoing, model: model.delivery)
            }
        }
        .sheet(item: $model.consent) { ConsentView(model: $0) }
        .sheet(item: $model.correction) { CorrectionView(model: $0) }
        .deliverySheets(model.delivery)
        .saveFailureAlert(isPresented: $model.saveFailed)
    }

    private var note: Text? {
        if let number = model.replacedBy { 
            return model.receipt?.kind == .rentReceipt ? Text("Annulée et remplacée par \(number)") : Text("Annulé et remplacé par \(number)")
        }
        return model.receipt.map { Text(verbatim: $0.fullStatus) }
    }
}
