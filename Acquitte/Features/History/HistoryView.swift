import AcquitteCore
import AcquitteDesign
import SwiftUI

/// L'historique : le total de l'année, puis chaque document.
struct HistoryView: View {
    @Bindable var model: HistoryViewModel
    let onSettings: () -> Void

    @ScaledMetric(relativeTo: .largeTitle) private var amountSize = 40

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.l) {
                ScreenHeader(title: "Historique", onSettings: onSettings)
                if model.isEmpty {
                    Text("Vos quittances apparaîtront ici dès la première.")
                        .foregroundStyle(Color.graphiteSoft)
                } else {
                    filters
                    if let summary = model.summary { year(summary) }
                    documents
                }
            }
            .padding(.horizontal, Spacing.m)
            .padding(.vertical, Spacing.xs)
            .frame(maxWidth: 600)
            .frame(maxWidth: .infinity)
        }
        .hidesContentUnderClock()
        .background(Color.paper)
        .sheet(item: $model.document) { DocumentView(model: $0) }
        .sheet(item: $model.share) { file in
            ShareSheet(file: file) { _ in model.shareFinished() }.ignoresSafeArea()
        }
        .alert("Le récapitulatif n’a pas pu être préparé", isPresented: $model.exportFailed) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Vérifiez l’espace libre de votre iPhone, puis réessayez.")
        }
    }

    /// Un choix n'apparaît que s'il y a de quoi choisir.
    @ViewBuilder private var filters: some View {
        if model.homes.count > 1 || model.years.count > 1 {
            VStack(spacing: 0) {
                if model.homes.count > 1 {
                    filter("Logement") {
                        Picker("Logement", selection: $model.homeID) {
                            ForEach(model.homes) { Text(verbatim: $0.label).tag(Optional($0.id)) }
                        }
                    }
                }
                if model.homes.count > 1 && model.years.count > 1 { Divider().overlay(Color.rule).padding(.leading, Spacing.m) }
                if model.years.count > 1 {
                    filter("Année") {
                        Picker("Année", selection: $model.year) {
                            ForEach(model.years, id: \.self) { Text(verbatim: String($0)).tag($0) }
                        }
                    }
                }
            }
            .groupSurface()
        }
    }

    private func filter(_ title: LocalizedStringKey, @ViewBuilder picker: () -> some View) -> some View {
        FormRow(Text(title)) { picker().labelsHidden().tint(.ink) }
            .padding(.leading, Spacing.m)
            .padding(.trailing, Spacing.xxs)
            .padding(.vertical, Spacing.xxs)
    }

    private func year(_ summary: AnnualSummary) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xxs) {
            Text("Loyers encaissés en \(String(summary.year))").font(.headline)
            Text(verbatim: FrenchText.shortEuros(summary.totalReceived))
                .font(.system(size: amountSize, weight: .semibold))
                .monospacedDigit()
                .minimumScaleFactor(0.6)
                .lineLimit(1)
                .padding(.top, Spacing.s)
            if let first = summary.rows.first?.period, let last = summary.rows.last?.period {
                let months = first == last ? String(localized: "en \(FrenchText.month(first))") : "\(FrenchText.ofMonth(first)) à \(FrenchText.month(last))"
                let progress = summary.paidCount > 1
                    ? Text("\(summary.paidCount) mois payés sur \(summary.rows.count), \(months)")
                    : Text("\(summary.paidCount) mois payé sur \(summary.rows.count), \(months)")
                progress.font(.subheadline).foregroundStyle(Color.graphiteSoft)
            }
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Spacing.xs) { exports }
                VStack(spacing: Spacing.xs) { exports }
            }
            .buttonStyle(SoftButtonStyle())
            .padding(.top, Spacing.s)
        }
        .foregroundStyle(Color.graphite)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.m)
        .groupSurface()
    }

    @ViewBuilder private var exports: some View {
        Button("PDF", systemImage: "square.and.arrow.up", action: model.sharePDF)
            .accessibilityLabel("Partager le récapitulatif en PDF")
        Button("CSV", systemImage: "square.and.arrow.up", action: model.shareCSV)
            .accessibilityLabel("Partager le récapitulatif pour un tableur, en CSV")
    }

    private var documents: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text("Documents")
                .font(.headline)
                .foregroundStyle(Color.graphite)
                .padding(.horizontal, Spacing.m)
                .accessibilityAddTraits(.isHeader)
            let documents = model.documents
            if documents.isEmpty {
                Text("Aucun document cette année-là.")
                    .foregroundStyle(Color.graphiteSoft)
                    .padding(.horizontal, Spacing.m)
            } else {
                VStack(spacing: 0) {
                    ForEach(documents) { receipt in
                        if receipt.id != documents.first?.id { Divider().overlay(Color.rule).padding(.leading, Spacing.m) }
                        row(receipt)
                    }
                }
                .groupSurface()
            }
        }
    }

    private func row(_ receipt: IssuedReceipt) -> some View {
        let isReplaced = model.isReplaced(receipt)
        return Button { model.open(receipt) } label: {
            HStack(spacing: Spacing.s) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: receipt.listTitle)
                        .strikethrough(isReplaced)
                        .foregroundStyle(isReplaced ? Color.graphiteSoft : Color.graphite)
                    detail(receipt, isReplaced: isReplaced)
                        .font(.footnote)
                        .foregroundStyle(Color.graphiteSoft)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.graphiteSoft)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, Spacing.m)
            .padding(.vertical, 10)
            .frame(minHeight: 64)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    private func detail(_ receipt: IssuedReceipt, isReplaced: Bool) -> Text {
        if isReplaced {
            receipt.kind == .rentReceipt ? Text("N° \(receipt.number), remplacée") : Text("N° \(receipt.number), remplacé")
        } else if let replaced = receipt.request.replaces?.number {
            receipt.delivery == nil
                ? Text("N° \(receipt.number), remplace \(replaced)")
                : Text("N° \(receipt.number), remplace \(replaced), \(receipt.listStatus)")
        } else {
            Text("N° \(receipt.number), \(receipt.listStatus)")
        }
    }
}

private extension View {
    func groupSurface() -> some View {
        background(Color.card, in: .rect(cornerRadius: Radius.card))
            .overlay { RoundedRectangle(cornerRadius: Radius.card).stroke(Color.rule) }
    }
}
