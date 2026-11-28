import SwiftUI

@MainActor
final class CalendarViewModel: ObservableObject {
    @Published var selectedDate = Date.now

    let calendar: Calendar = {
        var calendar = Calendar.current
        calendar.locale = Locale(identifier: "en_US")
        calendar.firstWeekday = 2
        return calendar
    }()

    var week: [Date] {
        guard let start = calendar.dateInterval(of: .weekOfYear, for: selectedDate)?.start else { return [] }
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }
    }

    var monthTitle: String {
        let month = selectedDate.formatted(.dateTime.month(.wide).locale(Locale(identifier: "en_US")))
        return "\(month.capitalized) \(calendar.component(.year, from: selectedDate))"
    }

    var dayTitle: String {
        let locale = Locale(identifier: "en_US")
        let date = selectedDate.formatted(.dateTime.day().month(.wide).locale(locale))
        if calendar.isDateInToday(selectedDate) { return "Today, \(date)" }
        if calendar.isDateInTomorrow(selectedDate) { return "Tomorrow, \(date)" }
        let title = selectedDate.formatted(.dateTime.weekday(.wide).day().month(.wide).locale(locale))
        return title.prefix(1).uppercased() + title.dropFirst()
    }

    func select(_ date: Date) {
        Haptics.select()
        withAnimation(.snappy) { selectedDate = date }
    }

    func shiftWeek(by amount: Int) {
        if let date = calendar.date(byAdding: .weekOfYear, value: amount, to: selectedDate) {
            select(date)
        }
    }
}
