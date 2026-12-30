import SwiftUI

/// Une ligne de formulaire : le libellé à gauche, la valeur à droite. Aux très grandes tailles
/// de texte, la valeur passe sous le libellé. Un problème s'explique sous la ligne.
///
/// Le libellé visible est masqué à VoiceOver : le contrôle posé à droite porte le sien.
public struct FormRow<Value: View>: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    private let label: Text
    private let problem: Text?
    private let isField: Bool
    private let value: Value
    @FocusState private var isFocused: Bool

    /// `isField` : la valeur est un champ de texte. Toucher la ligne n'importe où ouvre alors le clavier.
    public init(_ label: Text, problem: Text? = nil, isField: Bool = false, @ViewBuilder value: () -> Value) {
        self.label = label
        self.problem = problem
        self.isField = isField
        self.value = value()
    }

    public var body: some View {
        let isStacked = dynamicTypeSize.isAccessibilitySize
        let layout = isStacked
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.xxs))
            : AnyLayout(HStackLayout(spacing: Spacing.m))
        VStack(alignment: .leading, spacing: Spacing.xxs) {
            layout {
                label
                    .foregroundStyle(Color.graphite)
                    .fixedSize(horizontal: !isStacked, vertical: true)
                    .accessibilityHidden(true)
                value
                    .focused($isFocused)
                    .multilineTextAlignment(isStacked ? .leading : .trailing)
                    .frame(maxWidth: .infinity, alignment: isStacked ? .leading : .trailing)
            }
            .frame(minHeight: 44)
            .contentShape(.rect)
            .gesture(TapGesture().onEnded { isFocused = true }, isEnabled: isField)
            if let problem {
                FormProblem(problem).padding(.bottom, Spacing.xs)
            }
        }
        .alignmentGuide(.listRowSeparatorLeading) { $0[.leading] }
        .listRowInsets(EdgeInsets(top: Spacing.xxs, leading: Spacing.m, bottom: Spacing.xxs, trailing: Spacing.m))
        .listRowBackground(problem == nil ? Color.card : Color.attentionWash)
    }
}

public extension View {
    /// L'habillage commun des formulaires et des listes.
    func acquitteForm() -> some View {
        formStyle(.grouped)
            .scrollContentBackground(.hidden)
            .background(Color.paper)
            .listRowSeparatorTint(.rule)
            .headerProminence(.increased)
    }
}

/// Le titre d'une section de formulaire.
public struct FormHeader: View {
    private let title: Text

    public init(_ title: Text) {
        self.title = title
    }

    public var body: some View {
        title
            .font(.headline)
            .foregroundStyle(Color.graphite)
            .textCase(nil)
            .accessibilityAddTraits(.isHeader)
    }
}

/// L'aide sous un groupe de lignes.
public struct FormFooter: View {
    private let text: Text

    public init(_ text: Text) {
        self.text = text
    }

    public var body: some View {
        text.font(.footnote).foregroundStyle(Color.graphiteSoft)
    }
}

/// Ce qui manque ou se corrige : une icône et une phrase qui dit quoi faire.
public struct FormProblem: View {
    private let text: Text

    public init(_ text: Text) {
        self.text = text
    }

    public var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.xs) {
            Image(systemName: "exclamationmark.circle").accessibilityHidden(true)
            text
        }
        .font(.footnote)
        .foregroundStyle(Color.attention)
    }
}

public extension Button {
    /// Une ligne de formulaire qui déclenche une action.
    func formAction(isProblem: Bool = false) -> some View {
        buttonStyle(FormActionStyle())
            .alignmentGuide(.listRowSeparatorLeading) { $0[.leading] }
            .listRowInsets(EdgeInsets(top: Spacing.xxs, leading: Spacing.m, bottom: Spacing.xxs, trailing: Spacing.m))
            .listRowBackground(isProblem ? Color.attentionWash : Color.card)
    }
}

private struct FormActionStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .labelStyle(FormActionLabelStyle())
            .foregroundStyle(Color.ink)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(.rect)
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

private struct FormActionLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: Spacing.xs) {
            configuration.icon
            configuration.title
        }
    }
}
