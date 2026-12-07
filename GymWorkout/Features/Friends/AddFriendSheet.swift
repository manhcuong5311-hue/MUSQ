//
//  AddFriendSheet.swift
//  GymWorkout
//
//  Add a friend by their 6-character code, or send your own (2026-11-28).
//
//  2026-12-05: the member's code has two clear actions, here and on the
//  Friends tab (`FriendCodeActions`): Copy code puts just the code on the
//  clipboard and says so in place, and Share link sends the musq.app
//  invite page (https://musq.app/f/?i=…), which shows the code with Copy
//  code, Open in MUSQ and the App Store. That page's Open in MUSQ
//  (musq://friends/add?code=…) brings the code here, ready to add
//  (`DeepLinkRouter.friendCode`).
//
//  2026-12-07: black and white (the owner's pick "A · Threads đơn sắc"):
//  an outlined code field, outlined chips, no green or red for the result.
//

import SwiftUI
import UIKit

struct AddFriendSheet: View {
    private var service: FriendsService { .shared }
    @Environment(\.dismiss) private var dismiss

    @State private var code = ""
    @State private var isWorking = false
    @State private var message: String?
    @State private var success = false
    /// The code an invite link brought, while the field still holds it.
    @State private var linkedCode: String?
    @FocusState private var focused: Bool

    /// The code alphabet: A–Z and 2–9 without look-alikes (O/0, I/1, L).
    private static let allowed = FriendsCatalog.codeAlphabet

    var body: some View {
        VStack(spacing: 0) {
            Text("Add a friend")
                .font(.ui(22, .bold))
                .foregroundStyle(FriendsInk.fg)
                .padding(.top, 26)
            Group {
                if let linkedCode, linkedCode == code {
                    Text("From your friend's invite link. Tap Add to send them a request.")
                } else {
                    Text("Ask for their code — it's on their Friends tab.")
                }
            }
            .font(.ui(15))
            .foregroundStyle(FriendsInk.fg2)
            .multilineTextAlignment(.center)
            .padding(.top, 6)

            HStack(spacing: 10) {
                TextField("ABC234", text: $code)
                    .font(.system(size: 30, weight: .bold, design: .monospaced))
                    .tracking(6)
                    .multilineTextAlignment(.center)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                    .keyboardType(.asciiCapable)
                    .submitLabel(.go)
                    .focused($focused)
                    .onSubmit { Task { await add() } }
                    .foregroundStyle(FriendsInk.fg)
                    .tint(FriendsInk.fg)
                    .frame(height: 64)
                    .frame(maxWidth: .infinity)
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(focused ? FriendsInk.fg : FriendsInk.line, lineWidth: 1))
                    .onChange(of: code) { _, new in
                        // Typed, or pasted from the edit menu: the code out of
                        // an invite link or share text, like the Paste button.
                        let clean = Self.extractCode(new)
                        if clean != new { code = clean }
                        message = nil
                    }
                PasteButton(payloadType: String.self) { strings in
                    guard let s = strings.first else { return }
                    Task { @MainActor in code = Self.extractCode(s) }
                }
                .labelStyle(.iconOnly)
                .buttonBorderShape(.roundedRectangle(radius: 14))
                .tint(FriendsInk.fg)
                .frame(height: 64)
            }
            .padding(.top, 20)

            if let message {
                Label(message, systemImage: success ? "checkmark.circle" : "exclamationmark.circle")
                    .font(.ui(15, .medium))
                    .foregroundStyle(FriendsInk.fg)
                    .multilineTextAlignment(.center)
                    .padding(.top, 12)
            }

            if !service.outgoing.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Waiting for")
                        .font(.ui(13, .semibold))
                        .foregroundStyle(FriendsInk.fg2)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(service.outgoing, id: \.id) { r in
                                HStack(spacing: 6) {
                                    Text(r.emoji)
                                    Text(r.displayName).font(.ui(14, .medium)).foregroundStyle(FriendsInk.fg)
                                }
                                .padding(.horizontal, 12)
                                .frame(height: 34)
                                .overlay(Capsule().strokeBorder(FriendsInk.line, lineWidth: 1))
                                .padding(.vertical, 1)
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 18)
            }

            Spacer(minLength: 12)

            VStack(spacing: 10) {
                Button {
                    Task { await add() }
                } label: {
                    if isWorking { ProgressView().tint(FriendsInk.onFg) } else { Text("Add") }
                }
                .buttonStyle(FriendsPrimaryButtonStyle())
                .disabled(code.count != 6 || isWorking)

                // The member's own code, to send instead: the same two
                // actions as the Friends tab's invite card.
                if let me = service.me, let url = service.inviteURL, let invite = service.inviteMessage {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("MY CODE")
                            .font(.mono(9.5))
                            .tracking(1.2)
                            .foregroundStyle(FriendsInk.fg2)
                            .padding(.leading, 4)
                            .accessibilityHidden(true)
                        FriendCodeActions(code: me.code, url: url, message: invite)
                    }
                    .padding(.top, 6)
                }
            }
            .padding(.bottom, 12)
        }
        .padding(.horizontal, 24)
        .frame(maxWidth: 520)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationBackground(DS.ink)
        .sensoryFeedback(.success, trigger: success)
        // An invite link's code fills the field, ready to add, keyboard
        // down; otherwise the field is ready to type in.
        .onAppear { if !takeLinkedCode() { focused = true } }
        .onChange(of: DeepLinkRouter.shared.friendCode) { _, new in
            if new != nil { takeLinkedCode() }
        }
    }

    /// Takes the code an invite link brought (musq://friends/add?code=…),
    /// once: it goes into the field for the member to add with one tap.
    @discardableResult
    private func takeLinkedCode() -> Bool {
        guard let linked = DeepLinkRouter.shared.friendCode else { return false }
        DeepLinkRouter.shared.friendCode = nil
        linkedCode = linked
        code = linked
        message = nil
        focused = false
        return true
    }

    /// A typed or pasted code, or the code out of a pasted invite: its link
    /// (https://musq.app/f/?i=ABC234 since 2026-12-05, the first links'
    /// .../f/ABC234, or musq://friends/add?code=ABC234) or the whole message
    /// around it ("Add me on MUSQ 💪 My code: ABC234 — https://…").
    static func extractCode(_ text: String) -> String {
        // A link anywhere in the text: the code it carries. (Read before the
        // rest, so no other letter of the link can end up in the code.)
        for word in text.split(whereSeparator: \.isWhitespace) where word.contains("/") {
            if let url = URL(string: String(word)), let code = FriendsService.inviteCode(in: url) {
                return code
            }
        }
        if let code = FriendsCatalog.normalizedCode(text) { return code }
        let upper = text.uppercased()
        // The first run of 6 code characters in the text.
        var run = ""
        for ch in upper {
            if allowed.contains(ch) { run.append(ch); if run.count == 6 { return run } } else { run = "" }
        }
        return String(upper.filter { allowed.contains($0) }.prefix(6))
    }

    private func add() async {
        guard code.count == 6, !isWorking else { return }
        if code == service.me?.code {
            success = false
            message = String(localized: "That's your own code.")
            return
        }
        isWorking = true
        defer { isWorking = false }
        do {
            let status = try await service.add(code: code)
            switch status {
            case .accepted:
                message = String(localized: "You're now friends! 🎉")
            case .already:
                message = String(localized: "Already friends or requested.")
            case .sent:
                message = String(localized: "Request sent. They'll see it on their Friends tab.")
            }
            success = true
            code = ""
        } catch {
            success = false
            message = friendsMessage(error)
        }
    }
}

// MARK: - Sending the member's code

/// The words of the code actions, one key each wherever they show.
enum FriendCodeText {
    static var copyCode: String {
        String(localized: "Copy code", comment: "Friends: button that copies the member's own friend code")
    }

    static var copied: String {
        String(localized: "Copied", comment: "Friends: the Copy code button for a moment after a tap (also read by VoiceOver)")
    }

    static var shareLink: String {
        String(localized: "Share link", comment: "Friends: button that shares the member's invite link (a musq.app page with their code)")
    }
}

/// The member's own code and its two actions (2026-12-05), on the Friends
/// tab's invite card and in Add a friend. Copy code puts just the code on
/// the clipboard and says so in place: "Copied" with a tick for 1.5 s, a
/// success tap, and VoiceOver told. Share link sends the invite page with
/// the message beside it (`FriendInviteShareLink`).
struct FriendCodeActions: View {
    let code: String
    let url: URL
    let message: String
    /// Share link as the filled button (the invite card); both plain in Add
    /// a friend, where Add is the filled one.
    var sharesFirst = false

    @State private var copied = false
    @State private var copyTick = 0

    var body: some View {
        HStack(spacing: 10) {
            Button(action: copy) {
                VStack(spacing: 3) {
                    Label(copied ? FriendCodeText.copied : FriendCodeText.copyCode,
                          systemImage: copied ? "checkmark" : "doc.on.doc")
                        .font(.ui(12.5, .semibold))
                        .foregroundStyle(copied ? FriendsInk.fg : FriendsInk.fg2)
                    Text(code)
                        .font(.system(size: 16, weight: .semibold, design: .monospaced))
                        .tracking(2)
                        .foregroundStyle(FriendsInk.fg)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            }
            .buttonStyle(FriendsPrimaryButtonStyle(filled: false))

            FriendInviteShareLink(url: url, message: message) {
                Label(FriendCodeText.shareLink, systemImage: "square.and.arrow.up")
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .buttonStyle(FriendsPrimaryButtonStyle(filled: sharesFirst))
        }
        .sensoryFeedback(.success, trigger: copyTick)
        // "Copied" for 1.5 s after the last tap (a new tap starts it again).
        .task(id: copyTick) {
            guard copyTick > 0 else { return }
            try? await Task.sleep(for: .seconds(1.5))
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.2)) { copied = false }
        }
    }

    private func copy() {
        UIPasteboard.general.string = code
        withAnimation(.easeOut(duration: 0.2)) { copied = true }
        copyTick += 1
        AccessibilityNotification.Announcement(String(localized: "Code copied")).post()
    }
}

/// The share sheet with the member's invite page (`FriendsService.inviteURL`)
/// and the message beside it; "Add me on MUSQ" titles the sheet and is an
/// email's subject. The link is the shared item, so Messages and the chat
/// apps show the page's preview card.
struct FriendInviteShareLink<Content: View>: View {
    let url: URL
    let message: String
    @ViewBuilder let label: () -> Content

    var body: some View {
        let title = String(localized: "Add me on MUSQ",
                           comment: "Friends invite: the share sheet's title and an email's subject")
        ShareLink(item: url, subject: Text(title), message: Text(message),
                  preview: SharePreview(title), label: label)
    }
}
