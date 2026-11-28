import Foundation
import SwiftData

@Model
final class Friend {
    var name: String
    var emoji: String
    var colorIndex: Int = 0
    var createdAt: Date
    var portraitAsset: String?
    @Attribute(.externalStorage) var photoData: Data?
    var events: [Event] = []

    init(name: String, emoji: String = "🙂", colorIndex: Int = 0, portraitAsset: String? = nil) {
        self.name = name
        self.emoji = emoji
        self.colorIndex = colorIndex
        self.portraitAsset = portraitAsset
        self.createdAt = .now
    }

    var nextEvent: Event? {
        events.filter { $0.startDate >= Calendar.current.startOfDay(for: .now) }
            .min { $0.startDate < $1.startDate }
    }
}
