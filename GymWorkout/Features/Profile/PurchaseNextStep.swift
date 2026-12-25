//
//  PurchaseNextStep.swift
//  GymWorkout
//
//  Right after a purchase (2026-12-16, owner): trial members never signed
//  in, so they never reached the AI they paid for. The "is on" sheet now asks
//  for Sign in with Apple at once, then offers a first paid action the tier
//  can use: Pro's meal scan and the coach, Premium's coach.
//

import AuthenticationServices
import SwiftUI

/// A first paid action offered on the "is on" sheet after a purchase.
enum PaidAction: Equatable {
    case mealScan, coach
}

/// What the "is on" sheet's paid actions can open from where it sits; its
/// presenter says.
enum PaidActionReach: Equatable {
    /// RootView's paywall or onboarding's: the action opens once the sheet
    /// has closed (`TabPrimaryAction.openAfterPurchase`).
    case app
    /// Over that feature already (the chat's or the scan's own paywall):
    /// its action closes the sheet, back to it.
    case over(PaidAction)
    /// Anywhere else: the sign-in only.
    case none
}

extension EnvironmentValues {
    @Entry var paidActionReach: PaidActionReach = .none
}

/// Under "Pro is on" / "Premium is on" after a purchase: Sign in with Apple
/// (the service and button `AISignInPrompt` uses) while signed out, then the
/// first paid actions.
struct PurchaseNextStep: View {
    /// What the tier can open from here, first one leading.
    var actions: [PaidAction]
    /// The tier has meal scans, for the line under the sign-in.
    var hasMealScans: Bool
    var onAction: (PaidAction) -> Void

    @Environment(\.dsLayout) private var layout
    @Environment(\.colorScheme) private var scheme
    @State private var error: String?
    @State private var isWorking = false

    var body: some View {
        if AccountService.shared.isSignedIn {
            VStack(spacing: 10) {
                ForEach(Array(actions.enumerated()), id: \.offset) { index, action in
                    WideButton(title: title(of: action), prominent: index == 0, fontSize: 15, verticalPadding: 15) {
                        onAction(action)
                    }
                }
            }
        } else {
            signIn
        }
    }

    private var signIn: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Sign in to use MUSQ's AI")
                .font(.ui(layout.value(15.5, 16.5), .semibold))
                .foregroundStyle(DS.silver)
                .accessibilityAddTraits(.isHeader)
            Text(hasMealScans
                 ? String(localized: "The coach and meal scans need it.",
                          comment: "Pro's 'Pro is on' sheet right after a purchase, under 'Sign in to use MUSQ's AI': why to sign in now (it = signing in)")
                 : String(localized: "The coach needs it.",
                          comment: "Premium's 'Premium is on' sheet right after a purchase, under 'Sign in to use MUSQ's AI': why to sign in now (it = signing in)"))
                .font(.ui(layout.value(13, 14)))
                .foregroundStyle(DS.silver.opacity(0.55))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 4)
            SignInWithAppleButton(.signIn) { request in
                AccountService.shared.prepare(request)
            } onCompletion: { result in
                Task { await finish(result) }
            }
            .signInWithAppleButtonStyle(scheme == .dark ? .white : .black)
            .frame(height: 50)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .disabled(isWorking)
            .padding(.top, 14)
            #if DEBUG
            if AIService.usesEmulator {
                Button("Sign in for testing (emulator)") {
                    Task { try? await AccountService.shared.signInForTesting() }
                }
                .font(.ui(14, .semibold))
                .frame(maxWidth: .infinity)
                .padding(.top, 12)
            }
            #endif
            if let error {
                Text(error)
                    .font(.ui(13))
                    .foregroundStyle(DS.silver.opacity(0.75))
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 10)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(DS.surfaceAlt))
    }

    private func title(of action: PaidAction) -> String {
        switch action {
        case .mealScan:
            return String(localized: "Scan your next meal",
                          comment: "'Pro is on' sheet right after a purchase: a button that opens the meal scan")
        case .coach:
            return String(localized: "Ask the coach",
                          comment: "'Pro is on' / 'Premium is on' sheet right after a purchase: a button that opens the AI coach chat (Ask MUSQ)")
        }
    }

    /// As `AISignInPrompt.finish`: a cancel says nothing; the actions take
    /// the card's place once signed in.
    private func finish(_ result: Result<ASAuthorization, Error>) async {
        if case .failure(let failure) = result, (failure as? ASAuthorizationError)?.code == .canceled { return }
        isWorking = true
        defer { isWorking = false }
        do {
            try await AccountService.shared.complete(result)
            error = nil
        } catch {
            self.error = String(localized: "Sign in with Apple didn't finish. Try again.")
        }
    }
}
