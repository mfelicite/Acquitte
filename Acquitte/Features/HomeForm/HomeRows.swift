import AcquitteCore
import AcquitteDesign
import SwiftUI

/// Les champs d'un logement, en une page ou une question à la fois.
enum HomeField: Hashable {
    case label, street, city, tenant(HomeFormModel.Tenant.ID), email, rent, charges
}

/// Un champ par locataire, et de quoi en ajouter.
struct TenantRows: View {
    @Bindable var model: HomeFormModel
    let focus: FocusState<HomeField?>.Binding
    var problem: Text?
    /// Le champ qui suit le dernier locataire, s'il est à l'écran.
    let next: HomeField?

    var body: some View {
        ForEach($model.tenants) { $tenant in
            TextRow(
                title: "Nom", text: $tenant.name, prompt: Text("Prénom et nom"), problem: tenant.id == model.tenants.first?.id ? problem : nil
            )
            .textInputAutocapitalization(.words)
            .autocorrectionDisabled()
            .focused(focus, equals: .tenant(tenant.id))
            .submitLabel(following(tenant.id) == nil ? .done : .next)
            .onSubmit { focus.wrappedValue = following(tenant.id) }
            .deleteDisabled(model.tenants.count == 1)
        }
        .onDelete { model.removeTenants(at: $0) }
        Button("Ajouter un locataire", systemImage: "plus") {
            focus.wrappedValue = .tenant(model.addTenant())
        }
        .formAction()
    }

    private func following(_ id: HomeFormModel.Tenant.ID) -> HomeField? {
        guard let index = model.tenants.firstIndex(where: { $0.id == id }), index + 1 < model.tenants.count else { return next }
        return .tenant(model.tenants[index + 1].id)
    }
}

struct DueDayRow: View {
    @Binding var day: Int

    var body: some View {
        FormRow(Text("Jour de paiement")) {
            Picker("Jour de paiement", selection: $day) {
                ForEach(1...31, id: \.self) { day in
                    Text("Le \(FrenchText.dayNumber(day))").tag(day)
                }
            }
            .labelsHidden()
            .tint(.ink)
        }
    }
}

extension HomeProblem {
    /// Ce qui manque, ou comment corriger.
    var text: Text {
        switch self {
        case .missingLabel: Text("Donnez un nom à ce logement, pour le reconnaître.")
        case .missingStreet: Text("Indiquez l’adresse : elle figure sur la quittance.")
        case .missingCity: Text("Indiquez le code postal et la ville.")
        case .missingTenant: Text("Indiquez le nom du locataire.")
        case .invalidEmail: Text("Cette adresse e-mail est incomplète. Corrigez-la ou effacez-la.")
        case .consentWithoutEmail: Text("Indiquez l’adresse e-mail, ou retirez la date d’accord.")
        case .invalidRent: Text("Indiquez le loyer, par exemple 650,00.")
        case .invalidCharges: Text("Ce montant ne se lit pas. Écrivez par exemple 70,00.")
        case .endBeforeStart: Text("La sortie est avant l’entrée. Corrigez l’une des deux dates.")
        }
    }
}
