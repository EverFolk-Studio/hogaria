import Foundation

actor CloudSyncService {
    static let shared = CloudSyncService()

    private let payloadKey = "hogaria_vault_payload"
    private let updatedAtKey = "hogaria_vault_updated_at"

    func isAvailable() async -> Bool {
        guard ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil,
              FileManager.default.ubiquityIdentityToken != nil else {
            return false
        }
        return true
    }

    func pushVault(_ data: LocalHogariaData) async -> String {
        guard await isAvailable() else {
            return "Sin cuenta iCloud"
        }
        guard let payloadData = try? JSONEncoder().encode(data) else {
            return "Error al codificar datos"
        }

        let kvs = NSUbiquitousKeyValueStore.default
        kvs.set(payloadData, forKey: payloadKey)
        kvs.set(data.updatedAt.timeIntervalSince1970, forKey: updatedAtKey)
        let ok = kvs.synchronize()
        return ok ? "Sincronizado" : "Pendiente de iCloud"
    }

    func pullIfNewer(than localDate: Date) async -> LocalHogariaData? {
        guard await isAvailable() else { return nil }
        let kvs = NSUbiquitousKeyValueStore.default
        kvs.synchronize()

        guard let payloadData = kvs.data(forKey: payloadKey),
              let decoded = try? JSONDecoder().decode(LocalHogariaData.self, from: payloadData),
              decoded.updatedAt > localDate else {
            return nil
        }
        return decoded
    }
}
