import SwiftUI

struct AgendaCalendarIcon: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 3)
                .strokeBorder(lineWidth: 1.8)
                .frame(width: 20, height: 17)
                .offset(y: 2)
            Path { path in
                path.move(to: CGPoint(x: 1, y: 10))
                path.addLine(to: CGPoint(x: 19, y: 10))
                for x in [CGFloat(6), CGFloat(14)] {
                    path.move(to: CGPoint(x: x, y: 2))
                    path.addLine(to: CGPoint(x: x, y: 7))
                }
            }
            .stroke(style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
            .frame(width: 20, height: 22)
        }
    }
}

struct AvatarView: View {
    let emoji: String
    let colorIndex: Int
    var size: CGFloat = 40
    var portraitAsset: String?
    var photoData: Data?

    var body: some View {
        Group {
            if let photoData, let image = UIImage(data: photoData) {
                Image(uiImage: image).resizable().scaledToFill()
            } else if let portraitAsset {
                Image(portraitAsset).resizable().scaledToFill()
            } else {
                Text(emoji).font(.system(size: size * 0.5))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Theme.color(colorIndex).opacity(0.2))
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .overlay(Circle().strokeBorder(.white.opacity(0.72), lineWidth: 1))
        .accessibilityHidden(true)
    }
}

struct AvatarStack: View {
    let friends: [Friend]
    var max = 4
    var size: CGFloat = 30

    var body: some View {
        HStack(spacing: -size * 0.3) {
            ForEach(Array(friends.prefix(max).enumerated()), id: \.offset) { _, f in
                AvatarView(emoji: f.emoji, colorIndex: f.colorIndex, size: size, portraitAsset: f.portraitAsset, photoData: f.photoData)
                    .padding(2)
                    .background(Theme.surface, in: Circle())
            }
            if friends.count > max {
                Text("+\(friends.count - max)")
                    .font(.caption2.bold())
                    .frame(width: size, height: size)
                    .background(Color(.tertiarySystemFill), in: Circle())
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(friends.map(\.name).joined(separator: ", "))
    }
}

struct AgendaAddButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "plus")
                .font(.system(size: 20, weight: .medium))
                .frame(width: 38, height: 38)
                .foregroundStyle(.white)
                .background(Theme.signalOrange, in: Circle())
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(title)
    }
}

struct ColorPickerRow: View {
    @Binding var selection: Int

    var body: some View {
        HStack(spacing: 12) {
            ForEach(Theme.palette.indices, id: \.self) { i in
                Button {
                    Haptics.select()
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { selection = i }
                } label: {
                    Circle().fill(Theme.color(i))
                        .frame(width: 28, height: 28)
                        .overlay(Circle().stroke(.white, lineWidth: 3).padding(2).opacity(selection == i ? 1 : 0))
                        .scaleEffect(selection == i ? 1.15 : 1)
                }
                .buttonStyle(PressableStyle())
            }
        }
    }
}
