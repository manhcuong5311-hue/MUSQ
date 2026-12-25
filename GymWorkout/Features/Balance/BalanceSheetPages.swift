//
//  BalanceSheetPages.swift
//  GymWorkout
//
//  The two pages behind the last rows of "How your score works"
//  (2026-12-24), pushed inside its sheet: the question MUSQ would get, and
//  how the score is worked out, with its sources.
//
//  The question is shown whole before it goes anywhere, and carries sleep
//  numbers (Apple Health) only while "Include my sleep" is on. The chat
//  opens with it filled in; nothing is sent until the member taps Send
//  there. A sent question stays in the chat on the device (out of backups)
//  and goes along as context with the next ones, until the chat is cleared:
//  the switch says so.
//

import SwiftUI

enum BalanceSheetPage: Hashable {
    case ask, details
}

// MARK: - Ask MUSQ

struct BalanceAskPage: View {
    let balance: Balance
    let goal: FitnessGoal?
    @Binding var includesSleep: Bool
    /// Gets the question as it's shown.
    let ask: (String) -> Void

    @Environment(\.dsLayout) private var layout

    var body: some View {
        let question = BalanceScore.aiQuestion(balance, goal: goal, includeSleep: includesSleep && hasSleep)
        BalancePageScroll(title: String(localized: "Ask MUSQ how to raise it", comment: "Balance sheet: the row, and the title of its page, that asks the AI coach how to raise the Eat · Sleep · Train score")) {
            Text("MUSQ reads your three pillars and says what's missing in each, and how exactly to lift the weakest first.")
                .goalFont(layout.value(15, 16.5))
                .cssLineHeight(15, 1.38)
                .foregroundStyle(ProgressTone.text2)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 6)
                .padding(.bottom, 4)
            if hasSleep {
                Toggle(isOn: $includesSleep) {
                    BalanceRowWords(title: String(localized: "Include my sleep (Apple Health)"),
                                    detail: String(localized: "Off unless you turn it on. When it's on, your sleep numbers go with this question, and with your next ones in the chat, and stay in the chat on this \(DS.deviceNoun) until you clear it. Without it, the question says sleep isn't shared.",
                                                   comment: "Balance sheet: under Include my sleep. The interpolation is iPhone or iPad"))
                }
                .tint(ProgressTone.reached)
                .padding(16)
                .progressCard()
            }
            VStack(alignment: .leading, spacing: 9) {
                Text("What will be sent", comment: "Balance sheet: the full AI question")
                    .goalFont(16, .semibold)
                    .trackingEm(-0.012, size: 16)
                    .foregroundStyle(DS.silver)
                    .accessibilityAddTraits(.isHeader)
                Text(verbatim: question)
                    .goalFont(layout.value(15, 16.5))
                    .cssLineHeight(15, 1.4)
                    .foregroundStyle(DS.silver.opacity(0.85))
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityLabel(String(localized: "The question: \(question)", comment: "Balance sheet, VoiceOver: the AI question"))
            }
            .padding(16)
            .progressCard()
            SheetMainButton(title: String(localized: "Ask MUSQ", comment: "Balance sheet: opens the chat with the question")) {
                ask(question)
            }
            .padding(.top, 8)
            Text("Opens the chat with this question filled in. Nothing is sent until you tap Send there.")
                .goalFont(13)
                .foregroundStyle(ProgressTone.text2)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 12)
        }
    }

    /// Sleep has something to share: Apple Health nights or estimates.
    private var hasSleep: Bool {
        switch balance.sleep.status {
        case .scored, .needsMore: return true
        case .notTracked, .off: return false
        }
    }
}

// MARK: - Details and sources

struct BalanceDetailsPage: View {
    /// The words about a question to MUSQ only where the member can ask one.
    let asksMUSQ: Bool

    var body: some View {
        BalancePageScroll(title: String(localized: "Details and sources", comment: "Balance sheet: the row, and the title of its page, with how the Eat · Sleep · Train score is worked out and the research behind it")) {
            BalanceTextCard(texts: [
                String(localized: "Balance is half the average of your scored pillars and half the weakest. Results need all three, so lifting the weakest moves it most. It shows once two of the three are scored, and it rates what you do, never the scale."),
                String(localized: "Strong 80+ · Pretty good 65–79 · Building 45–64 · Getting going under 45. The weights and cut-offs are MUSQ's own, set from the research below; this is not a medical score.",
                       comment: "How Balance works. Strong, Pretty good, Building and Getting going are the Balance words: use the score's translations")
            ])
            BalanceTextCard(pillar: .eat, texts: [
                BalanceSettings.shared.hidesCalories
                    ? String(localized: "Protein against 90% of your plan's, and water, from your meal log or the evening check-in. Calories are hidden in your settings, so they don't count. Scores from 4 days.")
                    : String(localized: "Protein (45%) against 90% of your plan's, eating against your plan's calories (40%) and water (15%), from your meal log or the evening check-in. Scores from 4 days.")
            ])
            BalanceTextCard(pillar: .sleep, texts: [
                String(localized: "Nights long enough (80%), full from 7 h or an hour under your goal, and a steady sleep time (20%). From Apple Health, or your own estimates, which count a little less. Scores from 4 nights.")
            ])
            BalanceTextCard(pillar: .train, texts: [
                String(localized: "Showing up (60%): days trained against your weekly goal; more sessions never beat recovering. Coverage (40%): each muscle in your split, up to 6 effective sets a week for beginners, 10 intermediate, 12 advanced, or 6 on Maintain. Past about 20 sets earns nothing more.")
            ])
            BalanceTextCard(title: String(localized: "Pause this week"), texts: [
                String(localized: "Ill, traveling or on a deload? A paused week is left out of Balance and keeps your streak in Progress.")
            ])
            BalanceTextCard(texts: [
                String(localized: "Sources: Schoenfeld, Ogborn & Krieger 2017; Baz-Valle et al. 2022; Pelland et al. 2024; Bickel 2011 (training volume). Helms 2014 (protein in a cut). Nedeltcheva 2010; Lamon 2021; Spiegel 2004; Lauderdale 2008 (sleep)."),
                asksMUSQ
                    ? String(localized: "Worked out on this device each time and never saved. Sleep is read from Apple Health and stays on the device unless you include it in a question to MUSQ.")
                    : String(localized: "Worked out on this device each time and never saved. Sleep is read from Apple Health and stays on the device.")
            ])
        }
    }
}

// MARK: - Their frame

/// The column under Progress's header, which stands as low as the sheet's
/// own title.
private struct BalancePageScroll<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    @Environment(\.dsLayout) private var layout

    var body: some View {
        ScrollView(showsIndicators: false) {
            BalanceColumn { content }
        }
        .progressPage(title: title, titleLines: 2, maxWidth: BalanceSheet.maxWidth) { EmptyView() }
        .safeAreaPadding(.top, layout.value(16, 6))
    }
}
