import CloudKit
import SwiftUI
import UIKit

struct ShareSheetItem: Identifiable {
    let id = UUID()
    let share: CKShare
    let container: CKContainer
}

struct CloudSharingSheet: UIViewControllerRepresentable {
    let share: CKShare
    let container: CKContainer
    @Environment(\.dismiss) private var dismiss

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIViewController(context: Context) -> UICloudSharingController {
        let controller = UICloudSharingController(share: share, container: container)
        controller.delegate = context.coordinator
        controller.availablePermissions = [.allowReadWrite, .allowPrivate]
        return controller
    }

    func updateUIViewController(_ uiViewController: UICloudSharingController, context: Context) {}

    @MainActor
    final class Coordinator: NSObject, UICloudSharingControllerDelegate {
        let parent: CloudSharingSheet

        init(parent: CloudSharingSheet) {
            self.parent = parent
        }

        func itemTitle(for csc: UICloudSharingController) -> String? {
            (parent.share[CKShare.SystemFieldKey.title] as? String) ?? "Lista de Hogaria"
        }

        func cloudSharingController(_ csc: UICloudSharingController, failedToSaveShareWithError error: Error) {
            parent.dismiss()
        }

        func cloudSharingControllerDidSaveShare(_ csc: UICloudSharingController) {
            parent.dismiss()
        }

        func cloudSharingControllerDidStopSharing(_ csc: UICloudSharingController) {
            parent.dismiss()
        }
    }
}
