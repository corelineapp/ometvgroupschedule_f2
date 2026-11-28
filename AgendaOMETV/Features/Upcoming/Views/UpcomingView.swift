import SwiftUI
import SwiftData

struct UpcomingView: View {
    @Query(sort: \Event.startDate) private var events: [Event]

    private var groups: [(day: Date, events: [Event])] {
        let start = Calendar.current.startOfDay(for: .now)
        let upcoming = events.filter { $0.startDate >= start }
        let dict = Dictionary(grouping: upcoming) { Calendar.current.startOfDay(for: $0.startDate) }
        return dict.sorted { $0.key < $1.key }.map { ($0.key, $0.value) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 10) {
                    Text("Upcoming")
                        .font(.system(.largeTitle, design: .rounded, weight: .bold))
                        .foregroundStyle(Theme.ink)
                        .accessibilityAddTraits(.isHeader)
                    if groups.isEmpty {
                        ContentUnavailableView("No plans yet", systemImage: "sparkles",
                                               description: Text("Create a meetup in the “Schedule” tab."))
                    } else {
                        ForEach(groups, id: \.day) { group in
                            Text(title(for: group.day))
                                .font(.system(.headline, design: .serif)).foregroundStyle(Theme.ink)
                                .accessibilityAddTraits(.isHeader)
                                .padding(.top, 12).padding(.horizontal, 4)
                            ForEach(group.events) { event in
                                NavigationLink {
                                    EventDetailView(event: event)
                                } label: {
                                    EventCard(event: event)
                                }
                                .buttonStyle(PressableStyle())
                            }
                        }
                    }
                }
                .padding(16)
            }
            .background { Theme.canvas.ignoresSafeArea() }
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private func title(for day: Date) -> String {
        let cal = Calendar.current
        let text = day.formatted(.dateTime.day().month(.wide).weekday(.wide).locale(Locale(identifier: "en_US")))
        if cal.isDateInToday(day) { return "Today · \(text)" }
        if cal.isDateInTomorrow(day) { return "Tomorrow · \(text)" }
        return text
    }
}
