import SwiftUI
import WidgetKit

struct HogariaEntry: TimelineEntry {
    let date: Date
    let scopeTitle: String
    let month: String
    let available: Double
    let income: Double
    let fixed: Double
    let variable: Double
    let commonTotal: Double
    let personalTotal: Double
}

struct HogariaProvider: TimelineProvider {
    private static func currentMonthString() -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM"
        return f.string(from: Date())
    }

    func placeholder(in context: Context) -> HogariaEntry {
        HogariaEntry(
            date: Date(),
            scopeTitle: "Casa",
            month: Self.currentMonthString(),
            available: 2585.90,
            income: 4280.00,
            fixed: 1353.60,
            variable: 340.50,
            commonTotal: 1510.10,
            personalTotal: 184.00
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (HogariaEntry) -> Void) {
        completion(loadEntry(fallbackContext: context))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<HogariaEntry>) -> Void) {
        let entry = loadEntry(fallbackContext: context)
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date().addingTimeInterval(1800)
        completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
    }

    private func loadEntry(fallbackContext: Context) -> HogariaEntry {
        guard let stored = WidgetSnapshotStore.load() else {
            return placeholder(in: fallbackContext)
        }
        return HogariaEntry(
            date: stored.updatedAt,
            scopeTitle: stored.scopeTitle,
            month: stored.month,
            available: stored.available,
            income: stored.income,
            fixed: stored.fixed,
            variable: stored.variable,
            commonTotal: stored.commonTotal,
            personalTotal: stored.personalTotal
        )
    }
}

struct HogariaWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    var entry: HogariaProvider.Entry

    var body: some View {
        Group {
            switch family {
            case .accessoryRectangular:
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(entry.scopeTitle) · \(entry.month)")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Text(WidgetSnapshotStore.formatEUR(entry.available))
                        .font(.headline.weight(.bold))
                        .monospacedDigit()
                    Text("Común \(WidgetSnapshotStore.formatEUR(entry.commonTotal)) · Pers. \(WidgetSnapshotStore.formatEUR(entry.personalTotal))")
                        .font(.caption2)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .containerBackground(.fill.tertiary, for: .widget)

            case .systemSmall:
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Label(entry.scopeTitle, systemImage: "house.fill")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.blue)
                        Spacer()
                    }
                    Spacer()
                    Text("Disponible")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Text(WidgetSnapshotStore.formatEUR(entry.available))
                        .font(.title3.weight(.bold))
                        .monospacedDigit()
                        .minimumScaleFactor(0.75)
                    HStack(spacing: 6) {
                        Text("C: \(WidgetSnapshotStore.formatEUR(entry.commonTotal))")
                            .foregroundStyle(.blue)
                        Text("P: \(WidgetSnapshotStore.formatEUR(entry.personalTotal))")
                            .foregroundStyle(.orange)
                    }
                    .font(.caption2.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .containerBackground(.fill.tertiary, for: .widget)

            default:
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Label("\(entry.scopeTitle) · \(entry.month)", systemImage: "house.fill")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.blue)
                        Spacer()
                        Text("Disponible")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }

                    Text(WidgetSnapshotStore.formatEUR(entry.available))
                        .font(.title2.weight(.bold))
                        .monospacedDigit()

                    HStack(spacing: 12) {
                        StatMini(title: "Ingresos", value: entry.income, color: .primary)
                        StatMini(title: "Fijos", value: entry.fixed, color: .primary)
                        StatMini(title: "Compras", value: entry.variable, color: .primary)
                    }

                    Divider()

                    HStack {
                        Text("Comunes: \(WidgetSnapshotStore.formatEUR(entry.commonTotal))")
                            .foregroundStyle(.blue)
                        Spacer()
                        Text("Personales: \(WidgetSnapshotStore.formatEUR(entry.personalTotal))")
                            .foregroundStyle(.orange)
                    }
                    .font(.caption2.weight(.semibold))
                    .monospacedDigit()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .containerBackground(.fill.tertiary, for: .widget)
            }
        }
        .fontDesign(.rounded)
    }
}

private struct StatMini: View {
    let title: String
    let value: Double
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(WidgetSnapshotStore.formatEUR(value))
                .font(.caption.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(color)
        }
    }
}

@main
struct HogariaWidgetBundle: WidgetBundle {
    var body: some Widget {
        HogariaWidget()
    }
}

struct HogariaWidget: Widget {
    let kind = "es.everfolkstudio.hogaria.widget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: HogariaProvider()) { entry in
            HogariaWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Hogaria")
        .description("Consulta tu saldo disponible, gastos comunes y personales.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular])
    }
}
