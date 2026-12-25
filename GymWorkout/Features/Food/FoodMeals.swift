//
//  FoodMeals.swift
//  GymWorkout
//
//  The Food page's list of today's meals and the buttons at its foot
//  (2026-12-24). Breakfast, lunch, dinner, then snacks in one card: what was
//  logged, a tap away from its foods (`MealListRow`), and a meal with nothing
//  logged as a quiet row that opens the quick log for it. Logging by words is
//  free for everyone; "Scan" is Pro's, or its paywall.
//

import SwiftUI

/// What the Food page opens over itself, one at a time.
enum FoodSheet: Identifiable {
    /// The quick log's Food tab for a meal of the day; nil goes by the time.
    case log(MealSlot?)
    /// A logged meal, to change or delete.
    case edit(MealEntry)
    case macro(FoodMacro)
    case scan
    /// What a scan asks first (`AIGate`).
    case signIn, consent

    var id: String {
        switch self {
        case .log(let slot): return "log.\(slot?.rawValue ?? "")"
        case .edit(let meal): return "edit.\(meal.id.uuidString)"
        case .macro(let macro): return "macro.\(macro.rawValue)"
        case .scan: return "scan"
        case .signIn: return "signIn"
        case .consent: return "consent"
        }
    }
}

// MARK: - The meals

struct FoodMeals: View {
    var metrics: TodayMetrics
    @Binding var sheet: FoodSheet?

    @Environment(DailyStore.self) private var daily
    @Environment(\.dsLayout) private var layout
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    #if DEBUG
    /// Where the section starts on screen, for `-quicklog.preview meals`.
    @State private var previewTop: CGFloat = 0
    #endif

    var body: some View {
        let list = rows
        VStack(spacing: layout.value(10, 12)) {
            SheetHeading(String(localized: "Meals", comment: "Today: the day's logged meals"))
                .padding(.horizontal, 6)
                .padding(.top, layout.isSideBySide ? 4 : 12)
            VStack(spacing: 0) {
                ForEach(list) { row in
                    if row.id != list.first?.id { ProgressRule(inset: inset) }
                    switch row {
                    case .logged(let meal): loggedRow(meal)
                    case .empty(let slot): emptyRow(slot)
                    }
                }
            }
            .progressCard()
        }
        // The food table, then the phrase reader's index, read off the main
        // thread as the page opens: a meal opened in the editor reads the
        // table on the main thread, and the quick log reads phrases.
        .task {
            await Task.detached(priority: .userInitiated) { _ = FoodTable.shared.version }.value
            await Task.detached(priority: .utility) { FoodPhraseParser.prepare() }.value
            // Pictures of meals deleted elsewhere (the quick log) or no
            // longer in the log.
            let logged = Set(daily.meals.map(\.id))
            await Task.detached(priority: .background) { MealPhotoStore.prune(keeping: logged) }.value
        }
        #if DEBUG
        .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).minY } action: { previewTop = $0 }
        // `-mealscan.preview`: the scan sheet, or the editor on a logged
        // meal (`edit…`), opens on fixtures, which it takes itself
        // (`MealScanPreview.takePending`). `-quicklog.preview`: the quick
        // log's Food tab on words (`QuickLogLaunchPreview`), or the page
        // scrolled to this section (`meals`). The self-tests run once the
        // table and the index are read off the main thread, as in Release.
        .task {
            await Task.detached(priority: .userInitiated) { FoodPhraseParser.prepare() }.value
            MealScanPreview.checkSavedMeals()
            if let preview = QuickLogLaunchPreview.requested, !QuickLogLaunchPreview.hasOpened {
                QuickLogLaunchPreview.hasOpened = true
                if preview == .meals {
                    // Once the page has laid out; clear of its header.
                    try? await Task.sleep(for: .milliseconds(900))
                    QuickLogLaunchPreview.scroll(toTop: previewTop - layout.value(56, 70))
                } else {
                    sheet = .log(nil)
                }
                return
            }
            guard let preview = MealScanPreview.requested, !MealScanPreview.hasOpened else { return }
            MealScanPreview.hasOpened = true
            if preview.opensEditor {
                sheet = .edit(MealScanPreview.savedMeal(locale: FoodLanguage.tag))
            } else {
                sheet = .scan
            }
        }
        #endif
    }

    // MARK: Rows

    private enum Row: Identifiable {
        case logged(MealEntry)
        case empty(MealSlot)

        var id: String {
            switch self {
            case .logged(let meal): return meal.id.uuidString
            case .empty(let slot): return slot.rawValue
            }
        }
    }

    private var rows: [Row] {
        MealSlot.allCases.flatMap { slot -> [Row] in
            let logged = daily.meals(on: metrics.now, slot: slot)
            return logged.isEmpty ? [.empty(slot)] : logged.map { .logged($0) }
        }
    }

    /// From the card's edge to what its rows hold.
    private var inset: CGFloat { layout.value(14, 18) }

    /// The member hides calorie numbers (Balance settings).
    private var hidesCalories: Bool { BalanceSettings.shared.hidesCalories }

    private func loggedRow(_ meal: MealEntry) -> some View {
        // Held for its menu, a row lifts off the card with the card's own
        // ground under it.
        let lifted = RoundedRectangle(cornerRadius: 16, style: .continuous).inset(by: 3)
        return Button { sheet = .edit(meal) } label: {
            MealListRow(meal: meal, showsEnergy: !hidesCalories)
                .padding(.horizontal, inset)
                .contentShape(Rectangle())
        }
        .buttonStyle(ProgressPress())
        .background { lifted.fill(DS.surfaceRaised) }
        .dsHover(.highlight, radius: 16)
        .contentShape(.contextMenuPreview, lifted)
        .contextMenu {
            Button(String(localized: "Delete meal"), systemImage: "trash", role: .destructive) {
                withAnimation(reduceMotion ? nil : .smooth(duration: 0.3)) { daily.deleteMeal(id: meal.id) }
                MealPhotoStore.delete(for: meal.id)
            }
        }
        .accessibilityHint(String(localized: "Opens it to change or delete", comment: "VoiceOver hint on a logged meal on Today"))
    }

    private func emptyRow(_ slot: MealSlot) -> some View {
        let about = guide(slot)
        return Button { sheet = .log(slot) } label: {
            HStack(spacing: layout.value(13, 15)) {
                EmptyMealPicture(slot: slot)
                VStack(alignment: .leading, spacing: 3) {
                    Text(verbatim: slot.groupTitle)
                        .goalFont(layout.value(16, 17), .semibold)
                        .trackingEm(-0.012, size: 16)
                    if let about {
                        Text(verbatim: about)
                            .goalFont(layout.value(13, 14), .medium, digits: true)
                    }
                }
                .foregroundStyle(ProgressTone.text2)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                RoundGlyph(symbol: "plus")
            }
            .padding(.vertical, 10)
            .padding(.horizontal, inset)
            .frame(minHeight: 66)
            .contentShape(Rectangle())
        }
        .buttonStyle(ProgressPress())
        .dsHover(.highlight, radius: 16)
        .accessibilityLabel(String(localized: "\(slot.groupTitle), not logged yet", comment: "VoiceOver: a meal of the day not logged: Dinner, not logged yet"))
        .accessibilityValue(about ?? "")
        .accessibilityHint(String(localized: "Say or type what you ate", comment: "VoiceOver hint on Today's Log food"))
    }

    /// What the plan suggests for the meal. Snacks have none: as many as the
    /// member likes, or no snack at all.
    private func guide(_ slot: MealSlot) -> String? {
        guard slot != .snack, !hidesCalories, let kcal = TodaySteps.guide(slot, calories: metrics.calories) else { return nil }
        return String(localized: "About \(kcal) kcal",
                      comment: "Food page, under a meal with nothing logged yet, 'Dinner': what the plan suggests for it, 'About 670 kcal'")
    }
}

// MARK: - The buttons

/// "Scan" and "Add food" at the page's foot, for the thumb, the list fading
/// out behind them.
struct FoodAddBar: View {
    /// What the screen keeps clear under the page: the home indicator's
    /// strip, or nothing on a phone with a Home button.
    var foot: CGFloat
    /// Nil hides "Scan": the AI service isn't live.
    var scan: (() -> Void)?
    var add: () -> Void

    @Environment(\.dsLayout) private var layout
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let side: CGFloat = layout.value(16, layout.gutter)
        Group {
            if typeSize.isAccessibilitySize {
                VStack(spacing: 10) {
                    scanButton(fills: true)
                    addButton()
                }
            } else {
                // Long words on a narrow phone ("Escanear", "Adicionar
                // alimento"): both a little smaller, then the camera without
                // its word.
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 10) {
                        scanButton()
                        addButton()
                    }
                    HStack(spacing: 10) {
                        scanButton(size: 14.5)
                        addButton(size: 14.5)
                    }
                    HStack(spacing: 10) {
                        scanButton(isNamed: false)
                        addButton()
                    }
                }
            }
        }
        .dsReadable(DS.Layout.readableWidth)
        .padding(.horizontal, side)
        .padding(.top, 26)
        // At least as far from the foot of the screen as from its sides.
        .padding(.bottom, max(0, side - foot))
        .frame(maxWidth: .infinity)
        .background {
            VStack(spacing: 0) {
                LinearGradient(colors: [DS.ink.opacity(0), DS.ink], startPoint: .top, endPoint: .bottom)
                    .frame(height: 40)
                DS.ink
            }
            .ignoresSafeArea(edges: .bottom)
            .allowsHitTesting(false)
        }
    }

    @ViewBuilder
    private func scanButton(size: CGFloat = 16, isNamed: Bool = true, fills: Bool = false) -> some View {
        if let scan {
            Button(action: scan) {
                HStack(spacing: 9) {
                    symbol("camera.viewfinder", size: 22)
                    if isNamed { word(TabPrimaryAction.Mode.scan.title, size: size) }
                }
                .foregroundStyle(DS.silver)
                .padding(.leading, isNamed ? 17 : 0)
                .padding(.trailing, isNamed ? 20 : 0)
                .frame(minWidth: 56, maxWidth: fills ? .infinity : nil, minHeight: 56)
                .background {
                    Capsule().fill(DS.surfaceRaised)
                        .shadow(color: .black.opacity(0.07), radius: 9, y: 5)
                }
                .overlay(Capsule().strokeBorder(ProgressTone.hairline, lineWidth: 1))
                .contentShape(Capsule())
            }
            .buttonStyle(ProgressPress())
            .dsHover(.highlight, radius: 28)
            // Its own width first; "Add food" fills the rest.
            .layoutPriority(1)
            .accessibilityLabel(TabPrimaryAction.Mode.scan.spoken)
        }
    }

    private func addButton(size: CGFloat = 16) -> some View {
        Button(action: add) {
            HStack(spacing: 9) {
                symbol("plus", size: 17)
                word(String(localized: "Add food", comment: "Food page: the big button that logs a meal"), size: size)
            }
            .foregroundStyle(DS.ink)
            .padding(.horizontal, 17)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(Capsule().fill(DS.silver))
            .contentShape(Capsule())
        }
        .buttonStyle(ProgressPress())
        .dsHover(.highlight, radius: 28)
        .accessibilityHint(String(localized: "Say or type what you ate", comment: "VoiceOver hint on Today's Log food"))
    }

    private func symbol(_ name: String, size: CGFloat) -> some View {
        Image(systemName: name)
            .font(.system(size: size * min(typeSize.goalScale, 1.3), weight: .semibold))
            .accessibilityHidden(true)
    }

    private func word(_ title: String, size: CGFloat) -> some View {
        Text(verbatim: title)
            .goalFont(size, .semibold)
            .trackingEm(-0.014, size: size)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
    }
}
