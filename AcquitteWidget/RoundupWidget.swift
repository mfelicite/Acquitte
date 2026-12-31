import AcquitteCore
import AcquitteDesign
import SwiftUI
import WidgetKit

/// « 1 loyer sur 2 reçu en janvier », sur l'écran d'accueil.
struct RoundupWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "Roundup", provider: RoundupProvider()) { entry in
            RoundupWidgetView(roundup: entry.roundup)
                .containerBackground(entry.roundup?.isComplete == true ? Color.brightPink : .brightYellow, for: .widget)
        }
        .configurationDisplayName("Loyers du mois")
        .description("Les loyers reçus ce mois-ci.")
        .supportedFamilies([.systemSmall])
    }
}

struct RoundupEntry: TimelineEntry {
    let date: Date
    /// `nil` tant que l'app n'a pas fait le point de ce mois.
    let roundup: RentRoundup?
}

struct RoundupProvider: TimelineProvider {
    private var calendar: Calendar { Calendar(identifier: .gregorian) }

    func placeholder(in context: Context) -> RoundupEntry {
        RoundupEntry(date: .now, roundup: RentRoundup(period: CivilDate(.now, calendar: calendar).period, due: 2, paid: 1))
    }

    func getSnapshot(in context: Context, completion: @escaping (RoundupEntry) -> Void) {
        let current = entry(at: .now)
        // Dans la galerie, un exemple si l'app est encore vide.
        completion(context.isPreview && (current.roundup?.due ?? 0) == 0 ? placeholder(in: context) : current)
    }

    /// Maintenant, puis au 1er du mois prochain.
    func getTimeline(in context: Context, completion: @escaping (Timeline<RoundupEntry>) -> Void) {
        let nextMonth = CivilDate(.now, calendar: calendar).period.next.firstDay.startDate(in: calendar)
        completion(Timeline(entries: [entry(at: .now)] + (nextMonth.map { [entry(at: $0)] } ?? []), policy: .atEnd))
    }

    private func entry(at date: Date) -> RoundupEntry {
        let shared = SharedRoundups.sharedFile.flatMap(SharedRoundups.read)
        return RoundupEntry(date: date, roundup: shared?[CivilDate(date, calendar: calendar).period])
    }
}

struct RoundupWidgetView: View {
    let roundup: RentRoundup?
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let roundup, roundup.due > 0 {
                RentMarks(roundup: roundup).accessibilityHidden(true)
                Spacer(minLength: Spacing.xs)
                Group {
                    Text(verbatim: roundup.headline).font(.title3.bold())
                    Text(verbatim: roundup.detail).font(.subheadline)
                }
                .lineLimit(typeSize.isAccessibilitySize ? 2 : 1)
            } else {
                Image(systemName: "house").font(.title).accessibilityHidden(true)
                Spacer(minLength: Spacing.xs)
                (roundup == nil ? Text("Ouvrez Acquitté pour voir vos loyers") : Text("Aucun loyer ce mois-ci")).font(.headline)
            }
        }
        .foregroundStyle(Color.onBright)
        .minimumScaleFactor(0.7)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// Un rond par loyer, coché quand il est reçu. Au-delà de dix, les mots suffisent.
private struct RentMarks: View {
    let roundup: RentRoundup
    @Environment(\.widgetRenderingMode) private var renderingMode

    private var isLarge: Bool { roundup.due <= 3 }
    private var size: CGFloat { isLarge ? 36 : 20 }

    var body: some View {
        if roundup.due <= 10 {
            let columns = Array(repeating: GridItem(.fixed(size), spacing: isLarge ? Spacing.xs : 6), count: isLarge ? 3 : 5)
            LazyVGrid(columns: columns, alignment: .leading, spacing: 6) {
                ForEach(0..<roundup.due, id: \.self) { index in
                    mark(isPaid: index < roundup.paid).frame(width: size, height: size)
                }
            }
        }
    }

    @ViewBuilder private func mark(isPaid: Bool) -> some View {
        let border: CGFloat = isLarge ? 3 : 2
        if !isPaid {
            Circle().strokeBorder(Color.onBright, lineWidth: border)
        } else if renderingMode == .fullColor {
            Circle().fill(Color.sheet)
                .overlay { Circle().strokeBorder(Color.cobalt, lineWidth: border) }
                .overlay { Image(systemName: "checkmark").font(.system(size: size * 0.42, weight: .bold)).foregroundStyle(Color.cobalt) }
                .rotationEffect(.degrees(-8))
        } else {
            // Écran d'accueil teinté : iOS ne garde qu'une couleur, la coche est découpée dans le rond.
            Image(systemName: "checkmark.circle.fill").resizable().widgetAccentable()
        }
    }
}

#Preview(as: .systemSmall) {
    RoundupWidget()
} timeline: {
    let month = CivilDate(.now, calendar: Calendar(identifier: .gregorian)).period
    RoundupEntry(date: .now, roundup: RentRoundup(period: month, due: 2, paid: 1))
    RoundupEntry(date: .now, roundup: RentRoundup(period: month, due: 2, paid: 2))
    RoundupEntry(date: .now, roundup: RentRoundup(period: month, due: 8, paid: 5))
    RoundupEntry(date: .now, roundup: nil)
}
