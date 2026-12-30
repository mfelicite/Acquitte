import AcquitteCore
import AcquitteDesign
import SwiftUI

/// Une ligne de montant, lue d'un trait par VoiceOver.
struct AmountRow: View {
    let title: Text
    let amount: Decimal
    var isTotal = false

    var body: some View {
        FormRow(title.fontWeight(isTotal ? .semibold : .regular)) {
            Text(verbatim: FrenchText.euros(amount)).fontWeight(isTotal ? .semibold : .regular).monospacedDigit()
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(FrenchText.euros(amount))
    }
}

/// Un montant à saisir.
struct AmountField: View {
    let title: LocalizedStringKey
    @Binding var text: String

    var body: some View {
        HStack(spacing: Spacing.xxs) {
            TextField(title, text: $text, prompt: Text(verbatim: "0,00").foregroundStyle(Color.graphiteSoft))
                .keyboardType(.decimalPad)
                .monospacedDigit()
                .frame(minHeight: 44)
                .accessibilityLabel(Text(title))
            Text(verbatim: "€").accessibilityHidden(true)
        }
    }
}

/// Le titre d'une feuille, avec ce qu'elle concerne dessous.
struct ScreenTitle: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(spacing: 0) {
            Text(verbatim: title).font(.headline)
            Text(verbatim: subtitle).font(.footnote).foregroundStyle(Color.graphiteSoft)
        }
        .lineLimit(1)
        .foregroundStyle(Color.graphite)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

/// L'aperçu d'un document dans un formulaire. Le toucher l'ouvre en grand.
struct DocumentPreviewSection: View {
    let pdf: Data
    let content: ReceiptContent
    let onOpen: () -> Void

    var body: some View {
        Section {
            DocumentPage(pdf: pdf, content: content)
                .onTapGesture(perform: onOpen)
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
        } header: {
            HStack {
                FormHeader(Text("Aperçu"))
                Spacer()
                Button(action: onOpen) {
                    Text("Voir en grand").font(.body).frame(minHeight: 44).contentShape(.rect)
                }
                .foregroundStyle(Color.ink)
                .textCase(nil)
            }
        }
    }
}
