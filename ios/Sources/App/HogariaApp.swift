import CloudKit
import SwiftUI
import UIKit

extension Notification.Name {
    static let hogariaDidAcceptCloudKitShare = Notification.Name("HogariaDidAcceptCloudKitShare")
}

@MainActor
final class HogariaSceneDelegate: NSObject, UIWindowSceneDelegate {
    func windowScene(
        _ windowScene: UIWindowScene,
        userDidAcceptCloudKitShareWith cloudKitShareMetadata: CKShare.Metadata
    ) {
        Task {
            let accepted = await CloudSyncService.shared.acceptShare(cloudKitShareMetadata)
            if accepted {
                NotificationCenter.default.post(name: .hogariaDidAcceptCloudKitShare, object: nil)
            }
        }
    }
}

@MainActor
final class HogariaAppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        let config = UISceneConfiguration(name: nil, sessionRole: connectingSceneSession.role)
        config.delegateClass = HogariaSceneDelegate.self
        return config
    }
}

@main
struct HogariaApp: App {
    @UIApplicationDelegateAdaptor(HogariaAppDelegate.self) private var appDelegate
    @State private var store = HouseStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(store)
        }
    }
}
