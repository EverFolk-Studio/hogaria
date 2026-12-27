import CloudKit
import Foundation

actor CloudSyncService {
    static let shared = CloudSyncService()

    private let containerID = "iCloud.es.everfolkstudio.hogaria"
    private let recordID = CKRecord.ID(recordName: "primary_vault")
    private let sharedZone = CKRecordZone(zoneName: "HogariaSharedZone")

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

    // MARK: - iCloud List Sharing (CKShare)

    func prepareShare(for bundle: SharedListBundle) async throws -> (CKShare, CKContainer) {
        guard await isAvailable() else {
            throw CloudSyncError.iCloudNotAvailable
        }

        let db = container.privateCloudDatabase
        _ = try await db.save(sharedZone)

        let recID = CKRecord.ID(recordName: "list_\(bundle.list.id)", zoneID: sharedZone.zoneID)
        let record: CKRecord
        if let existing = try? await db.record(for: recID) {
            record = existing
        } else {
            record = CKRecord(recordType: "HogariaSharedList", recordID: recID)
        }
        record["listJson"] = try JSONEncoder().encode(bundle)
        record["updatedAt"] = bundle.updatedAt

        if let shareRef = record.share,
           let existingShare = try? await db.record(for: shareRef.recordID) as? CKShare {
            _ = try await db.save(record)
            return (existingShare, container)
        }

        let share = CKShare(rootRecord: record)
        share[CKShare.SystemFieldKey.title] = bundle.list.name
        share.publicPermission = .readWrite

        _ = try await db.modifyRecords(saving: [record, share], deleting: [])
        return (share, container)
    }

    func acceptShare(_ metadata: CKShare.Metadata) async -> Bool {
        guard await isAvailable() else { return false }
        do {
            _ = try await container.accept(metadata)
            return true
        } catch {
            return false
        }
    }

    func fetchSharedLists() async -> [SharedListBundle] {
        guard await isAvailable() else { return [] }
        do {
            let db = container.sharedCloudDatabase
            let zones = try await db.allRecordZones()
            var bundles: [SharedListBundle] = []

            for zone in zones {
                let query = CKQuery(recordType: "HogariaSharedList", predicate: NSPredicate(value: true))
                let (matchResults, _) = try await db.records(matching: query, inZoneWith: zone.zoneID)
                for (_, result) in matchResults {
                    if case .success(let record) = result,
                       let data = record["listJson"] as? Data,
                       var decoded = try? JSONDecoder().decode(SharedListBundle.self, from: data) {
                        decoded.ownerZoneName = zone.zoneID.zoneName
                        decoded.list.shareRecordName = record.recordID.recordName
                        bundles.append(decoded)
                    }
                }
            }
            return bundles
        } catch {
            return []
        }
    }

    func pushSharedList(_ bundle: SharedListBundle, isOwnedByCurrentUser: Bool) async {
        guard await isAvailable(),
              let data = try? JSONEncoder().encode(bundle) else { return }

        let db = isOwnedByCurrentUser ? container.privateCloudDatabase : container.sharedCloudDatabase
        let zoneID: CKRecordZone.ID
        if isOwnedByCurrentUser {
            zoneID = sharedZone.zoneID
        } else if let zoneName = bundle.ownerZoneName {
            let zones = (try? await db.allRecordZones()) ?? []
            guard let matched = zones.first(where: { $0.zoneID.zoneName == zoneName }) else { return }
            zoneID = matched.zoneID
        } else {
            return
        }

        let recordName = bundle.list.shareRecordName ?? "list_\(bundle.list.id)"
        let recID = CKRecord.ID(recordName: recordName, zoneID: zoneID)
        do {
            let record = try await db.record(for: recID)
            record["listJson"] = data
            record["updatedAt"] = bundle.updatedAt
            _ = try await db.save(record)
        } catch {
            // Silently ignore if offline or not yet shared
        }
    }

    enum CloudSyncError: LocalizedError {
        case iCloudNotAvailable

        var errorDescription: String? {
            switch self {
            case .iCloudNotAvailable:
                return "Inicia sesión en iCloud en Ajustes del iPhone para compartir listas."
            }
        }
    }
}
