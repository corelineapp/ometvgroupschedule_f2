import SwiftUI
import SwiftData

struct EventEditView: View {
    let event: Event?
    let defaultDate: Date
    var onDelete: (() -> Void)? = nil

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Friend.name) private var allFriends: [Friend]

    @State private var title = ""
    @State private var date = Date.now
    @State private var isAllDay = false
    @State private var location = ""
    @State private var note = ""
    @State private var colorIndex = 0
    @State private var reminder = 15
    @State private var invited: Set<PersistentIdentifier> = []
    @State private var loaded = false
    @State private var photoData: Data?
    @State private var showCamera = false
    @State private var confirmDelete = false
    @FocusState private var titleFocused: Bool

    private var canSave: Bool { !title.trimmingCharacters(in: .whitespaces).isEmpty }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Event name", text: $title)
                        .font(.title3.weight(.semibold))
                        .focused($titleFocused)
                    ColorPickerRow(selection: $colorIndex).padding(.vertical, 4)
                }
                Section {
                    Toggle("All day", isOn: $isAllDay.animation(.snappy))
                    DatePicker("When", selection: $date,
                               displayedComponents: isAllDay ? .date : [.date, .hourAndMinute])
                    Picker("Remind me", selection: $reminder) {
                        ForEach(NotificationService.options, id: \.minutes) { Text($0.label).tag($0.minutes) }
                    }
                    HStack {
                        Image(systemName: "mappin.and.ellipse").foregroundStyle(.secondary)
                        TextField("Location", text: $location)
                    }
                }
                Section("Who's going") {
                    friendsPicker
                }
                .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))
                Section("Notes") {
                    TextField("Details", text: $note, axis: .vertical).lineLimit(2...6)
                }
                Section("Photo") { photoSection }
                if event != nil {
                    Section {
                        Button("Delete event", role: .destructive) { confirmDelete = true }
                            .frame(maxWidth: .infinity)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background { Theme.canvas.ignoresSafeArea() }
            .navigationTitle(event == nil ? "New event" : "Event")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save).fontWeight(.semibold).disabled(!canSave)
                }
            }
            .confirmationDialog("Delete event?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Delete", role: .destructive) {
                    if let event {
                        onDelete?()
                        context.remove(event)
                    }
                    Haptics.warning()
                    dismiss()
                }
            }
            .onAppear(perform: load)
            .fullScreenCover(isPresented: $showCamera) {
                CameraPicker { photoData = $0 }.ignoresSafeArea()
            }
        }
        .presentationDragIndicator(.visible)
    }

    @ViewBuilder
    private var photoSection: some View {
        if let photoData, let img = UIImage(data: photoData) {
            Image(uiImage: img).resizable().scaledToFill()
                .frame(height: 170).frame(maxWidth: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                .transition(.scale.combined(with: .opacity))
        }
        Button {
            Haptics.tap()
            showCamera = true
        } label: {
            Label(photoData == nil ? "Take photo" : "Retake photo", systemImage: "camera.fill")
        }
        .disabled(!UIImagePickerController.isSourceTypeAvailable(.camera))
        if !UIImagePickerController.isSourceTypeAvailable(.camera) {
            Text("Camera unavailable on this device").font(.footnote).foregroundStyle(.secondary)
        }
        if photoData != nil {
            Button("Remove photo", role: .destructive) { withAnimation(.snappy) { photoData = nil } }
        }
    }

    @ViewBuilder
    private var friendsPicker: some View {
        if allFriends.isEmpty {
            Text("Add friends in the “Friends” tab")
                .foregroundStyle(.secondary).padding(.horizontal, 16)
        } else {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(allFriends) { friend in
                        let on = invited.contains(friend.persistentModelID)
                        Button {
                            Haptics.select()
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.65)) {
                                if on { invited.remove(friend.persistentModelID) } else { invited.insert(friend.persistentModelID) }
                            }
                        } label: {
                            HStack(spacing: 6) {
                                AvatarView(emoji: friend.emoji, colorIndex: friend.colorIndex, size: 28, portraitAsset: friend.portraitAsset, photoData: friend.photoData)
                                Text(friend.name).font(.subheadline.weight(.medium)).foregroundStyle(.primary)
                                if on { Image(systemName: "checkmark").font(.caption.bold()).foregroundStyle(Theme.color(friend.colorIndex)) }
                            }
                            .padding(.leading, 6).padding(.trailing, 12).padding(.vertical, 6)
                            .background(on ? Theme.color(friend.colorIndex).opacity(0.18) : Color(.tertiarySystemFill), in: Capsule())
                            .overlay(Capsule().stroke(on ? Theme.color(friend.colorIndex) : .clear, lineWidth: 1.5))
                            .scaleEffect(on ? 1.04 : 1)
                        }
                        .buttonStyle(PressableStyle())
                    }
                }
                .padding(.horizontal, 16)
            }
        }
    }

    private func load() {
        guard !loaded else { return }
        loaded = true
        if let event {
            title = event.title; date = event.startDate; isAllDay = event.isAllDay
            location = event.location; note = event.note
            colorIndex = event.colorIndex; reminder = event.reminderMinutes
            invited = Set(event.friends.map(\.persistentModelID))
            photoData = event.photoData
        } else {
            date = Calendar.current.date(bySettingHour: 19, minute: 0, second: 0, of: defaultDate) ?? defaultDate
            titleFocused = true
        }
    }

    private func save() {
        let friends = allFriends.filter { invited.contains($0.persistentModelID) }
        let name = title.trimmingCharacters(in: .whitespaces)
        let target: Event
        if let event {
            event.title = name; event.startDate = date; event.isAllDay = isAllDay
            event.location = location; event.note = note
            event.colorIndex = colorIndex; event.reminderMinutes = reminder; event.friends = friends
            event.photoData = photoData
            target = event
        } else {
            target = Event(title: name, startDate: date, isAllDay: isAllDay, location: location, note: note,
                           colorIndex: colorIndex, reminderMinutes: reminder, friends: friends)
            target.photoData = photoData
            context.insert(target)
        }
        NotificationService.schedule(target)
        Haptics.success()
        dismiss()
    }
}
