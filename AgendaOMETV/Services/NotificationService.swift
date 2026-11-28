import Foundation
import UserNotifications

final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }
}

enum NotificationService {
    static let options: [(label: String, minutes: Int)] = [
        ("None", -1), ("At time of event", 0), ("15 minutes before", 15), ("1 hour before", 60), ("1 day before", 1440)
    ]

    @MainActor
    static func schedule(_ event: Event) {
        let uid = event.uid
        cancel(uid: uid)
        let minutes = event.reminderMinutes
        guard minutes >= 0 else { return }

        let base = event.isAllDay
            ? (Calendar.current.date(bySettingHour: 9, minute: 0, second: 0, of: event.startDate) ?? event.startDate)
            : event.startDate
        let fire = base.addingTimeInterval(-Double(minutes) * 60)
        guard fire > .now else { return }

        let title = event.title
        var body = event.isAllDay ? "Today, all day" : "Starts at \(event.timeText)"
        if !event.friends.isEmpty { body += " · with \(event.sortedFriends.map(\.name).joined(separator: ", "))" }

        Task {
            let center = UNUserNotificationCenter.current()
            let granted = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
            guard granted else { return }
            let content = UNMutableNotificationContent()
            content.title = title
            content.body = body
            content.sound = .default
            let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            try? await center.add(UNNotificationRequest(identifier: uid, content: content, trigger: trigger))
        }
    }

    static func cancel(uid: String) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [uid])
    }
}
