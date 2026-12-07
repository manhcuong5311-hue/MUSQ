//
//  DeleteAccountView.swift
//  GymWorkout
//
//  Profile › Account › Delete account… (2026-12-05). The account card had a
//  DELETE pill right under SIGN OUT, and the owner found it too easy to tap
//  ("Cái phần xoá tài khoản đang dễ ấn quá, phải để ở 1 nơi khó ấn hơn"), so
//  deleting moved one level down, behind a quiet last row of the card.
//
//  This page says what deleting removes (functions/src/account.ts and
//  friendsAccount.ts: the sign-in, the plan's record, everything in
//  Friends, and the service logs within 30 days) and what stays (what's on
//  the device, the purchase, usage counts kept without a name), that a
//  subscription isn't cancelled and where to cancel it, and that it can't be
//  undone. Then a press held for two seconds, filling as it's held, opens
//  the same final confirmation as before, which runs the same deletion
//  (AccountService.deleteAccount: Apple asks once more so the token can be
//  revoked, the server deletes, sign-out). A scroll or a tap can't set the
//  hold off; VoiceOver's double-tap goes straight to the confirmation.
//  App Store 5.1.1(v): deleting stays in the app, found from the account card.
//

import AuthenticationServices
import StoreKit
import SwiftUI

struct DeleteAccountView: View {
    /// Runs once the account is gone, as the page closes, so the account
    /// card can say so.
    var onDeleted: () -> Void = {}

    @Environment(Purchases.self) private var purchases
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dsLayout) private var layout
    @State private var confirmsDelete = false
    @State private var isDeleting = false
    @State private var error: String?
    /// Apple's Manage Subscriptions, offered to a subscriber.
    @State private var managesSubscription = false

    private var account: AccountService { .shared }

    /// A Premium or Pro subscription is held (lifetime has nothing to
    /// cancel), as on the Premium sheet.
    private var hasSubscription: Bool {
        [Purchases.ProductID.yearly, Purchases.ProductID.monthly,
         Purchases.ProductID.proYearly, Purchases.ProductID.proMonthly].contains(purchases.activePlan ?? "")
    }

    var body: some View {
        ZStack {
            DS.ink.ignoresSafeArea()

            VStack(spacing: 0) {
                HistoryHeader(title: String(localized: "Delete account"),
                              meta: String(localized: "CAN'T BE UNDONE", comment: "Delete account page: the line under its title"),
                              maxWidth: 620, onBack: { leave() })
                    // No way out while it runs: how it went shows on this page.
                    .disabled(isDeleting)
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 28) {
                        deletedSection
                        keptSection
                        subscriptionSection
                        deleteSection
                    }
                    .dsReadable(620)
                    .dsGutter()
                    .padding(.top, 6)
                    .padding(.bottom, 32)
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden()
        // ⌘[ and Esc on an iPad keyboard.
        .dsBackShortcuts { leave() }
        .manageSubscriptionsSheet(isPresented: $managesSubscription)
        // A cancellation made there shows up at once.
        .onChange(of: managesSubscription) { _, showing in
            if !showing { Task { await purchases.refreshEntitlements() } }
        }
        // Signed out meanwhile, or deleted: nothing is left to delete here.
        .onChange(of: account.isSignedIn) { _, signedIn in
            if !signedIn { dismiss() }
        }
    }

    private func leave() {
        guard !isDeleting else { return }
        dismiss()
    }

    // MARK: - What goes, what stays

    private var deletedSection: some View {
        section(String(localized: "WHAT'S DELETED", comment: "Delete account page: header over what deleting the account removes")) {
            VStack(spacing: 0) {
                // account.ts: the Auth account, the Premium record
                // (entitlements/uid) and a tester's usage (usage/uid_…);
                // AccountService then withdraws the AI consents and signs out.
                infoRow("person.crop.circle.badge.xmark",
                        title: String(localized: "Your MUSQ account", comment: "Delete account page: a row of what's deleted"),
                        detail: String(localized: "Your sign-in and your plan's record on MUSQ's server. You're signed out on this \(DS.deviceNoun), and your OK to share data with the AI features is withdrawn.",
                                       comment: "Delete account page, the Your MUSQ account row; the device noun (iPhone or iPad)"))
                Hairline(opacity: 0.06)
                // friendsAccount.ts: the profile (its photo too) and code,
                // friendships both sides, requests, feed events, reactions,
                // nudges, blocks, and the photo check-ins with their
                // comments and reactions.
                infoRow("person.2",
                        title: String(localized: "Friends"),
                        detail: String(localized: "Your profile and friend code, your friends and requests, what they saw of your week, nudges, and your photos, comments and reactions.",
                                       comment: "Delete account page: what's deleted of Friends"))
                Hairline(opacity: 0.06)
                // Cloud Logging keeps request logs, with the account's id,
                // for 30 days; meal and goal photos and chats never reach
                // the server's storage (account.ts).
                infoRow("clock.arrow.circlepath",
                        title: String(localized: "Service logs", comment: "Delete account page: a row of what's deleted"),
                        detail: String(localized: "Deleted within 30 days. Meal photos, goal photos and chats are never kept on MUSQ's server.",
                                       comment: "Delete account page, the Service logs row"))
            }
            .padding(.horizontal, cardPadding)
            .background(card)
        }
    }

    private var keptSection: some View {
        section(String(localized: "WHAT STAYS", comment: "Delete account page: header over what deleting the account leaves")) {
            VStack(spacing: 0) {
                infoRow(DS.isPad ? "ipad" : "iphone",
                        title: String(localized: "On this \(DS.deviceNoun)",
                                      comment: "Delete account page: a row of what stays; the device noun (iPhone or iPad)"),
                        detail: String(localized: "Your workouts, meals, Ask MUSQ chat and goal photo stay here.",
                                       comment: "Delete account page, the On this iPhone (or iPad) row"))
                Hairline(opacity: 0.06)
                infoRow("bag",
                        title: String(localized: "Your purchase", comment: "Delete account page: a row of what stays"),
                        detail: String(localized: "A Premium or Pro purchase belongs to your Apple Account, so it stays. Sign in again to use the AI features.",
                                       comment: "Delete account page, the Your purchase row"))
                Hairline(opacity: 0.06)
                // Counters keyed by the purchase, and the free goal photo's
                // under a salted hash of the Apple user id (access.ts
                // freeUsageKey): no uid, nothing that names the member.
                infoRow("number",
                        title: String(localized: "Usage counts", comment: "Delete account page: a row of what stays"),
                        detail: String(localized: "Your purchase's usage counts stay with the purchase, and the free goal photo's count stays under a scrambled form of your Apple Account, so a new account can't get another free one. Neither names you.",
                                       comment: "Delete account page, the Usage counts row. The scrambled form is a one-way code made from the Apple Account, not the Apple Account itself"))
            }
            .padding(.horizontal, cardPadding)
            .background(card)
        }
    }

    // MARK: - Subscription

    /// Deleting the account leaves the App Store subscription alone; a
    /// subscriber gets Apple's Manage Subscriptions right here.
    private var subscriptionSection: some View {
        section(String(localized: "SUBSCRIPTION", comment: "Delete account page: header over the note that deleting the account doesn't cancel a subscription")) {
            VStack(alignment: .leading, spacing: layout.value(12, 14)) {
                HStack(alignment: .top, spacing: 12) {
                    iconWell("arrow.triangle.2.circlepath")
                    rowText(String(localized: "Deleting doesn't cancel a subscription",
                                   comment: "Delete account page: title of the subscription note"),
                            detail: String(localized: "A Premium or Pro subscription keeps renewing until you cancel it in Settings › Apple Account › Subscriptions.",
                                           comment: "Delete account page: the subscription note"))
                }
                .accessibilityElement(children: .combine)
                if hasSubscription {
                    WideButton(title: String(localized: "Manage Subscription"), prominent: false) {
                        managesSubscription = true
                    }
                    .dsCTA(alignment: .leading)
                }
            }
            .padding(.vertical, layout.value(14, 18))
            .padding(.horizontal, cardPadding)
            .background(card)
        }
    }

    // MARK: - Delete

    private var deleteSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Deleting can't be undone. Signing in with Apple again later makes a new account, without your friends or photos.",
                 comment: "Delete account page, above the hold-to-delete control")
                .font(.ui(layout.value(13, 14.5)))
                .cssLineHeight(layout.value(13, 14.5), 1.45)
                .foregroundStyle(DS.silver.opacity(0.7))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 4)
            HoldToDeleteButton(isLatched: confirmsDelete || isDeleting, isWorking: isDeleting) {
                confirmsDelete = true
            }
            // On the control itself, so on iPad the popover points at it.
            .confirmationDialog(String(localized: "Delete your MUSQ account?"), isPresented: $confirmsDelete, titleVisibility: .visible) {
                Button(String(localized: "Delete account"), role: .destructive) { delete() }
                Button(String(localized: "Cancel"), role: .cancel) {}
            } message: {
                Text("Apple asks you to confirm once more. Your workouts on this \(DS.deviceNoun) and your purchase stay, and so do the usage counts that belong to the purchase. A subscription keeps renewing until you cancel it in Settings › Apple Account › Subscriptions.")
            }
            .dsCTA(alignment: .leading)
            if !isDeleting {
                Text(String(localized: "Press and hold for \(HoldToDeleteButton.seconds) seconds, then confirm.",
                            comment: "Delete account page: under the hold-to-delete control; the number of seconds"))
                    .font(.ui(layout.value(11.5, 13)))
                    .cssLineHeight(layout.value(11.5, 13), 1.45)
                    .foregroundStyle(DS.silver.opacity(0.5))
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 4)
                    .accessibilityHidden(true)
            }
            if let error {
                Text(error)
                    .font(.ui(layout.value(12.5, 13.5)))
                    .foregroundStyle(DS.silver.opacity(0.7))
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 4)
            }
        }
    }

    /// The deletion as it ran from the account card before 2026-12-05
    /// (AccountService.deleteAccount: Apple's second sign-in to revoke the
    /// token, the server's deleteAccount, sign-out), then back to Profile.
    private func delete() {
        isDeleting = true
        error = nil
        Task {
            defer { isDeleting = false }
            do {
                try await account.deleteAccount()
                onDeleted()
                dismiss()
            } catch let failure as ASAuthorizationError where failure.code == .canceled {
                // Cancelled at Apple's sheet: nothing happened.
            } catch {
                let message = String(localized: "The account couldn't be deleted. Check your connection and try again.")
                self.error = message
                AccessibilityNotification.Announcement(message).post()
            }
        }
    }

    // MARK: - Pieces

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionEyebrow(text: title)
                .accessibilityAddTraits(.isHeader)
            content()
        }
    }

    /// An icon, what it is and what happens to it, as Apple Health's rows.
    private func infoRow(_ symbol: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            iconWell(symbol)
            rowText(title, detail: detail)
        }
        .padding(.vertical, layout.value(13, 16))
        .accessibilityElement(children: .combine)
    }

    private func rowText(_ title: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.ui(layout.value(14.5, 16), .semibold))
                .foregroundStyle(DS.silver)
                .fixedSize(horizontal: false, vertical: true)
            Text(detail)
                .font(.ui(layout.value(12, 13.5)))
                .cssLineHeight(layout.value(12, 13.5), 1.4)
                .foregroundStyle(DS.silver.opacity(0.5))
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func iconWell(_ symbol: String) -> some View {
        let side: CGFloat = layout.value(34, 40)
        return Image(systemName: symbol)
            .font(.system(size: layout.value(14, 16), weight: .semibold))
            .foregroundStyle(DS.silver.opacity(0.8))
            .frame(width: side, height: side)
            .background(Circle().fill(DS.surfaceRaised))
            .overlay(Circle().strokeBorder(DS.silver.opacity(0.08), lineWidth: 1))
            .accessibilityHidden(true)
    }

    /// Profile's settings card: 16pt corners and 14pt sides on iPhone, the
    /// tier's 20 and 18 on iPad.
    private var card: some View {
        RoundedRectangle(cornerRadius: layout.cardRadius, style: .continuous).fill(DS.surfaceAlt)
    }

    private var cardPadding: CGFloat { layout.value(14, 18) }
}

// MARK: - Hold to delete

/// The destructive control. A press held for `seconds` fills it with red
/// from the leading edge, the label turning white under the fill, and then
/// asks for the final confirmation; let go early, or let a scroll take the
/// touch, and it empties again, so a tap or a scroll never deletes anything.
/// VoiceOver's double-tap (and Voice Control, Switch Control, a keyboard)
/// goes straight to the confirmation, which still has to be answered.
/// Red as Friends' Remove friend and Block rows (`DS.rhythmWaiting`).
private struct HoldToDeleteButton: View {
    /// Full and still while the confirmation is up or the account is being
    /// deleted; it empties once that ends without a deletion.
    var isLatched: Bool
    /// The deletion is running: a spinner in place of the bin.
    var isWorking: Bool
    var onHeld: () -> Void

    /// How long the press is held.
    static let seconds = 2

    @Environment(\.dsLayout) private var layout
    /// True from the touch until it lifts, moves off, or a scroll takes it.
    @GestureState private var isPressing = false
    /// How far the fill has come, 0 to 1.
    @State private var fill: CGFloat = 0
    /// The hold ran its full time; the fill stays until the confirmation
    /// closes.
    @State private var held = false
    @State private var holds = 0

    private var tone: Color { DS.rhythmWaiting }

    private var title: String {
        isWorking
            ? String(localized: "Deleting your account…", comment: "Delete account page: the hold-to-delete control while the account is being deleted")
            : String(localized: "Hold to delete account", comment: "Delete account page: the destructive control, pressed and held to delete the account")
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        label(tone)
            .background(tone.opacity(0.10))
            .overlay {
                // The fill, with the label in white on it, uncovered from
                // the leading edge as the press is held.
                label(.white)
                    .background(tone)
                    .mask(alignment: .leading) {
                        Rectangle().scaleEffect(x: max(fill, 0.001), y: 1, anchor: .leading)
                    }
            }
            .clipShape(shape)
            .overlay(shape.strokeBorder(tone.opacity(0.45), lineWidth: 1))
            .contentShape(shape)
            .gesture(hold, including: isLatched || isWorking ? GestureMask.none : GestureMask.all)
            .onChange(of: isPressing) { _, pressing in
                if pressing { start() } else { stop() }
            }
            .onChange(of: isLatched) { _, latched in
                if !latched { held = false }
                withAnimation(.easeOut(duration: latched ? 0.15 : 0.3)) { fill = latched ? 1 : 0 }
            }
            // Only when the hold completes: a press that turns into a slow
            // scroll shouldn't buzz.
            .sensoryFeedback(.warning, trigger: holds)
            .accessibilityElement()
            .accessibilityLabel(isWorking ? title : String(localized: "Delete account"))
            // Voice Control: the words on the button reach it too, not only
            // the shorter name VoiceOver reads.
            .accessibilityInputLabels([String(localized: "Delete account"), title])
            .accessibilityHint(isLatched || isWorking ? String()
                               : String(localized: "Asks once more before deleting",
                                        comment: "VoiceOver hint: Delete account page, the hold-to-delete control; a double-tap opens the final confirmation"))
            .accessibilityAddTraits(.isButton)
            .accessibilityAction {
                guard !isLatched, !isWorking else { return }
                onHeld()
            }
    }

    /// Ends on its own once the press has lasted `seconds`, still down; a
    /// move of more than a few points, or a scroll, cancels it.
    private var hold: some Gesture {
        LongPressGesture(minimumDuration: Double(Self.seconds), maximumDistance: 12)
            .updating($isPressing) { pressing, state, _ in state = pressing }
            .onEnded { _ in
                guard !isLatched, !isWorking else { return }
                held = true
                holds += 1
                onHeld()
            }
    }

    private func start() {
        guard !isLatched, !isWorking, !held else { return }
        withAnimation(.linear(duration: Double(Self.seconds))) { fill = 1 }
    }

    private func stop() {
        // A finished hold keeps its fill for the confirmation.
        guard !held, !isLatched, !isWorking else { return }
        withAnimation(.easeOut(duration: 0.25)) { fill = 0 }
    }

    private func label(_ color: Color) -> some View {
        HStack(spacing: 8) {
            if isWorking {
                ProgressView()
                    .controlSize(.small)
                    .tint(color)
            } else {
                Image(systemName: "trash")
                    .font(.system(size: layout.value(14, 15), weight: .semibold))
            }
            Text(title)
                .font(.ui(layout.value(15, 16.5), .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .foregroundStyle(color)
        .frame(maxWidth: .infinity)
        .padding(.vertical, layout.value(16, 17))
        .padding(.horizontal, 16)
    }
}

#Preview("Delete account · iPhone") {
    NavigationStack {
        DeleteAccountView()
    }
    .environment(Purchases())
    .dsPreview(.phone)
}
