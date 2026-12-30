import AcquitteDesign
import SwiftUI

/// Un champ de texte dans un formulaire, avec ce qu'il faut corriger dessous.
struct TextRow: View {
    let title: LocalizedStringKey
    @Binding var text: String
    let prompt: Text
    var problem: Text?

    var body: some View {
        FormRow(Text(title), problem: problem, isField: true) {
            TextField(title, text: $text, prompt: prompt.foregroundStyle(Color.graphiteSoft))
                .frame(minHeight: 44)
                .accessibilityLabel(Text(title))
                .accessibilityHint(problem ?? Text(verbatim: ""))
        }
    }
}
