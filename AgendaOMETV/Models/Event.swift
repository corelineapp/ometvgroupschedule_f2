import Foundation
import SwiftData

@Model
final class Event {
    var uid: String = UUID().uuidString
    var title: String
    var startDate: Date
    var isAllDay: Bool
    var location: String
    var note: String
    var colorIndex: Int = 0
    /// За сколько минут напомнить; -1 — без напоминания.
    var reminderMinutes: Int = -1
    @Attribute(.externalStorage) var photoData: Data?
    @Relationship(inverse: \Friend.events)
    var friends: [Friend] = []

    init(title: String, startDate: Date, isAllDay: Bool = false, location: String = "", note: String = "",
         colorIndex: Int = 0, reminderMinutes: Int = -1, friends: [Friend] = []) {
        self.title = title
        self.startDate = startDate
        self.isAllDay = isAllDay
        self.location = location
        self.note = note
        self.colorIndex = colorIndex
        self.reminderMinutes = reminderMinutes
        self.friends = friends
    }

    var sortedFriends: [Friend] { friends.sorted { $0.name < $1.name } }

    var timeText: String {
        isAllDay ? "All day" : startDate.formatted(.dateTime.hour().minute().locale(Locale(identifier: "en_US")))
    }
}

extension ModelContext {
    @MainActor
    func remove(_ event: Event) {
        NotificationService.cancel(uid: event.uid)
        delete(event)
    }
}
