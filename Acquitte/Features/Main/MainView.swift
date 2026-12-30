import AcquitteData
import AcquitteDesign
import SwiftUI

/// L'app : « Ce mois » et « Historique », avec leurs onglets en bas.
struct MainView: View {
    @Bindable var model: MainModel

    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            switch model.tab {
            case .thisMonth:
                ThisMonthView(model: model.thisMonth, onSettings: model.openSettings) { Task { await model.homeFormClosed() } }
                    .transition(reduceMotion ? .opacity : .move(edge: .leading))
            case .history:
                HistoryView(model: model.history, onSettings: model.openSettings)
                    .transition(reduceMotion ? .opacity : .move(edge: .trailing))
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if model.showsDock { dock }
        }
        .background(Color.paper)
        .sheet(item: $model.settings) { SettingsView(model: $0) }
        .onChange(of: scenePhase, initial: true) { _, phase in
            if phase == .active { Task { await model.refresh() } }
        }
        .onChange(of: model.revision) { Task { await model.refresh() } }
        .onChange(of: model.readyAnswer, initial: true) { _, answer in
            if let answer { Task { await model.handle(answer) } }
        }
    }

    private var dock: some View {
        HStack(spacing: Spacing.s) {
            DockTabs(selection: $model.tab, tabs: [.thisMonth, .history]) { tab in
                switch tab {
                case .thisMonth: Text("Ce mois")
                case .history: Text("Historique")
                }
            }
            Spacer(minLength: 0)
            if model.tab == .thisMonth {
                Button("Ajouter un logement", systemImage: "plus", action: model.thisMonth.addHome)
                    .buttonStyle(RoundButtonStyle(diameter: 62))
                    .transition(.scale(scale: 0.5).combined(with: .opacity))
            }
        }
        // La barre garde sa taille, comme celle du système.
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .padding(.horizontal, Spacing.m)
        .padding(.top, Spacing.l)
        .padding(.bottom, Spacing.xs)
        .frame(maxWidth: 632)
        .frame(maxWidth: .infinity)
        .background {
            LinearGradient(colors: [.paper.opacity(0), .paper], startPoint: .top, endPoint: .center)
                .ignoresSafeArea()
                .allowsHitTesting(false)
        }
    }
}

/// Le grand titre d'un onglet, avec Réglages à droite.
struct ScreenHeader: View {
    let title: LocalizedStringKey
    var subtitle: Text?
    let onSettings: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xxs) {
            HStack(spacing: Spacing.s) {
                Text(title)
                    .font(.largeTitle.bold())
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .foregroundStyle(Color.graphite)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
                Button("Réglages", systemImage: "slider.horizontal.3", action: onSettings)
                    .buttonStyle(RoundButtonStyle())
            }
            subtitle?.foregroundStyle(Color.graphiteSoft)
        }
    }
}

extension View {
    /// Le contenu qui défile ne passe pas sous l'heure.
    func hidesContentUnderClock() -> some View {
        overlay(alignment: .top) {
            Color.clear.frame(height: 0).background(Color.paper, ignoresSafeAreaEdges: .top)
        }
    }
}

#Preview {
    if let store = try? RentalStore(.memory) {
        MainView(model: MainModel(store: store, reminders: Reminders(), lock: AppLock(), entitlements: Entitlements(), widget: WidgetUpdates { _ in }))
    }
}
