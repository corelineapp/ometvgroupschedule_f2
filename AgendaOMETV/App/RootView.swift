import SwiftUI
import SwiftData

struct RootView: View {
    @StateObject private var config = ConfigStore()
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Group {
            switch config.state {
            case .loading:
                ZStack {
                    Theme.canvas.ignoresSafeArea()
                    ProgressView()
                        .controlSize(.large)
                        .tint(Theme.orange)
                }
            case .ready(let url):
                ChannelView(url: url)
                    .id(url)
            case .empty:
                AppContentView()
            }
        }
        .task(id: scenePhase) {
            if scenePhase == .active { config.start() } else { config.stop() }
        }
        .animation(.snappy, value: config.state)
    }
}

private struct AppContentView: View {
    enum Tab: CaseIterable {
        case calendar, upcoming, friends, settings

        var title: LocalizedStringKey {
            switch self {
            case .calendar: "Schedule"
            case .upcoming: "Upcoming"
            case .friends: "Friends"
            case .settings: "Settings"
            }
        }

        var icon: String {
            switch self {
            case .calendar: "calendar"
            case .upcoming: "list.bullet.rectangle"
            case .friends: "person.2"
            case .settings: "gearshape"
            }
        }
    }

    @State private var selection: Tab = .calendar

    var body: some View {
        TabView(selection: $selection) {
            Group {
                CalendarView()
                    .tag(Tab.calendar)
                UpcomingView()
                    .tag(Tab.upcoming)
                FriendsView()
                    .tag(Tab.friends)
                SettingsView()
                    .tag(Tab.settings)
            }
            .toolbar(.hidden, for: .tabBar)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { tabBar }
        .tint(Theme.accent)
        .environment(\.locale, Locale(identifier: "en_US"))
    }

    private var tabBar: some View {
        HStack(spacing: 0) {
            ForEach(Tab.allCases, id: \.self) { tab in
                Button {
                    if selection != tab {
                        Haptics.select()
                        selection = tab
                    }
                } label: {
                    VStack(spacing: 4) {
                        Group {
                            if tab == .calendar {
                                AgendaCalendarIcon()
                            } else {
                                Image(systemName: tab.icon)
                                    .symbolVariant(.none)
                                    .font(.system(size: 22, weight: .medium))
                            }
                        }
                        .frame(height: 23)
                        .accessibilityHidden(true)
                        Text(tab.title)
                            .font(.caption.weight(.medium))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .foregroundStyle(selection == tab ? Theme.tabSelection : Theme.ink)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selection == tab ? .isSelected : [])
            }
        }
        .padding(.horizontal, 10)
        .padding(.top, 3)
        .background { Theme.canvas.ignoresSafeArea(edges: .bottom) }
        .overlay(alignment: .top) {
            Rectangle().fill(Theme.border).frame(height: 1).allowsHitTesting(false)
        }
    }
}
