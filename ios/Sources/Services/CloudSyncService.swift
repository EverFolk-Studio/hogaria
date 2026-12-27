import CloudKit
import Foundation

actor CloudSyncService {
    static let shared = CloudSyncService()

    private let containerID = "iCloud.es.everfolkstudio.hogaria"
    private let recordID = CKRecord.ID(recordName: "primary_vault")

    private var container: CKContainer {
        CKContainer(identifier: containerID)
    }

    func isAvailable() async -> Bool {
        guard ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil,
              FileManager.default.ubiquityIdentityToken != nil else {
            return false
        }
        do {
            let status = try await container.accountStatus()
            return status == .available
        } catch {
            return false
        }
    }

    func pushVault(_ data: LocalHogariaData) async -> String {
        guard await isAvailable() else {
            return "Sin cuenta iCloud"
        }
        guard let payloadData = try? JSONEncoder().encode(data) else {
            return "Error al codificar datos"
        }

        let db = container.privateCloudDatabase
        let record: CKRecord
        if let existing = try? await db.record(for: recordID) {
            record = existing
        } else {
            record = CKRecord(recordType: "HogariaVault", recordID: recordID)
        }
        record["payload"] = payloadData
        record["updatedAt"] = data.updatedAt

        do {
            _ = try await db.save(record)
            return "Sincronizado"
        } catch {
            return "Error iCloud: \(error.localizedDescription)"
        }
    }

    func pullIfNewer(than localDate: Date) async -> LocalHogariaData? {
        guard await isAvailable() else { return nil }
        do {
            let record = try await container.privateCloudDatabase.record(for: recordID)
            guard let payloadData = record["payload"] as? Data,
                  let decoded = try? JSONDecoder().decode(LocalHogariaData.self, from: payloadData),
                  decoded.updatedAt > localDate else {
                return nil
            }
            return decoded
        } catch {
            return nil
        }
    }
}
