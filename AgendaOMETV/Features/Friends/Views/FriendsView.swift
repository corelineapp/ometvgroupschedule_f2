import SwiftUI
import SwiftData

struct FriendsView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Friend.name) private var friends: [Friend]
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var editing: Friend?
    @State private var deleting: Friend?
    @State private var adding = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    HStack {
                        Text("My friends")
                            .font(.largeTitle.bold())
                            .foregroundStyle(Theme.ink)
                            .accessibilityAddTraits(.isHeader)
                        Spacer()
                        AgendaAddButton(title: "Add friend") { Haptics.tap(); adding = true }
                    }

                    if friends.isEmpty {
                        ContentUnavailableView("No friends", systemImage: "person.2",
                                               description: Text("Add friends to invite them to your events."))
                    } else {
                        LazyVGrid(columns: columns, spacing: 22) {
                            ForEach(friends) { friend in
                                NavigationLink {
                                    FriendProfileView(friend: friend)
                                } label: {
                                    FriendAvatarCell(friend: friend)
                                }
                                .buttonStyle(PressableStyle())
                                .contextMenu {
                                    Button("Edit", systemImage: "pencil") { editing = friend }
                                    Button("Delete", systemImage: "trash", role: .destructive) {
                                        deleting = friend
                                    }
                                }
                                .accessibilityAction(named: Text("Edit")) { editing = friend }
                                .accessibilityAction(named: Text("Delete")) { deleting = friend }
                            }
                        }
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                .frame(maxWidth: 900)
                .frame(maxWidth: .infinity)
            }
            .background { Theme.canvas.ignoresSafeArea() }
            .animation(.snappy, value: friends.count)
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $adding) { FriendEditView(friend: nil) }
            .sheet(item: $editing) { FriendEditView(friend: $0) }
            .confirmationDialog("Delete friend?", isPresented: Binding(
                get: { deleting != nil },
                set: { if !$0 { deleting = nil } }
            ), titleVisibility: .visible, presenting: deleting) { friend in
                Button("Delete \(friend.name)", role: .destructive) {
                    Haptics.warning()
                    withAnimation(.snappy) { context.delete(friend) }
                }
            }
        }
    }

    private var columns: [GridItem] {
        typeSize.isAccessibilitySize ? [GridItem(.flexible())] : Array(repeating: GridItem(.flexible(), spacing: 10, alignment: .top), count: 3)
    }
}

private struct FriendAvatarCell: View {
    let friend: Friend
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let accessible = typeSize.isAccessibilitySize
        let layout = accessible ? AnyLayout(HStackLayout(spacing: 16)) : AnyLayout(VStackLayout(spacing: 10))
        layout {
            AvatarView(emoji: friend.emoji, colorIndex: friend.colorIndex, size: accessible ? 72 : 92,
                       portraitAsset: friend.portraitAsset, photoData: friend.photoData)
                .shadow(color: Theme.teal.opacity(0.14), radius: 8, y: 3)
            Text(friend.name)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(accessible ? .leading : .center)
                .lineLimit(accessible ? nil : 2)
                .frame(maxWidth: .infinity, alignment: accessible ? .leading : .center)
        }
        .padding(.vertical, accessible ? 8 : 0)
        .contentShape(Rectangle())
    }
}

private struct FriendPortrait: View {
    let friend: Friend
    var aspectRatio: CGFloat = 0.86

    var body: some View {
        Rectangle()
            .fill(friend.colorIndex == 0 ? Theme.peach : Theme.teal)
            .aspectRatio(aspectRatio, contentMode: .fit)
            .overlay {
                GeometryReader { proxy in
                    let size = proxy.size.width
                    if let data = friend.photoData, let image = UIImage(data: data) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                            .frame(width: size, height: proxy.size.height)
                            .clipped()
                    } else if let asset = friend.portraitAsset {
                        Image(asset)
                            .resizable()
                            .scaledToFill()
                            .frame(width: size, height: proxy.size.height)
                            .clipped()
                    } else {
                        AvatarView(emoji: friend.emoji, colorIndex: friend.colorIndex, size: size * 0.64)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                }
            }
            .accessibilityHidden(true)
    }
}

private struct FriendProfileView: View {
    let friend: Friend
    @State private var editing = false

    private var nextPlans: [Event] {
        let today = Calendar.current.startOfDay(for: .now)
        return friend.events.filter { $0.startDate >= today }.sorted { $0.startDate < $1.startDate }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                FriendPortrait(friend: friend)
                    .frame(maxWidth: 360)
                    .clipShape(RoundedRectangle(cornerRadius: 28))
                    .frame(maxWidth: .infinity)
                Text(friend.name)
                    .font(.system(.largeTitle, design: .serif, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                    .accessibilityAddTraits(.isHeader)
                Text("Upcoming meetups")
                    .font(.headline)
                    .foregroundStyle(Theme.ink)
                    .accessibilityAddTraits(.isHeader)
                if nextPlans.isEmpty {
                    Text("No plans").foregroundStyle(Theme.muted)
                }
                ForEach(nextPlans) { event in
                    NavigationLink {
                        EventDetailView(event: event)
                    } label: {
                        EventCard(event: event)
                    }
                    .buttonStyle(PressableStyle())
                }
            }
            .padding(18)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
        .background { Theme.canvas.ignoresSafeArea() }
        .toolbar(.visible, for: .navigationBar)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Button("Edit") { editing = true }
        }
        .sheet(isPresented: $editing) { FriendEditView(friend: friend) }
    }
}

struct FriendEditView: View {
    let friend: Friend?
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var emoji = "😀"
    @State private var colorIndex = 0
    @State private var loaded = false
    @State private var photoData: Data?
    @State private var showCamera = false

    private static let emojis = ["😀", "😎", "🥳", "🤓", "😇", "🤠", "🦊", "🐱", "🐶", "🐼", "🦁", "🐸",
                                 "🦄", "🌟", "🔥", "🎸", "🎮", "⚽️", "🏀", "📚", "🍕", "☕️", "🌈", "🚀"]
    private let cols = Array(repeating: GridItem(.flexible()), count: 6)

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    AvatarView(emoji: emoji, colorIndex: colorIndex, size: 88,
                               portraitAsset: emoji == friend?.emoji ? friend?.portraitAsset : nil,
                               photoData: photoData)
                        .id(emoji)
                        .transition(.scale.combined(with: .opacity))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .listRowBackground(Color.clear)
                    TextField("Name", text: $name).textInputAutocapitalization(.words)
                }
                Section("Photo") {
                    Button {
                        Haptics.tap()
                        showCamera = true
                    } label: {
                        Label(photoData == nil ? "Take photo" : "Retake photo", systemImage: "camera.fill")
                    }
                    .disabled(!UIImagePickerController.isSourceTypeAvailable(.camera))
                    if !UIImagePickerController.isSourceTypeAvailable(.camera) {
                        Text("The camera isn’t available on this device.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    if photoData != nil {
                        Button("Remove photo", role: .destructive) { withAnimation(.snappy) { photoData = nil } }
                    }
                }
                Section("Emoji") {
                    LazyVGrid(columns: cols, spacing: 10) {
                        ForEach(Self.emojis, id: \.self) { e in
                            Button {
                                Haptics.select()
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.55)) { emoji = e }
                            } label: {
                                Text(e).font(.title2)
                                    .frame(width: 44, height: 44)
                                    .background(emoji == e ? Color.accentColor.opacity(0.2) : .clear, in: Circle())
                            }
                            .buttonStyle(PressableStyle())
                        }
                    }
                }
                Section("Color") { ColorPickerRow(selection: $colorIndex).padding(.vertical, 4) }
            }
            .scrollContentBackground(.hidden)
            .background { Theme.canvas.ignoresSafeArea() }
            .navigationTitle(friend == nil ? "New friend" : "Friend")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save).fontWeight(.semibold)
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .fullScreenCover(isPresented: $showCamera) {
                CameraPicker { photoData = $0 }.ignoresSafeArea()
            }
            .onAppear {
                guard !loaded else { return }
                loaded = true
                if let friend {
                    name = friend.name; emoji = friend.emoji; colorIndex = friend.colorIndex
                    photoData = friend.photoData
                }
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }

    private func save() {
        let n = name.trimmingCharacters(in: .whitespaces)
        if let friend {
            if friend.emoji != emoji { friend.portraitAsset = nil }
            friend.name = n
            friend.emoji = emoji
            friend.colorIndex = colorIndex
            friend.photoData = photoData
        } else {
            let new = Friend(name: n, emoji: emoji, colorIndex: colorIndex)
            new.photoData = photoData
            context.insert(new)
        }
        Haptics.success()
        dismiss()
    }
}
