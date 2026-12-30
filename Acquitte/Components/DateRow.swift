import AcquitteCore
import AcquitteDesign
import SwiftUI

/// Une date dans un formulaire. Toucher la ligne ouvre le calendrier juste dessous.
struct DateRow: View {
    let title: LocalizedStringKey
    @Binding var date: CivilDate?
    /// La date choisie quand on ouvre le calendrier d'une date vide.
    let suggestion: CivilDate
    /// Affiché sans date. `nil` si la date est obligatoire.
    var emptyText: LocalizedStringKey?
    var problem: Text?
    /// Le dernier jour possible, s'il y en a un.
    var latest: CivilDate?

    @State private var isOpen = false
    private let calendar = Calendar(identifier: .gregorian)

    var body: some View {
        Button {
            if date == nil { date = suggestion }
            withAnimation { isOpen.toggle() }
        } label: {
            FormRow(Text(title), problem: problem) {
                valueText.foregroundStyle(Color.ink)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .listRowInsets(EdgeInsets(top: Spacing.xxs, leading: Spacing.m, bottom: Spacing.xxs, trailing: Spacing.m))
        .listRowBackground(problem == nil ? Color.card : Color.attentionWash)
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel(Text(title))
        .accessibilityValue(valueText)
        .accessibilityHint(problem ?? Text(isOpen ? "Ferme le calendrier" : "Ouvre le calendrier"))
        if isOpen {
            DatePicker(title, selection: instant, in: ...(latest?.startDate(in: calendar) ?? .distantFuture), displayedComponents: .date)
                .datePickerStyle(.graphical)
                .listRowBackground(Color.card)
            if emptyText != nil {
                Button("Retirer la date") {
                    withAnimation {
                        date = nil
                        isOpen = false
                    }
                }
                .formAction()
            }
        }
    }

    private var valueText: Text {
        if let date { Text(verbatim: FrenchText.shortDate(date)) } else { Text(emptyText ?? "") }
    }

    private var instant: Binding<Date> {
        Binding {
            (date ?? suggestion).startDate(in: calendar) ?? .now
        } set: {
            date = CivilDate($0, calendar: calendar)
        }
    }
}
