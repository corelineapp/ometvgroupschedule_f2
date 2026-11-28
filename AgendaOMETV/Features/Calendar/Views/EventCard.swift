import SwiftUI

struct EventCard: View {
    let event: Event

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "calendar")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(Theme.ink)
                .frame(width: 40, height: 40)
                .background(Theme.color(event.colorIndex).opacity(0.20), in: RoundedRectangle(cornerRadius: 13))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(event.timeText)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.accent)
                Text(event.title).font(.headline).foregroundStyle(Theme.ink)
                if !event.location.isEmpty {
                    Label(event.location, systemImage: "mappin.and.ellipse")
                        .font(.caption).foregroundStyle(Theme.muted).lineLimit(1)
                }
            }
            Spacer(minLength: 8)
            if let data = event.photoData, let img = UIImage(data: data) {
                Image(uiImage: img).resizable().scaledToFill()
                    .frame(width: 44, height: 44)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
            if !event.friends.isEmpty { AvatarStack(friends: event.sortedFriends, max: 2, size: 28) }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }
}

struct EventDetailView: View {
    let event: Event

    @Environment(\.dismiss) private var dismiss
    @State private var editing = false
    @State private var wasDeleted = false
    @ScaledMetric(relativeTo: .largeTitle) private var dateSize = 114
    @ScaledMetric(relativeTo: .largeTitle) private var titleSize = 33
    @ScaledMetric(relativeTo: .title2) private var participantTitleSize = 23

    private let locale = Locale(identifier: "en_US")

    var body: some View {
        ScrollView {
            if !wasDeleted {
                VStack(spacing: 9) {
                    dateBanner
                    detailContent
                }
                .frame(maxWidth: 600)
                .frame(maxWidth: .infinity)
            }
        }
        .background { Theme.canvas.ignoresSafeArea() }
        .toolbar(.hidden, for: .navigationBar, .tabBar)
        .sheet(isPresented: $editing, onDismiss: {
            if wasDeleted { dismiss() }
        }) {
            EventEditView(event: event, defaultDate: event.startDate) { wasDeleted = true }
        }
    }

    private var detailContent: some View {
        VStack(alignment: .leading, spacing: 17) {
            Text(event.title)
                .font(.system(size: titleSize, weight: .bold))
                .accessibilityAddTraits(.isHeader)

            VStack(alignment: .leading, spacing: 9) {
                detailRow(event.timeText, icon: "clock")
                if !event.location.isEmpty { detailRow(event.location, icon: "mappin.and.ellipse") }
            }

            if !event.friends.isEmpty {
                Rectangle().fill(Theme.signalOrange.opacity(0.32)).frame(height: 1)
                    .accessibilityHidden(true)
                Text("Who's coming")
                    .font(.system(size: participantTitleSize, weight: .bold))
                    .accessibilityAddTraits(.isHeader)
                participants
            }

            Button { editing = true } label: {
                Text("Edit meetup")
                    .font(.title3.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .foregroundStyle(.white)
                    .background(Theme.teal, in: RoundedRectangle(cornerRadius: 16))
            }
            .buttonStyle(PressableStyle())

            if !event.note.isEmpty {
                Text(event.note).font(.body).foregroundStyle(Theme.muted)
            }
            if let data = event.photoData, let photo = UIImage(data: data) {
                Image(uiImage: photo)
                    .resizable().scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                    .accessibilityLabel("Meetup photo")
            }
        }
        .foregroundStyle(Theme.ink)
        .padding(.horizontal, 21)
        .padding(.bottom, 20)
    }

    private var dateBanner: some View {
        VStack(spacing: 5) {
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "chevron.left")
                        .font(.body.weight(.semibold))
                        .frame(width: 38, height: 36)
                        .background(Theme.sageControl, in: RoundedRectangle(cornerRadius: 15))
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressableStyle())
                .accessibilityLabel("Back")
                Spacer()
            }
            .padding(.horizontal, 17)

            VStack(spacing: -4) {
                Text(dateCaption)
                    .font(.headline.weight(.bold))
                    .tracking(2)
                Text(event.startDate.formatted(.dateTime.day().locale(locale)))
                    .font(.system(size: dateSize, weight: .bold, design: .rounded))
                    .overlay(alignment: .topTrailing) {
                        dateRays.offset(x: 27, y: 8)
                    }
            }
            .foregroundStyle(Theme.teal)
            .padding(.top, 8)
            .padding(.bottom, 9)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(event.startDate.formatted(.dateTime.weekday(.wide).day().month(.wide).year().locale(locale)))
        }
        .foregroundStyle(Theme.ink)
        .frame(maxWidth: .infinity)
        .background {
            GeometryReader { proxy in
                let w = proxy.size.width
                let h = proxy.size.height
                Path { path in
                    path.move(to: CGPoint(x: 0, y: h * 0.50))
                    path.addCurve(to: CGPoint(x: w, y: h * 0.02),
                                  control1: CGPoint(x: w * 0.20, y: h * 0.08),
                                  control2: CGPoint(x: w * 0.80, y: h * 0.22))
                    path.addLine(to: CGPoint(x: w, y: h * 0.78))
                    path.addCurve(to: CGPoint(x: w * 0.45, y: h * 0.96),
                                  control1: CGPoint(x: w * 0.83, y: h),
                                  control2: CGPoint(x: w * 0.60, y: h * 1.05))
                    path.addCurve(to: CGPoint(x: 0, y: h * 0.99),
                                  control1: CGPoint(x: w * 0.25, y: h * 0.83),
                                  control2: CGPoint(x: w * 0.12, y: h * 0.82))
                    path.closeSubpath()
                }
                .fill(LinearGradient(colors: [Theme.selectedDay.opacity(0.72), Theme.selectedDay],
                                     startPoint: .bottomLeading, endPoint: .topTrailing))
            }
            .accessibilityHidden(true)
        }
    }

    private var dateCaption: String {
        let date = event.startDate
        let weekday = date.formatted(.dateTime.weekday(.abbreviated).locale(locale))
        let month = date.formatted(.dateTime.month(.abbreviated).locale(locale))
        return "\(weekday) · \(month)".replacingOccurrences(of: ".", with: "").uppercased()
    }

    private var dateRays: some View {
        Path { path in
            path.move(to: CGPoint(x: 4, y: 14))
            path.addLine(to: CGPoint(x: 10, y: 3))
            path.move(to: CGPoint(x: 13, y: 21))
            path.addLine(to: CGPoint(x: 25, y: 14))
            path.move(to: CGPoint(x: 15, y: 29))
            path.addLine(to: CGPoint(x: 29, y: 31))
        }
        .stroke(Theme.signalOrange, style: StrokeStyle(lineWidth: 4, lineCap: .round))
        .frame(width: 32, height: 34)
        .accessibilityHidden(true)
    }

    private func detailRow(_ text: String, icon: String) -> some View {
        HStack(spacing: 15) {
            Image(systemName: icon)
                .font(.system(size: 19, weight: .medium))
                .frame(width: 44, height: 35)
                .background(Theme.sageControl, in: RoundedRectangle(cornerRadius: 12))
                .accessibilityHidden(true)
            Text(text).font(.title3.weight(.medium))
        }
    }

    private var participants: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 128), spacing: 12)], spacing: 14) {
            ForEach(event.sortedFriends) { friend in
                VStack(spacing: 6) {
                    if let asset = friend.portraitAsset {
                        Image(asset).resizable().scaledToFill()
                            .frame(width: 112, height: 112)
                            .scaleEffect(1.42)
                            .frame(width: 112, height: 112)
                            .clipShape(RoundedRectangle(cornerRadius: 19))
                            .accessibilityHidden(true)
                    } else {
                        AvatarView(emoji: friend.emoji, colorIndex: friend.colorIndex, size: 112, photoData: friend.photoData)
                    }
                    Text(friend.name).font(.body.weight(.medium))
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }
}
