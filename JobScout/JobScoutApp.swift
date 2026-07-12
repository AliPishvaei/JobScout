import SwiftUI
import AppKit
import ComposableArchitecture
import UserNotifications

@main
struct JobScoutApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate
    static let store = Store(initialState: AppFeature.State()) { AppFeature() }

    var body: some Scene {
        MenuBarExtra {
            MenuBarView(store: Self.store)
        } label: {
            Image("MenuBarIcon")
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .frame(width: 22, height: 22)
        }.menuBarExtraStyle(.window)

        Window("JobScout", id: "main") {
            JobsListView(store: Store(initialState: JobsListFeature.State()) { JobsListFeature() })
        }

        Window("Profile", id: "profile") {
            ProfileView(store: Store(initialState: ProfileFeature.State()) { ProfileFeature() })
        }

        Window("Watchlist", id: "watchlist") {
            WatchlistView(store: Store(initialState: WatchlistFeature.State()) { WatchlistFeature() })
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate, UNUserNotificationCenterDelegate {
    func applicationDidFinishLaunching(_ n: Notification) {
        UNUserNotificationCenter.current().delegate = self
        _ = JobScoutApp.store.send(.task)
    }

    func userNotificationCenter(_ c: UNUserNotificationCenter, didReceive r: UNNotificationResponse) async {
        if let s = r.notification.request.content.userInfo["url"] as? String, let url = URL(string: s) {
            await MainActor.run { NSWorkspace.shared.open(url) }
        }
    }
}
