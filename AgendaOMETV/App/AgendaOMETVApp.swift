import SwiftUI
import SwiftData
import UserNotifications

@main
struct AgendaOMETVApp: App {
    private static let notificationDelegate = NotificationDelegate()

    init() {
        UNUserNotificationCenter.current().delegate = Self.notificationDelegate
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(for: [Event.self, Friend.self])
    }
}
