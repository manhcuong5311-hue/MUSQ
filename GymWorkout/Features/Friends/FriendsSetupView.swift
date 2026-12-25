//
//  FriendsSetupView.swift
//  GymWorkout
//
//  The Friends profile (2026-11-28): a name, an emoji and what friends may
//  see. Shown once after Sign in with Apple, and again from the header's
//  edit button. Apple Health is never shared.
//
//  2026-12-05: an optional profile photo (FriendsAvatars.swift), from the
//  avatar at the top or the Profile photo section. In the first setup it's
//  sent once the profile exists (the screen has gone by then: the Friends
//  tab shows it on its way, and says so if it fails); when editing, it's
//  sent as soon as it's picked, and removed after a confirmation. Every
//  photo is checked by OpenAI moderation before friends see it.
//
//  2026-12-07: black and white (the owner's pick "A · Threads đơn sắc"):
//  an outlined name field, flat rows with hairlines and outlined icons,
//  the picked emoji in an ink outline, ink switches.
//

import SwiftUI
import UIKit

struct FriendsSetupView: View {
    /// True when editing an existing profile (offers a new code and Cancel).
    var editing = false
    var onDone: () -> Void = {}

    private var service: FriendsService { .shared }
    private var avatars: FriendsAvatarService { .shared }
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var emoji = ""
    @State private var share = FriendShare()
    @State private var regenerate = false
    @State private var isSaving = false
    @State private var error: String?
    @State private var loaded = false
    @FocusState private var nameFocused: Bool
    /// The first setup's photo, sent once the profile exists.
    @State private var draft: FriendsAvatarDraft?
    @State private var avatarSource: FriendsPhotoSource?
    /// A picked photo is being cropped and shrunk.
    @State private var preparing = false
    @State private var photoError: String?
    @State private var confirmRemovePhoto = false

    private var trimmed: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var canSave: Bool {
        (1...FriendsCatalog.nameLimit).contains(trimmed.count) && !emoji.isEmpty && !isSaving && !photoBusy
    }

    /// A photo is being prepared, sent or removed: the photo controls, Save
    /// and Cancel wait for it (a profile save at the same time could answer
    /// with the photo before).
    private var photoBusy: Bool { preparing || avatars.isSaving }

    /// The member has a photo here: the one picked (first setup), the one
    /// on its way, or theirs.
    private var hasPhoto: Bool {
        draft != nil || avatars.pendingMine != nil || (editing && avatars.myPath != nil)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                if !editing {
                    Text("Your friend profile")
                        .font(.ui(30, .bold))
                        .tracking(-0.6)
                        .foregroundStyle(FriendsInk.fg)
                        .padding(.top, 8)
                }

                HStack(spacing: 14) {
                    photoMenu { avatarPreview }
                        .accessibilityLabel(String(localized: "Profile photo",
                                                   comment: "VoiceOver, the avatar at the top of the Friends profile"))
                        .accessibilityHint(String(localized: "Adds or changes your profile photo",
                                                  comment: "VoiceOver hint, the avatar at the top of the Friends profile"))
                    TextField(String(localized: "Your name"), text: $name)
                        .font(.ui(18, .semibold))
                        .foregroundStyle(FriendsInk.fg)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                        .submitLabel(.done)
                        .focused($nameFocused)
                        .tint(FriendsInk.fg)
                        .padding(.horizontal, 14)
                        .frame(height: 52)
                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(nameFocused ? FriendsInk.fg : FriendsInk.line, lineWidth: 1))
                        .onChange(of: name) { _, new in
                            if new.count > 24 { name = String(new.prefix(24)) }
                        }
                }

                photoSection

                section(String(localized: "Pick an emoji")) {
                    if hasPhoto {
                        Text("Shown while your photo loads, and to people who aren't your friends yet.",
                             comment: "Friends profile: under Pick an emoji when the member has a profile photo")
                            .font(.ui(13))
                            .foregroundStyle(FriendsInk.fg2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 6), spacing: 8) {
                        ForEach(FriendsCatalog.emojis, id: \.self) { e in
                            Button {
                                emoji = e
                            } label: {
                                Text(e)
                                    .font(.system(size: 26))
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 48)
                                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(emoji == e ? FriendsInk.fill : .clear))
                                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .strokeBorder(emoji == e ? FriendsInk.fg : FriendsInk.hair,
                                                      lineWidth: emoji == e ? 1.5 : 1))
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(emoji == e ? .isSelected : [])
                        }
                    }
                    .sensoryFeedback(.selection, trigger: emoji)
                }

                section(String(localized: "What friends see")) {
                    VStack(spacing: 0) {
                        FriendsHairline()
                        toggle($share.workouts, "dumbbell",
                               String(localized: "Workouts"),
                               String(localized: "Workout name, minutes, sets and PRs"))
                        divider
                        toggle($share.training, "person.2",
                               String(localized: "Training together", comment: "Friends profile switch: friends see the plan and workouts as they happen"),
                               String(localized: "Your plan, today's exercises and when you're training, with a notification when you start — never your weights"))
                        divider
                        toggle($share.water, "drop",
                               String(localized: "Water"),
                               String(localized: "When you hit your water goal"))
                        divider
                        toggle($share.meals, "fork.knife",
                               String(localized: "Meals"),
                               String(localized: "How many meals you logged — never calories or photos"))
                        divider
                        toggle($share.goal, "flag.checkered",
                               String(localized: "Goal"),
                               String(localized: "Your goal progress in % — never your weight"))
                        FriendsHairline()
                    }
                    Label(String(localized: "Apple Health data is never shared."), systemImage: "lock")
                        .font(.ui(13))
                        .foregroundStyle(FriendsInk.fg2)
                        .padding(.top, 4)
                }

                if editing {
                    VStack(spacing: 0) {
                        FriendsHairline()
                        Toggle(isOn: $regenerate) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("New friend code")
                                    .font(.ui(15, .semibold))
                                    .foregroundStyle(FriendsInk.fg)
                                Text("Your old code and invite link stop working.")
                                    .font(.ui(13))
                                    .foregroundStyle(FriendsInk.fg2)
                            }
                        }
                        .tint(FriendsInk.toggle)
                        .padding(.vertical, 12)
                        FriendsHairline()
                    }
                }

                if let error {
                    Label(error, systemImage: "exclamationmark.circle")
                        .font(.ui(14, .medium))
                        .foregroundStyle(FriendsInk.fg)
                }
            }
            .padding(.horizontal, DS.Metric.gutter)
            .padding(.bottom, 24)
            .friendsColumn()
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 8) {
                if !editing {
                    // Agreement shown in the app itself (App Review, UGC 1.2),
                    // not only in the terms page (2026-11-28).
                    Text("By continuing you agree to the [community rules](https://musq.app/terms.html#friends): no abuse, spam or offensive names. Photos, captions and comments you post are checked by OpenAI's moderation tool before your friends see them.")
                        .font(.ui(12.5))
                        .foregroundStyle(FriendsInk.fg2)
                        .tint(FriendsInk.fg)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Button {
                    Task { await save() }
                } label: {
                    if isSaving { ProgressView().tint(FriendsInk.onFg) } else { Text(editing ? LocalizedStringKey("Save") : LocalizedStringKey("Continue")) }
                }
                .buttonStyle(FriendsPrimaryButtonStyle())
                .disabled(!canSave)
                if editing {
                    Button(String(localized: "Cancel")) { dismiss() }
                        .font(.ui(15, .semibold))
                        .foregroundStyle(FriendsInk.fg2)
                        .frame(height: 36)
                        .disabled(photoBusy)
                }
            }
            .clearOfLogButton(rowWidth: 640, inset: DS.Metric.gutter, hasButton: !editing)
            .padding(.horizontal, DS.Metric.gutter)
            .padding(.vertical, 10)
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
            .background(DS.ink)
        }
        .background(DS.ink.ignoresSafeArea())
        .onAppear(perform: load)
        // A photo on its way finishes here, where its error can show.
        .interactiveDismissDisabled(editing && photoBusy)
        .friendsAvatarPicker(source: $avatarSource) { picked($0) }
        .confirmationDialog(String(localized: "Remove your profile photo?",
                                   comment: "Friends profile: confirmation before taking the photo down"),
                            isPresented: $confirmRemovePhoto, titleVisibility: .visible) {
            Button(String(localized: "Remove photo"), role: .destructive) { removePhoto() }
        } message: {
            Text("Your friends will see your emoji instead.",
                 comment: "Friends profile: under Remove your profile photo?")
        }
    }

    // MARK: Profile photo

    /// The avatar at the top: the photo picked, on its way or saved, else
    /// the emoji.
    @ViewBuilder private var avatarPreview: some View {
        let shownEmoji = emoji.isEmpty ? "🙂" : emoji
        Group {
            if let draft {
                FriendAvatar(emoji: shownEmoji, photo: draft.thumbnail, size: 60)
            } else if editing {
                FriendMyAvatar(emoji: shownEmoji, size: 60)
            } else {
                FriendAvatar(emoji: shownEmoji, size: 60)
            }
        }
        .overlay {
            if preparing {
                ZStack {
                    Circle().fill(.black.opacity(0.35))
                    ProgressView().tint(.white)
                }
                .frame(width: 60, height: 60)
            }
        }
    }

    /// Take a photo (where there's a camera), choose one, or remove it.
    private func photoMenu<Content: View>(@ViewBuilder label: () -> Content) -> some View {
        let shown = label()
        return Menu {
            if InAppCamera.isAvailable {
                Button { avatarSource = .camera } label: {
                    Label(String(localized: "Take photo", comment: "Friends profile photo: opens the camera"),
                          systemImage: "camera")
                }
            }
            Button { avatarSource = .library } label: {
                Label(String(localized: "Choose photo", comment: "Friends profile photo: picks one from the library"),
                      systemImage: "photo.on.rectangle")
            }
            if hasPhoto {
                Button(role: .destructive) { removeTapped() } label: {
                    Label(String(localized: "Remove photo"), systemImage: "trash")
                }
            }
        } label: {
            shown
        }
        .disabled(photoBusy || isSaving)
    }

    private var photoSection: some View {
        section(String(localized: "Profile photo",
                       comment: "Friends profile: the section to add, change or remove the member's photo")) {
            VStack(spacing: 0) {
                FriendsHairline()
                photoMenu { photoRow }
                if hasPhoto {
                    divider
                    Button { removeTapped() } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "trash")
                                .font(.system(size: 15))
                                .frame(width: 38, height: 38)
                            Text("Remove photo")
                                .font(.ui(15))
                            Spacer(minLength: 0)
                        }
                        .foregroundStyle(FriendsInk.fg)
                        .frame(height: 50)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .disabled(photoBusy || isSaving)
                }
                FriendsHairline()
            }
            if let photoError {
                Label(photoError, systemImage: "exclamationmark.circle")
                    .font(.ui(14, .medium))
                    .foregroundStyle(FriendsInk.fg)
                    .fixedSize(horizontal: false, vertical: true)
            }
            // Said before any photo leaves the phone (App Review 1.2, as the
            // photo composer's line).
            Label(String(localized: "Only your friends see your photo, after an automatic safety check by OpenAI.",
                         comment: "Friends profile photo: the moderation notice under the photo controls"),
                  systemImage: "lock")
                .font(.ui(13))
                .foregroundStyle(FriendsInk.fg2)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 4)
        }
    }

    private var photoRow: some View {
        HStack(spacing: 12) {
            icon("camera")
            VStack(alignment: .leading, spacing: 2) {
                Text(photoTitle)
                    .font(.ui(15, .semibold))
                    .foregroundStyle(FriendsInk.fg)
                if !hasPhoto {
                    Text("Optional. Your emoji shows until you add a photo.",
                         comment: "Friends profile: under Add photo")
                        .font(.ui(13))
                        .foregroundStyle(FriendsInk.fg2)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 8)
            if photoBusy {
                ProgressView().tint(FriendsInk.fg)
            }
        }
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }

    private var photoTitle: String {
        if avatars.isSaving {
            return String(localized: "Saving photo…", comment: "Friends profile photo: sending or removing it")
        }
        return hasPhoto ? String(localized: "Change photo", comment: "Friends profile photo: opens take / choose / remove")
            : String(localized: "Add photo", comment: "Friends profile photo: opens take / choose")
    }

    /// A picture from the camera or the library: cropped and shrunk, then
    /// kept for the first setup's Continue, or sent at once when editing.
    private func picked(_ image: UIImage?) {
        photoError = nil
        guard let image else {
            photoError = FriendAvatarError.unreadableImage.message
            return
        }
        preparing = true
        Task {
            do {
                let ready = try await avatars.prepare(image)
                preparing = false
                if editing && service.me != nil {
                    try await avatars.upload(ready)
                } else {
                    draft = ready
                }
            } catch {
                preparing = false
                photoError = FriendAvatarError.map(error).message
            }
        }
    }

    private func removeTapped() {
        photoError = nil
        // The first setup's photo hasn't gone anywhere yet.
        if draft != nil {
            draft = nil
            return
        }
        confirmRemovePhoto = true
    }

    private func removePhoto() {
        photoError = nil
        Task {
            do {
                try await avatars.remove()
            } catch {
                photoError = FriendAvatarError.map(error).message
            }
        }
    }

    /// Between rows, from the text on (past the icon).
    private var divider: some View {
        FriendsHairline(inset: 50)
    }

    /// A row's icon: an ink glyph in a thin circle.
    private func icon(_ symbol: String) -> some View {
        Image(systemName: symbol)
            .font(.system(size: 15))
            .foregroundStyle(FriendsInk.fg)
            .frame(width: 38, height: 38)
            .overlay(Circle().strokeBorder(FriendsInk.line, lineWidth: 1))
            .accessibilityHidden(true)
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.ui(15, .semibold))
                .foregroundStyle(FriendsInk.fg)
                .accessibilityAddTraits(.isHeader)
            content()
        }
    }

    private func toggle(_ value: Binding<Bool>, _ symbol: String,
                        _ title: String, _ detail: String) -> some View {
        Toggle(isOn: value) {
            HStack(spacing: 12) {
                icon(symbol)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.ui(15, .semibold))
                        .foregroundStyle(FriendsInk.fg)
                    Text(detail)
                        .font(.ui(13))
                        .foregroundStyle(FriendsInk.fg2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .tint(FriendsInk.toggle)
        .padding(.vertical, 12)
    }

    private func load() {
        guard !loaded else { return }
        loaded = true
        if let me = service.me {
            name = me.displayName
            // The server's spelling may differ by a variation selector.
            emoji = FriendsCatalog.avatar(me.emoji) ?? me.emoji
            share = me.share
        } else {
            emoji = FriendsCatalog.defaultEmoji
            nameFocused = true
        }
    }

    private func save() async {
        if let problem = FriendsService.nameProblem(trimmed) {
            error = problem
            return
        }
        isSaving = true
        defer { isSaving = false }
        error = nil
        // The first setup's photo: in the Friends header at once, sent once
        // the profile exists (the server needs it first).
        let photo = editing ? nil : draft
        if let photo { avatars.showPending(photo) }
        do {
            try await service.saveProfile(name: trimmed, emoji: emoji, share: share, regenerateCode: regenerate)
            if let photo { avatars.startUpload(photo) }
            if editing { FriendsTrainingService.shared.noteAnswered() }
            if share.training { Task { await FriendsPushService.shared.askOnce() } }
            onDone()
            if editing { dismiss() }
        } catch {
            if let photo { avatars.cancelPending(photo) }
            self.error = friendsMessage(error)
        }
    }
}
