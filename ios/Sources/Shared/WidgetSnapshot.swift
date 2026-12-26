import Foundation
#if canImport(WidgetKit)
import WidgetKit
#endif

struct WidgetBalanceSnapshot: Codable, Sendable {
    var scopeTitle: String
    var month: String
    var available: Double
    var income: Double
    var fixed: Double
    var variable: Double
    var commonTotal: Double
    var personalTotal: Double
    var updatedAt: Date
}

enum WidgetSnapshotStore {
    static let appGroupId = "group.es.everfolkstudio.hogaria"
    static let snapshotFileName = "widget_snapshot.json"

    private static var snapshotURL: URL {
        if let containerURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupId) {
            return containerURL.appendingPathComponent(snapshotFileName)
        }
        let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return caches.appendingPathComponent(snapshotFileName)
    }

    static func save(_ snapshot: WidgetBalanceSnapshot) {
        do {
            let data = try JSONEncoder().encode(snapshot)
            try data.write(to: snapshotURL, options: [.atomic])
            #if canImport(WidgetKit)
            WidgetCenter.shared.reloadAllTimelines()
            #endif
        } catch {
            print("Failed to save widget snapshot: \(error)")
        }
    }

    static func load() -> WidgetBalanceSnapshot? {
        guard FileManager.default.fileExists(atPath: snapshotURL.path),
              let data = try? Data(contentsOf: snapshotURL),
              let decoded = try? JSONDecoder().decode(WidgetBalanceSnapshot.self, from: data)
        else { return nil }
        return decoded
    }

    static func formatEUR(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.locale = Locale(identifier: "es_ES")
        formatter.currencyCode = "EUR"
        return formatter.string(from: NSNumber(value: value)) ?? String(format: "%.2f €", value)
    }
}
