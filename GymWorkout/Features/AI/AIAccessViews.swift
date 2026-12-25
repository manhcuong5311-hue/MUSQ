//
//  AIAccessViews.swift
//  GymWorkout
//
//  What stands between a member and an AI feature (2026-11-21): signing in
//  with Apple, and a consent per feature that names OpenAI and says exactly
//  what is sent (App Store 5.1.2(i)). Shared by the meal scan and the goal
//  photo; the Ask MUSQ chat keeps its own consent sheet on the same key.
//

import AuthenticationServices
import SwiftUI

// MARK: - Sign in

/// Sign in with Apple, for the AI features. Everything else in MUSQ works
/// without an account.
struct AISignInPrompt: View {
    /// Called once signed in; the sheet closes itself.
    var onSignedIn: () -> Void = {}

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @State private var error: String?
    @State private var isWorking = false

    var body: some View {
        // Half a small iPhone is too short for the longer languages: "Not
        // now" stays within reach (2026-12-23).
        ScrollView {
            form
        }
        .scrollBounceBehavior(.basedOnSize)
        .presentationDetents([.medium])
        .presentationBackground(DS.surface)
    }

    private var form: some View {
        VStack(spacing: 0) {
            Image(systemName: "person.crop.circle.badge.checkmark")
                .font(.system(size: 40, weight: .regular))
                .foregroundStyle(DS.silver.opacity(0.85))
                .padding(.top, 28)
            Text("Sign in to use MUSQ's AI")
                .font(.ui(22, .bold))
                .tracking(-0.4)
                .foregroundStyle(DS.silver)
                .multilineTextAlignment(.center)
                .padding(.top, 14)
            Text("The AI runs on MUSQ's server, which checks your purchase with Apple and keeps count of your allowance. Your workouts are kept on this \(DS.deviceNoun): an AI feature sends only what its consent lists, after you agree. You can hide your email from MUSQ.")
                .font(.ui(14.5))
                .foregroundStyle(DS.silver.opacity(0.68))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 10)
            SignInWithAppleButton(.signIn) { request in
                AccountService.shared.prepare(request)
            } onCompletion: { result in
                Task { await finish(result) }
            }
            .signInWithAppleButtonStyle(scheme == .dark ? .white : .black)
            .frame(height: 50)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .disabled(isWorking)
            .padding(.top, 24)
            #if DEBUG
            if AIService.usesEmulator {
                Button("Sign in for testing (emulator)") {
                    Task {
                        try? await AccountService.shared.signInForTesting()
                        onSignedIn()
                        dismiss()
                    }
                }
                .font(.ui(14, .semibold))
                .padding(.top, 12)
            }
            #endif
            if let error {
                Text(error)
                    .font(.ui(13))
                    .foregroundStyle(DS.silver.opacity(0.75))
                    .multilineTextAlignment(.center)
                    .padding(.top, 12)
            }
            Button(String(localized: "Not now")) { dismiss() }
                .font(.ui(15, .semibold))
                .foregroundStyle(DS.silver.opacity(0.7))
                .padding(.vertical, 14)
        }
        .padding(.horizontal, 24)
        .frame(maxWidth: 460)
        .frame(maxWidth: .infinity)
    }

    private func finish(_ result: Result<ASAuthorization, Error>) async {
        if case .failure(let failure) = result, (failure as? ASAuthorizationError)?.code == .canceled { return }
        isWorking = true
        defer { isWorking = false }
        do {
            try await AccountService.shared.complete(result)
            onSignedIn()
            dismiss()
        } catch {
            self.error = String(localized: "Sign in with Apple didn't finish. Try again.")
        }
    }
}

// MARK: - Consent

/// What a feature sends to OpenAI, asked once per feature before the first use.
struct AIConsentSheet: View {
    enum Feature {
        case meal, goalPhoto

        var consent: AIService.Consent { self == .meal ? .meal : .goalPhoto }

        var title: String {
            switch self {
            case .meal: return String(localized: "Meal scans use AI")
            case .goalPhoto: return String(localized: "Your goal photo uses AI")
            }
        }

        var lines: [(symbol: String, text: String)] {
            switch self {
            case .meal:
                return [
                    ("photo", String(localized: "The meal photo you take or pick, and your note if you add one, go to OpenAI through MUSQ's server to estimate the foods, grams and calories.")),
                    // The ID is OpenAI's safety_identifier: a hash of the account's
                    // uid (functions/src/openai.ts), which MUSQ could work out again,
                    // so it's called coded, not anonymous.
                    ("hand.raised", String(localized: "Only a coded ID made from your account goes with it, so OpenAI can spot abuse: not your name, email, workouts, body measurements or health answers.")),
                    ("trash", String(localized: "MUSQ's server doesn't keep the photo. The meal you save, with a small copy of its photo, stays on this \(DS.deviceNoun).")),
                ]
            case .goalPhoto:
                return [
                    ("person.crop.square", String(localized: "The photo you pick, with the look you choose (sex, muscle and body fat) and a coded ID made from your account (not your name or email), goes to OpenAI through MUSQ's server, which edits it to show you at that goal. MUSQ's server checks your birth year and doesn't pass it on.")),
                    ("checkmark.shield", String(localized: "Use only a photo of yourself. The edit keeps your clothes, and MUSQ puts your own face back on this \(DS.deviceNoun); it's an illustration, not a prediction.")),
                    // The server keeps neither; OpenAI's 30 days are said under the list.
                    ("trash", String(localized: "MUSQ's server doesn't keep your photo or the result. MUSQ keeps both only on this \(DS.deviceNoun), for your Goal page.")),
                ]
            }
        }
    }

    var feature: Feature
    var onAgree: () -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(feature.title)
                .font(.ui(22, .bold))
                .tracking(-0.4)
                .foregroundStyle(DS.silver)
                .padding(.top, 26)
            VStack(alignment: .leading, spacing: 14) {
                ForEach(Array(feature.lines.enumerated()), id: \.offset) { _, line in
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: line.symbol)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(DS.silver.opacity(0.8))
                            .frame(width: 22)
                        Text(line.text)
                            .font(.ui(14.5))
                            .foregroundStyle(DS.silver.opacity(0.8))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .padding(.top, 18)
            Text("OpenAI may keep what it receives for up to 30 days to check for abuse, and doesn't use it to train its models.")
                .font(.ui(12.5))
                .foregroundStyle(DS.silver.opacity(0.6))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 16)
            Link(String(localized: "Privacy Policy"), destination: AppLinks.privacy)
                .font(.ui(13, .semibold))
                .foregroundStyle(DS.silver.opacity(0.75))
                .padding(.top, 8)
            Spacer(minLength: 16)
            WideButton(title: String(localized: "Agree and continue"), prominent: true, fontSize: 16, verticalPadding: 14,
                       cornerRadius: 14) {
                feature.consent.give()
                dismiss()
                onAgree()
            }
            Button(String(localized: "Not now")) { dismiss() }
                .font(.ui(15, .semibold))
                .foregroundStyle(DS.silver.opacity(0.7))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
        }
        .padding(.horizontal, 24)
        .frame(maxWidth: 520)
        .presentationDetents([.large])
        .presentationBackground(DS.surface)
    }
}

// MARK: - Account

/// The account row in Profile: sign in, or who's signed in with sign out.
/// Deleting the account is a quiet last row of the card that opens
/// `DeleteAccountView` (2026-12-05, owner: the DELETE pill right under SIGN
/// OUT was too easy to tap); the page says what goes and takes a held press
/// before the final confirmation. Shown only in builds with the AI features.
struct AccountSection: View {
    @State private var showsSignIn = false
    /// Set by `DeleteAccountView` once the account is gone, for the line
    /// under the card; the next sign-in clears it.
    @State private var wasDeleted = false
    @Environment(\.dsLayout) private var layout
    @AppStorage(AIService.Consent.chat.rawValue) private var chatConsent = false
    @AppStorage(AIService.Consent.meal.rawValue) private var mealConsent = false
    @AppStorage(AIService.Consent.goalPhoto.rawValue) private var goalPhotoConsent = false

    private var account: AccountService { .shared }
    private var hasConsent: Bool { chatConsent || mealConsent || goalPhotoConsent }

    /// App Store 5.1.2(i): consent can be withdrawn as easily as it was given.
    private func withdrawConsent() {
        chatConsent = false
        mealConsent = false
        goalPhotoConsent = false
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionEyebrow(text: String(localized: "ACCOUNT", comment: "Profile: header over the MUSQ account section (Sign in with Apple)"))
            VStack(spacing: 0) {
                if let member = account.member {
                    row(title: String(localized: "Signed in with Apple"),
                        detail: member.email ?? String(localized: "Your email is hidden.")) {
                        pill(String(localized: "SIGN OUT", comment: "Profile › Account: small pill button that signs out; upper case, keep short")) { account.signOut() }
                    }
                    if hasConsent {
                        Hairline(opacity: 0.06)
                        row(title: String(localized: "AI data sharing"),
                            detail: String(localized: "You agreed to share what the AI features need with OpenAI. Withdraw it, and each feature asks again before it sends anything.")) {
                            pill(String(localized: "WITHDRAW", comment: "Profile › Account: small pill button that withdraws the consent to share data with OpenAI for the AI features; upper case, keep short")) { withdrawConsent() }
                        }
                    }
                    Hairline(opacity: 0.06)
                    deleteLink
                } else {
                    row(title: String(localized: "Sign in with Apple"),
                        detail: String(localized: "Needed only for Friends and the AI features: Ask MUSQ, meal scans and your goal photo.")) {
                        pill(String(localized: "SIGN IN", comment: "Profile › Account: small pill button that opens Sign in with Apple; upper case, keep short"), prominent: true) { showsSignIn = true }
                    }
                }
            }
            .padding(.horizontal, cardPadding)
            .background(RoundedRectangle(cornerRadius: layout.cardRadius, style: .continuous).fill(DS.surfaceAlt))
            if wasDeleted && !account.isSignedIn {
                Text("Your MUSQ account was deleted.",
                     comment: "Profile › Account: under the card, after the account was deleted on the Delete account page")
                    .font(.ui(12.5))
                    .foregroundStyle(DS.silver.opacity(0.7))
                    .padding(.horizontal, 4)
            }
            #if DEBUG
            if let revocationError = account.lastRevocationError {
                Text(verbatim: "Debug: the Apple token wasn't revoked (\(revocationError)). Check the Apple provider's key and Services ID in the Firebase console.")
                    .font(.ui(12))
                    .foregroundStyle(DS.silver.opacity(0.6))
                    .padding(.horizontal, 4)
            }
            #endif
        }
        .sheet(isPresented: $showsSignIn) { AISignInPrompt() }
        .onChange(of: account.isSignedIn) { _, signedIn in
            if signedIn { wasDeleted = false }
        }
    }

    /// The way to delete the account: quieter than the rows above it (no
    /// pill, secondary text) and one level down, on a page that says what
    /// goes and asks for a held press before the final confirmation. Spans
    /// the card, so the whole row hovers and takes the tap.
    private var deleteLink: some View {
        NavigationLink {
            DeleteAccountView(onDeleted: { wasDeleted = true })
        } label: {
            HStack(spacing: 8) {
                Text("Delete account…", comment: "Profile › Account: the quiet last row of the account card; it opens the Delete account page")
                    .font(.ui(layout.value(12.5, 13.5), .medium))
                    .foregroundStyle(DS.silver.opacity(0.5))
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.system(size: layout.value(10, 11), weight: .semibold))
                    .foregroundStyle(DS.silver.opacity(0.22))
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, cardPadding)
            .padding(.vertical, layout.value(12, 14))
            // Quiet, but still a full-size target.
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .dsHover(.highlight, radius: 12)
        .padding(.horizontal, -cardPadding)
        .accessibilityHint(String(localized: "Shows what's deleted and what stays",
                                  comment: "VoiceOver hint on Profile › Account › Delete account…"))
    }

    private var cardPadding: CGFloat { layout.value(14, 18) }

    private func row<Control: View>(title: String, detail: String, @ViewBuilder control: () -> Control) -> some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.ui(layout.value(14.5, 16), .semibold))
                    .foregroundStyle(DS.silver)
                Text(detail)
                    .font(.ui(layout.value(12, 13.5)))
                    .foregroundStyle(DS.silver.opacity(0.5))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            control()
        }
        .padding(.vertical, layout.value(13, 16))
    }

    private func pill(_ title: String, prominent: Bool = false, action: @escaping () -> Void) -> some View {
        let size: CGFloat = layout.value(10, 11)
        return Button(action: action) {
            Text(title)
                .font(.mono(size, .semibold))
                .trackingEm(0.08, size: size)
                .foregroundStyle(prominent ? DS.ink : DS.silver.opacity(0.8))
                .padding(.horizontal, layout.value(11, 14))
                .padding(.vertical, layout.value(8, 9))
                .background(Capsule().fill(prominent ? DS.silver : DS.silver.opacity(0.07)))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Reporting

extension View {
    /// What "Report this image" and "Report this answer" fall back to when
    /// their mail link can't open (no mail app on the device): the address
    /// to write to, and a button that copies it. App Store 1.2: AI-made
    /// content can be reported.
    func reportByEmailFallback(isPresented: Binding<Bool>) -> some View {
        alert(String(localized: "Report by email", comment: "Alert title: the mail app couldn't open for a report"),
              isPresented: isPresented) {
            Button(String(localized: "Copy email address", comment: "Alert button: copies MUSQ's support email address")) {
                UIPasteboard.general.string = AppLinks.supportEmail
            }
            Button(String(localized: "OK"), role: .cancel) {}
        } message: {
            Text("MUSQ couldn't open a mail app. Write to \(AppLinks.supportEmail) and tell us what's wrong.",
                 comment: "Report fallback alert; the argument is MUSQ's support email address")
        }
    }
}
