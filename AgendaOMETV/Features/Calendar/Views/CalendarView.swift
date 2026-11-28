import SwiftUI
import SwiftData

struct CalendarView: View {
    @Query(sort: \Event.startDate) private var events: [Event]
    @Environment(\.dynamicTypeSize) private var typeSize
    @StateObject private var vm = CalendarViewModel()
    @State private var creating = false
    @State private var choosingDate = false
    @State private var dateChoice = Date.now
    @ScaledMetric(relativeTo: .title3) private var timelineTimeWidth = 92
    @ScaledMetric(relativeTo: .body) private var eventTitleSize = 16
    @ScaledMetric(relativeTo: .largeTitle) private var headingSize = 37
    @ScaledMetric(relativeTo: .title2) private var sectionSize = 23

    private let locale = Locale(identifier: "en_US")

    private var eventsByDay: [Date: [Event]] {
        Dictionary(grouping: events) { vm.calendar.startOfDay(for: $0.startDate) }
    }

    var body: some View {
        let byDay = eventsByDay
        let selectedDay = vm.calendar.startOfDay(for: vm.selectedDate)
        let dayEvents = byDay[selectedDay, default: []]
        let remainingWeekend = vm.week.suffix(2).filter { $0 > selectedDay }
        let weekendDays = remainingWeekend.isEmpty
            ? vm.week.suffix(2).compactMap { vm.calendar.date(byAdding: .weekOfYear, value: 1, to: $0) }
            : remainingWeekend
        let weekendEvents = weekendDays.flatMap { byDay[$0, default: []] }
        let futurePlans = events.lazy.filter { event in
            let day = vm.calendar.startOfDay(for: event.startDate)
            return day > selectedDay && day >= vm.calendar.startOfDay(for: .now) && !weekendDays.contains(day)
        }.prefix(3)

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 25) {
                    VStack(spacing: 6) {
                        HStack {
                            Text("Schedule")
                                .font(.system(size: headingSize, weight: .bold))
                                .accessibilityAddTraits(.isHeader)
                            Spacer()
                            AgendaAddButton(title: "New meetup") { Haptics.tap(); creating = true }
                        }
                        weekPicker(byDay)
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        sectionTitle(vm.dayTitle)
                        if dayEvents.isEmpty {
                            Button { creating = true } label: {
                                Label("Plan a meetup", systemImage: "calendar.badge.plus")
                                    .font(.subheadline.weight(.semibold))
                                    .frame(maxWidth: .infinity, minHeight: 52)
                                    .foregroundStyle(Theme.accent)
                                    .card()
                            }
                            .buttonStyle(PressableStyle())
                        } else {
                            VStack(spacing: 9) {
                                ForEach(dayEvents) { event in
                                    eventLink(event) { timelineRow(event) }
                                }
                            }
                            .background(alignment: .leading) {
                                if dayEvents.count > 1 {
                                    Rectangle().fill(Theme.orange.opacity(0.35))
                                        .frame(width: 1)
                                        .padding(.vertical, 29)
                                        .padding(.leading, timelineTimeWidth + 12)
                                        .accessibilityHidden(true)
                                }
                            }
                        }
                    }

                    if !weekendDays.isEmpty || !futurePlans.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            if !weekendDays.isEmpty {
                                sectionTitle(remainingWeekend.isEmpty ? "Next weekend" : "This weekend")
                            }
                            if !weekendDays.isEmpty && weekendEvents.isEmpty {
                                Text("No meetups scheduled.")
                                    .font(.subheadline)
                                    .foregroundStyle(Theme.muted)
                            }
                            ForEach(weekendEvents) { event in
                                eventLink(event) { datedRow(event, showWeekday: true) }
                            }
                            ForEach(Array(futurePlans)) { event in
                                eventLink(event) { datedRow(event, showWeekday: false) }
                            }
                        }
                    }
                }
                .foregroundStyle(Theme.ink)
                .padding(.horizontal, 20)
                .padding(.top, 4)
                .padding(.bottom, 20)
                .frame(maxWidth: 640)
                .frame(maxWidth: .infinity)
            }
            .background { Theme.canvas.ignoresSafeArea() }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $creating) { EventEditView(event: nil, defaultDate: vm.selectedDate) }
            .sheet(isPresented: $choosingDate) { datePicker }
        }
    }

    private func weekPicker(_ byDay: [Date: [Event]]) -> some View {
        VStack(spacing: 4) {
            HStack {
                weekArrow("chevron.left", label: "Previous week", by: -1)
                Spacer(minLength: 0)
                Button {
                    dateChoice = vm.selectedDate
                    choosingDate = true
                } label: {
                    Label(vm.monthTitle, systemImage: "chevron.down")
                        .labelStyle(MonthPickerLabelStyle())
                        .font(.body.weight(.semibold))
                        .padding(.horizontal, 6)
                        .frame(minHeight: 44)
                }
                .buttonStyle(.plain)
                .accessibilityHint("Opens the monthly calendar")
                Spacer(minLength: 0)
                weekArrow("chevron.right", label: "Next week", by: 1)
            }
            HStack(spacing: 0) {
                ForEach(vm.week, id: \.self) { day in
                    let selected = vm.calendar.isDate(day, inSameDayAs: vm.selectedDate)
                    let hasEvents = byDay[day]?.isEmpty == false
                    Button { vm.select(day) } label: {
                        VStack(spacing: 4) {
                            Text(day.formatted(.dateTime.weekday(.abbreviated).locale(locale))
                                .replacingOccurrences(of: ".", with: "").uppercased())
                                .font(.caption.weight(.semibold))
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                            Text(day.formatted(.dateTime.day()))
                                .font(.title3.weight(.semibold))
                            Circle()
                                .fill(hasEvents ? (selected ? Theme.signalOrange : Theme.sageDot) : .clear)
                                .frame(width: 7, height: 7)
                        }
                        .padding(.vertical, 10)
                        .frame(maxWidth: .infinity, minHeight: 71)
                        .foregroundStyle(selected ? Theme.selectedDayInk : Theme.ink)
                        .background(selected ? Theme.selectedDay : .clear, in: RoundedRectangle(cornerRadius: 18))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(day.formatted(.dateTime.weekday(.wide).day().month(.wide).locale(locale)))
                    .accessibilityValue(hasEvents ? "Has meetups" : "No meetups")
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
        }
    }

    private func weekArrow(_ icon: String, label: String, by amount: Int) -> some View {
        Button { vm.shiftWeek(by: amount) } label: {
            Image(systemName: icon)
                .font(.subheadline.weight(.semibold))
                .frame(width: 39, height: 34)
                .background(Theme.sageControl, in: RoundedRectangle(cornerRadius: 13))
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(label)
    }

    private var datePicker: some View {
        NavigationStack {
            ScrollView {
                DatePicker("Date", selection: $dateChoice, displayedComponents: .date)
                    .datePickerStyle(.graphical)
                    .environment(\.calendar, vm.calendar)
                    .padding()
            }
            .background { Theme.canvas.ignoresSafeArea() }
            .navigationTitle("Choose date")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Today") { vm.select(.now); choosingDate = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("OK") { vm.select(dateChoice); choosingDate = false }
                }
            }
        }
        .presentationDragIndicator(.visible)
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.system(size: sectionSize, weight: .bold))
            .accessibilityAddTraits(.isHeader)
    }

    private func eventLink<Content: View>(_ event: Event, @ViewBuilder label: () -> Content) -> some View {
        NavigationLink {
            EventDetailView(event: event)
        } label: {
            label()
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
    }

    private func timelineRow(_ event: Event) -> some View {
        HStack(spacing: 7) {
            Text(event.timeText)
                .font(.title3.weight(.bold))
                .monospacedDigit()
                .lineLimit(event.isAllDay ? 2 : 1)
                .minimumScaleFactor(0.8)
                .frame(width: timelineTimeWidth, alignment: .leading)
            Circle().fill(event.colorIndex == 0 ? Theme.signalOrange : Theme.sageDot).frame(width: 11, height: 11)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(event.title)
                    .font(.system(size: eventTitleSize, weight: .semibold))
                    .lineLimit(typeSize.isAccessibilitySize ? nil : 1)
                    .minimumScaleFactor(0.82)
                if !event.location.isEmpty {
                    Label(event.location, systemImage: "mappin")
                        .font(.subheadline).foregroundStyle(Theme.ink)
                }
            }
            .layoutPriority(1)
            Spacer(minLength: 0)
            participants(event)
        }
        .padding(.vertical, 4)
        .frame(minHeight: 57)
    }

    private func datedRow(_ event: Event, showWeekday: Bool) -> some View {
        let day = event.startDate.formatted(.dateTime.day().locale(locale))
        let dateStyle: Date.FormatStyle = showWeekday ? .dateTime.weekday(.abbreviated) : .dateTime.month(.abbreviated)
        let dateLabel = event.startDate.formatted(dateStyle.locale(locale))
            .replacingOccurrences(of: ".", with: "").uppercased()
        return HStack(spacing: 10) {
            if showWeekday {
                Text(day)
                    .font(.system(.title, design: .rounded, weight: .bold))
                    .foregroundStyle(Theme.weekendDate)
                    .monospacedDigit()
                VStack(alignment: .leading, spacing: 3) {
                    Text(dateLabel).font(.subheadline.weight(.bold))
                    Text(event.timeText).font(.subheadline)
                }
            } else {
                Text("\(dateLabel.capitalized) \(day)")
                    .font(.title3.weight(.bold))
            }
            Rectangle().fill(Theme.signalOrange.opacity(0.34))
                .frame(width: 1, height: 29)
                .accessibilityHidden(true)
            Text(event.title).font(.system(size: eventTitleSize, weight: .semibold))
            Spacer(minLength: 0)
            participants(event, size: 42)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(minHeight: 62)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.sage, in: RoundedRectangle(cornerRadius: 22))
        .accessibilityElement(children: .combine)
        .accessibilityHint(showWeekday ? "" : event.timeText)
    }

    @ViewBuilder
    private func participants(_ event: Event, size: CGFloat = 44) -> some View {
        if !event.friends.isEmpty {
            HStack(spacing: 4) {
                ForEach(event.sortedFriends.prefix(2)) { friend in
                    AvatarView(emoji: friend.emoji, colorIndex: friend.colorIndex, size: size,
                               portraitAsset: friend.portraitAsset, photoData: friend.photoData)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(event.sortedFriends.map(\.name).joined(separator: ", "))
        }
    }
}

private struct MonthPickerLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 5) {
            configuration.title
            configuration.icon.font(.caption2.weight(.bold))
        }
    }
}
