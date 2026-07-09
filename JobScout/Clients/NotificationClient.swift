import Foundation
import UserNotifications
import ComposableArchitecture

struct NotificationContent: Equatable {
    let title: String
    let body: String
    let url: String
}

func notificationContent(for j: Job) -> NotificationContent {
    NotificationContent(
        title: "\(j.score)% — \(j.company)",
        body: "\(j.title) · \(j.locFlags.joined(separator: ","))",
        url: j.url)
}

struct NotificationClient {
    var requestAuth: @Sendable () async -> Bool
    var notify: @Sendable ([Job]) async -> Void
}
extension NotificationClient: DependencyKey {
    static let liveValue = NotificationClient(
        requestAuth: { (try? await UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound])) ?? false },
        notify: { jobs in
            let center = UNUserNotificationCenter.current()
            for j in jobs.sorted(by: { $0.score > $1.score }).prefix(3) {
                let c = notificationContent(for: j)
                let content = UNMutableNotificationContent()
                content.title = c.title; content.body = c.body; content.sound = .default
                content.userInfo = ["url": c.url]
                let req = UNNotificationRequest(identifier: j.id, content: content, trigger: nil)
                try? await center.add(req)
            }
        })
    static let testValue = NotificationClient(requestAuth: { true }, notify: { _ in })
}
extension DependencyValues {
    var notificationClient: NotificationClient { get { self[NotificationClient.self] } set { self[NotificationClient.self] = newValue } }
}
