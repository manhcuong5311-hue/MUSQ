//
//  QuickLogSheet.swift
//  GymWorkout
//
//  Logging a meal, water or a walk by voice or by typing (2026-11-22). One
//  sheet, three tabs, which are Today's own rings (`QuickLogTabs`, the
//  owner's pick "A · Ba vòng", 2026-12-24). On every tab a field reads what
//  is said or typed: its mic (iOS 26: heard on the device by `VoiceInput`,
//  nothing recorded or sent), or on older iOS the keyboard's own. What was
//  heard only fills in the form below: nothing is logged until the user
//  taps Add.
//
//  - Food (2026-11-23, owner-approved, free for everyone, no AI): say or
//    type what was eaten ("một tô phở bò tái và hai quả trứng luộc", "2
//    eggs and a bowl of rice", "200g ức gà"). A food's name alone lists the
//    food table's matches as it's typed (a tap adds one at its usual size);
//    words with amounts, calories or several foods list each food read
//    (`FoodPhraseParser`), each changeable to another table food, found in
//    the food search or typed in by hand. A food the table hasn't got is
//    typed in by hand (its name and calories, its grams if known), and a
//    food said with its calories ("phở 450 kcal") is logged with them. The
//    foods go into the meal (`MealItemsEditor`, the rows the photo scan's
//    review has), with its totals, a name (its foods' by default) and when
//    it was eaten (now by default), then "Log meal": a typed meal
//    (`MealEntry.Source.manual`) whose table foods carry the table's
//    numbers. Today's meals open in the meal editor with a tap.
//  - Water: the member's own bottles (2026-11-29, `WaterShelf`), a tap
//    logging one (press and hold for part of it, to edit it, make it the
//    default or delete it; up to six); any other amount on a slider (50 ml
//    to 1.5 L, in 50s; what's said or typed fills it in), which can be saved
//    as a bottle; and today's glasses, swipe to delete.
//  - Walk: for walks without the phone or a Watch, in minutes (100 steps a
//    minute) or steps. Kept in MUSQ's own log, never written to Apple
//    Health. Its energy is an estimate (`WalkSuggestion`), shown only and
//    never added to the calorie target; the Food page says so beside the
//    day's walking.
//
//  Every add can be undone from the toast for about five seconds. The mic
//  listens in the app's language (`VoiceInput.appLocale`).
//
//  2026-12-15, other languages: the food words follow `FoodLanguage.tag`.
//  In an app language MUSQ can't read meals in (`FoodLanguage.readsTypedMeals`:
//  not English or Vietnamese, and no phrase words for it), the Food tab has
//  no mic, no typed examples and no hint promising whole meals; a food's
//  name typed there still lists its matches. English and Vietnamese are as
//  before.
//
//  2026-11-29 (owner-approved motion, `MotionKit`): while the Food field is
//  empty and the mic is off, example meals type out and delete in turn
//  until the member types or speaks; the foods read from the words arrive
//  one after another with their calories counting up, and their total too.
//  A meal logged here ticks its row on Today's line once the sheet is down
//  (`TodayStamps`).
//
//  2026-11-29, My meals (the owner's layout "A · Thẻ ảnh", SavedMeals/):
//  on the Food tab, between the field and Today while nothing is typed, said
//  or put together, the saved meals as photo cards in a row that scrolls
//  sideways, a tap logging one (Undo in the toast takes back exactly that
//  meal); This meal can "Also save to My meals" as it's logged. The tab
//  bar's popup sends "Save a meal" here with the editor open
//  (`savesMealOnOpen`).
//

import SwiftUI
import UIKit

/// The quick log, opening on `kind`.
struct QuickLogSheet: View {
    @State private var kind: QuickLogKind
    /// The meal of the day a meal logged here goes in (2026-11-28; since
    /// 2026-12-24 a meal on Today's line); nil, the time's.
    private let slot: MealSlot?
    /// My meals' popup with nothing saved (2026-11-29): the saved meal
    /// editor opens over the Food tab as the sheet comes up.
    private let savesMealOnOpen: Bool
    /// The presenting window's tier: the sheet's own is resolved inside.
    @Environment(\.dsLayout) private var layout

    init(kind: QuickLogKind, slot: MealSlot? = nil, savesMealOnOpen: Bool = false) {
        _kind = State(initialValue: kind)
        self.slot = slot
        self.savesMealOnOpen = savesMealOnOpen
    }

    var body: some View {
        QuickLogContent(kind: $kind, slot: slot, savesMealOnOpen: savesMealOnOpen)
            .dsLayoutRoot()
            // Outside the layout root: sized by the window it opens over.
            .dsSheetSizing(.form)
            // A form sheet on iPad isn't dragged down; the phone's still is.
            .presentationDragIndicator(layout.isRegular ? .hidden : .visible)
            .presentationBackground(DS.ink)
            .presentationCornerRadius(DS.Metric.sheetRadius)
    }
}

// MARK: - Content

private struct QuickLogContent: View {
    @Binding var kind: QuickLogKind
    /// The meal of the day its meals go in; nil, the time's.
    var slot: MealSlot? = nil
    var savesMealOnOpen = false

    @Environment(DailyStore.self) private var daily
    @Environment(WorkoutStore.self) private var store
    @Environment(AppleHealth.self) private var health
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dsLayout) private var layout
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.openURL) private var openURL
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    // Voice and typing
    @State private var voice = VoiceInput()
    @State private var phrase = ""
    @State private var note: ReadNote?
    /// The examples typed in the empty Food field (2026-11-29,
    /// `showsExamples`) stop for good once the member types or speaks.
    @State private var examplesDone = false
    /// Whether the mic should be on. False once it is let go or tapped off,
    /// so a mic that only becomes ready after that stops at once.
    @State private var wantsListening = false
    /// When the finger went down on the mic, while it is down.
    @State private var pressBegan: Date?
    /// The touch began while listening: letting go stops it.
    @State private var stopsOnRelease = false
    @FocusState private var focus: QuickLogField?
    /// The keyboard is up on a phone: the tabs are one low line.
    @State private var isTyping = false

    // Water
    @State private var waterMl = 250
    /// A bottle open in the editor (2026-11-29): one on the shelf, or a new
    /// one (the shelf's "Add bottle", "Save … as a bottle").
    @State private var bottleEdit: WaterBottleEdit?
    // Walk
    @State private var walkMode: WalkMode = .minutes
    @State private var walkMinutes: Int? = 30
    @State private var walkSteps: Int? = 3_000
    /// Bumped by − and +, for the haptic.
    @State private var walkTaps = 0
    // Food
    /// What the field's words read as on the Food tab (`QuickFoodReading`).
    @State private var foodReading = QuickFoodReading.none
    /// Water or a walk said on the Food tab ("2 ly nước", "đi bộ 30
    /// phút"): it goes on its own tab, never into a meal.
    @State private var otherReading: QuickLog?
    /// Plain water read beside foods ("1 ly nước lọc và 1 tô phở"): logged
    /// as water, not as a 0 kcal food.
    @State private var waterRead: (foods: [ParsedFood], ml: Int)?
    /// What VoiceOver was last told the words read as.
    @State private var lastAnnounced: String?
    /// The foods those words hold, as the member has them now.
    @State private var drafts: [QuickFoodDraft] = []
    /// The foods new in the latest reading, in the order read (2026-11-29):
    /// their rows arrive one after another and their calories count up
    /// (`MotionKit`). A food read again, or one read anew in a row that was
    /// already there, isn't in it.
    @State private var arrivals: [UUID: Int] = [:]
    /// Drafts the member changed, kept while the words are typed around
    /// them (`QuickFoodDraft.merge`), until the words are cleared.
    @State private var changedDrafts: [QuickFoodDraft] = []
    /// Foods read and then left out, while the words up to them stay as
    /// they were.
    @State private var leftOut: [LeftOutFood] = []
    /// The words as they were when Return or the mic said they're done: a
    /// number alone then reads as calories.
    @State private var submittedWords: String?
    /// The words the last full reading was for (not one in the middle of a
    /// word).
    @State private var settledWords: String?
    /// Log meal with foods found that still need their calories.
    @State private var confirmsLogWithout = false
    /// Another tab picked with such foods found: the tab, and the question.
    @State private var switchingTo: QuickLogKind?
    @State private var confirmsSwitch = false
    /// The meal being put together, its name (empty: its foods') and when
    /// it was eaten (nil: now). Kept across the tabs until it's logged.
    @State private var mealFoods: [MealReviewFood] = []
    @State private var mealTitle = ""
    @State private var eatenAt: Date?
    /// The food search, open to add a food or to change one read.
    @State private var foodSearch: QuickFoodSearch?
    /// One of today's meals, open in the meal editor.
    @State private var editingMeal: MealEntry?
    /// Done with a meal not logged yet: log it, or let it go.
    @State private var confirmsClose = false
    /// The Food tab's words came from the mic: what they read as is said
    /// to VoiceOver once read.
    @State private var heardFood = false
    /// Bumped as foods go into the meal, for the haptic.
    @State private var foodsAdded = 0

    // My meals (2026-11-29, SavedMeals/): the editor and the manage list
    // open, THIS MEAL's "Also save to My meals", and a meal just saved here
    // (first in the row, "Add photo" on its card while it has none).
    @State private var savedMealEdit: SavedMealEdit?
    @State private var managesSavedMeals = false
    @State private var alsoSavesMeal = false
    @State private var justSavedMealID: UUID?

    @State private var lastAdd: LastAdd?
    /// Bumped on every add, for the haptic.
    @State private var addCount = 0

    /// How far in from the List's edges its cards sit, measured on the
    /// field (on every tab), so the tabs over the List line up with them.
    @State private var cardInset: CGFloat = 16

    /// A press on the mic this long is a hold: letting go stops it.
    private static let holdSeconds: TimeInterval = 0.5

    var body: some View {
        VStack(spacing: 0) {
            titleBar
            QuickLogTabs(selection: kind, isCompact: isTyping, sideInset: cardInset) { pick($0) }
                .padding(.top, 4)
                // The picked tab's shadow falls on the List.
                .zIndex(1)
                .confirmationDialog(String(localized: "Some foods found still need their calories",
                                           comment: "Quick log: Log meal tapped while foods read from the words wait for calories typed by hand"),
                                    isPresented: $confirmsSwitch, titleVisibility: .visible, presenting: switchingTo) { tab in
                    Button(String(localized: "Remove"), role: .destructive) { pick(tab, leavesOutUnready: true) }
                    Button(String(localized: "Cancel"), role: .cancel) {}
                }
            list
        }
        .dsReadable(DS.Layout.columnWidth)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .progressGround()
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 0) {
                toast
                hideKeyboard
            }
        }
        .sheet(item: $editingMeal) { meal in
            MealEditSheet(meal: meal)
                .environment(daily)
        }
        .sheet(item: $foodSearch) { search in
            MealFoodSearchSheet(locale: foodLocale, request: search.request, allowsManualFoods: true) { food in
                picked(food, for: search.draftID)
            }
        }
        .sheet(item: $bottleEdit) { edit in
            WaterBottleEditor(edit: edit)
                .environment(daily)
        }
        // My meals' editor and list (SavedMealsRow.swift); a meal saved new
        // goes first in the row.
        .savedMealSheets(edit: $savedMealEdit, manages: $managesSavedMeals) { saved in
            justSavedMealID = saved.id
        }
        // My meals' popup with nothing saved: straight into the editor.
        .task {
            guard savesMealOnOpen else { return }
            do { try await Task.sleep(for: .milliseconds(450)) } catch { return }
            savedMealEdit = .new(contextSlot: SavedMealSuggestions.targetSlot(sheetSlot: slot, meals: daily.meals))
        }
        // A swipe down doesn't drop a meal that isn't logged, or foods
        // found and not added: Done asks.
        .interactiveDismissDisabled(hasUnloggedFood)
        .task(id: lastAdd?.id) {
            guard lastAdd != nil else { return }
            // A newer add (or the Undo itself) cancels this wait; a cancelled
            // wait must not clear the newer toast.
            do { try await Task.sleep(for: .seconds(voiceOver ? 12 : 5)) } catch { return }
            withAnimation(.easeOut(duration: 0.2)) { lastAdd = nil }
        }
        // The food table and the phrase reader's index, read off the main
        // thread before the first food (a meal said on another tab too).
        .task { await Task.detached(priority: .userInitiated) { FoodPhraseParser.prepare() }.value }
        // The Food tab's words, read again a moment after each change, and
        // at once when they're done (Return, the mic).
        .task(id: kind == .food ? TypedFoodWords(text: phrase, submitted: isSubmitted) : nil) { await readFood() }
        .onChange(of: focus) { _, field in
            let typing = field != nil && !layout.isRegular
            guard typing != isTyping else { return }
            withAnimation(reduceMotion ? nil : .snappy(duration: 0.3)) { isTyping = typing }
        }
        .onChange(of: phrase) { _, words in
            // Words in, typed, pasted or heard: the examples have done their job.
            if !words.isEmpty { examplesDone = true }
            guard kind == .food else { return }
            // Newer than a mic that failed: that is old news now.
            if voice.state == .failed { voice.reset() }
            // Return in the growing field is done, not a new line; lines
            // pasted in stay apart as foods.
            if words.contains(where: \.isNewline) {
                let pressedReturn = words.last?.isNewline == true
                phrase = words.split(whereSeparator: \.isNewline)
                    .map { $0.trimmingCharacters(in: .whitespaces) }
                    .filter { !$0.isEmpty }
                    .joined(separator: ", ")
                if pressedReturn { readPhrase() }
                return
            }
            // A word on the last foods added belongs to the words before.
            if !words.isEmpty { note = nil }
        }
        // A meal emptied by its rows' remove buttons starts over: its name
        // and time go with its foods.
        .onChange(of: mealFoods.isEmpty) { _, isEmpty in
            if isEmpty {
                mealTitle = ""
                eatenAt = nil
            }
        }
        .onDisappear {
            wantsListening = false
            Task { await voice.stop() }
        }
        #if DEBUG
        .onAppear(perform: applyLaunchPreview)
        // `-water.demo editor` (2026-11-29): the bottle editor opens on the
        // default bottle once the shelf is up (`WaterDemo`).
        .task {
            guard kind == .water, WaterDemo.takeEditor() else { return }
            do { try await Task.sleep(for: .milliseconds(900)) } catch { return }
            bottleEdit = WaterBottleEdit(bottle: daily.defaultBottle, isNew: false)
        }
        #endif
        .sensoryFeedback(.success, trigger: addCount)
        .sensoryFeedback(.selection, trigger: foodsAdded)
    }

    // MARK: Frame

    private var titleBar: some View {
        SheetTitleBar(title: kind == .food && slot != nil ? slot!.title
                      : String(localized: "Quick log", comment: "Sheet title: log water, a walk or a meal"),
                      button: String(localized: "Done"), isQuiet: true) { close() }
            .overlay(alignment: .bottomTrailing) {
                // Over Done, so on iPad the question points at it.
                Color.clear
                    .frame(width: 84, height: 44)
                    .padding(.trailing, layout.value(16, 18))
                    .padding(.bottom, 6)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                    .confirmationDialog(String(localized: "This meal isn't logged yet",
                                               comment: "Quick log: closing with foods in a meal that hasn't been logged"),
                                        isPresented: $confirmsClose, titleVisibility: .visible) {
                        if pendingDraftsReady {
                            // The foods found go in with the rest.
                            Button(String(localized: "Add the foods found and log",
                                          comment: "Quick log: closing with foods read but not added; adds them to the meal and logs it")) {
                                addDrafts()
                                logMeal()
                                dismiss()
                            }
                        } else if !mealFoods.isEmpty {
                            Button(String(localized: "Log meal")) {
                                logMeal(withDrafts: false)
                                dismiss()
                            }
                        }
                        Button(String(localized: "Discard meal", comment: "Quick log: closes without logging the meal put together"),
                               role: .destructive) { dismiss() }
                        Button(String(localized: "Cancel"), role: .cancel) {}
                    }
            }
    }

    private var list: some View {
        List {
            voiceSection
            // Why a swipe down stays: the meal on the Food tab.
            if kind != .food, hasUnloggedFood { unloggedMealRow }
            switch kind {
            case .water: waterSections
            case .steps: walkSections
            case .food: foodSections
            }
        }
        .listStyle(.insetGrouped)
        .listSectionSpacing(12)
        .contentMargins(.top, 12, for: .scrollContent)
        .scrollContentBackground(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .coordinateSpace(.named(QuickLogTabs.listSpace))
        // A List of its own for each tab, so every tab opens at its top:
        // the tabs over it are picked from anywhere down the List, which
        // would otherwise keep its place. The tabs swap with a short
        // crossfade (`pick`).
        .id(kind)
        .fadesAtTop()
    }

    // MARK: Tabs

    /// The one way to switch tabs (`QuickLogTabs`, and the "meal on the
    /// Food tab" row). Foods found on the Food tab don't go with their words
    /// (2026-12-25): they go into the meal, which waits there to be logged.
    /// With some still needing their calories it asks first, and
    /// `leavesOutUnready` is the answer that lets those go.
    private func pick(_ new: QuickLogKind, leavesOutUnready: Bool = false) {
        guard new != kind else { return }
        focus = nil
        if kind == .food, hasFoodWords, !drafts.isEmpty {
            if leavesOutUnready { drafts.removeAll { !$0.isReady } }
            guard drafts.allSatisfy(\.isReady) else {
                switchingTo = new
                confirmsSwitch = true
                return
            }
            addDrafts()
        }
        // A reading belongs to the tab it filled in, and so does its phrase:
        // a new tab starts with an empty box, and a mic that's on lets go
        // of what it heard there instead of reading it on this one.
        note = nil
        phrase = ""
        clearFoodReading()
        wantsListening = false
        if voice.state == .listening || voice.state == .preparing || voice.isStopping {
            Task {
                await voice.stop()
                voice.reset()
            }
        } else {
            voice.reset()
        }
        withAnimation(.easeOut(duration: 0.15)) { kind = new }
    }

    /// On Water or Walk, with a meal on the Food tab not logged yet.
    private var unloggedMealRow: some View {
        Section {
            linkRow(String(localized: "A meal on the Food tab isn't logged yet.",
                           comment: "Quick log, Water or Walk tab: foods put together on the Food tab wait to be logged"),
                    symbol: "fork.knife", opens: true) { pick(.food) }
                .accessibilityHint(String(localized: "Opens the Food tab", comment: "VoiceOver hint: goes to the quick log's Food tab"))
        }
    }

    // MARK: Voice and typing

    private var voiceSection: some View {
        Section {
            HStack(spacing: 6) {
                phraseField
                if showsMic {
                    QuickLogMicButton(state: voice.state, onPress: micDown, onRelease: micUp,
                                      onToggle: toggleListening)
                }
            }
            .padding(.leading, 20)
            .padding(.trailing, 5)
            .frame(minHeight: 58)
            .background(RoundedRectangle(cornerRadius: 29, style: .continuous).fill(DS.surfaceRaised))
            .listRowInsets(EdgeInsets())
            .listRowSeparator(.hidden)
            // On every tab: where the cards sit, for the tabs.
            .listRowBackground(Color.clear.quickLogCardInset { cardInset = $0 })
        } footer: {
            voiceStatus
                .textCase(nil)
                .listRowInsets(SheetNote.insets)
        }
    }

    /// No in-app mic before iOS 26, or for a language without on-device
    /// dictation: the keyboard's mic fills the field instead. Nor on Food
    /// in a language MUSQ can't read meals in (2026-12-15): what it heard
    /// would only fail.
    private var showsMic: Bool {
        VoiceInput.isSupported && voice.state != .unavailable && (kind != .food || FoodLanguage.readsTypedMeals)
    }

    private var isListening: Bool {
        voice.state == .listening || voice.state == .preparing
    }

    private var phraseField: some View {
        let hasText = !phrase.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let typesExamples = showsExamples
        return HStack(spacing: 4) {
            // On Food the field grows to show a long meal said in full (a
            // Return there is read as done, in `onChange(of: phrase)`). While
            // the examples type over it, its own prompt steps aside; it stays
            // the field's VoiceOver label.
            TextField(examplePrompt, text: $phrase,
                      prompt: Text(verbatim: typesExamples ? "" : examplePrompt).foregroundStyle(ProgressTone.text3),
                      axis: kind == .food ? .vertical : .horizontal)
                .lineLimit(1...4)
                // A new field when the axis changes.
                .id(kind == .food)
                .goalFont(16.5)
                .foregroundStyle(DS.silver)
                .overlay(alignment: .leading) {
                    if typesExamples {
                        TypingPlaceholder(phrases: QuickLogText.mealExamples,
                                          paused: foodSearch != nil || editingMeal != nil || confirmsClose
                                              || savedMealEdit != nil || managesSavedMeals)
                            .goalFont(16.5)
                            .foregroundStyle(ProgressTone.text3)
                    }
                }
                .focused($focus, equals: .phrase)
                // The prompt isn't its name, and the typed examples aren't read.
                .accessibilityLabel(typesExamples ? examplePrompt : kind.tabTitle)
                // Food names, with or without their diacritics, as typed.
                .autocorrectionDisabled(kind == .food)
                .submitLabel(.done)
                .onSubmit { readPhrase() }
            if hasText {
                if kind == .food {
                    // The Food tab reads the words as they're typed: this
                    // clears them for the next food.
                    Button {
                        clearFoodWords()
                        note = nil
                        focus = .phrase
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 19))
                            .foregroundStyle(ProgressTone.faint)
                            .frame(width: 40, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(String(localized: "Clear", comment: "Quick log food: clears the words typed"))
                } else {
                    Button {
                        readPhrase()
                    } label: {
                        Image(systemName: "arrow.down.circle.fill")
                            .font(.system(size: 25))
                            .foregroundStyle(DS.silver)
                            .frame(width: 40, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(String(localized: "Fill in from this", comment: "Reads the typed phrase into the form"))
                }
            }
        }
        .padding(.vertical, 7)
        .frame(maxWidth: .infinity, minHeight: 44)
    }

    /// The Food field's typed examples (owner-approved 2026-11-29,
    /// `TypingPlaceholder`): "1 bowl of beef pho and 2 eggs", "chicken rice
    /// and iced tea", "a Greek yogurt", typed out and deleted in turn while
    /// the field is empty and the mic is off, until the member types or
    /// speaks. Not with Reduce Motion or VoiceOver: the plain prompt then.
    private var showsExamples: Bool {
        kind == .food && phrase.isEmpty && !examplesDone && !isListening && !voice.isStopping
            && !reduceMotion && !voiceOver && FoodLanguage.readsTypedMeals
    }

    private var examplePrompt: String {
        switch kind {
        case .water: return String(localized: "Say or type “2 glasses”",
                                   comment: "Quick log field example, water. The quoted words are an example to say or type; the app reads them in Vietnamese too. In another language it reads only digits and units: use one like “500 ml”")
        case .steps: return String(localized: "Say or type “walked 30 minutes”",
                                   comment: "Quick log field example, walk. The quoted words are an example to say or type; the app reads them in Vietnamese too. In another language it reads only digits and units: use one like “30 min”")
        case .food: return String(localized: "What did you eat?", comment: "Quick log Food tab: the field for what was eaten")
        }
    }

    @ViewBuilder
    private var voiceStatus: some View {
        if isListening {
            VStack(alignment: .leading, spacing: 4) {
                Text(voice.transcript.isEmpty
                     ? (voice.state == .preparing ? String(localized: "Getting the mic ready…") : String(localized: "Listening…"))
                     : voice.transcript)
                    .goalFont(17, .semibold)
                    .foregroundStyle(DS.silver)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.updatesFrequently)
                Text(pressBegan != nil && !stopsOnRelease
                     ? String(localized: "Let go when you're done.")
                     : String(localized: "Tap the mic when you're done."))
                    .goalFont(13)
                    .foregroundStyle(ProgressTone.text2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else if let note {
            statusLine(note.text, symbol: "questionmark.circle", isDone: note.filled)
        } else if kind == .food, hasFoodWords, voice.state != .failed {
            // Words in: what they read as shows below, or a word on why
            // nothing does. A mic that failed after them says so first.
            foodWordsStatus
        } else {
            switch voice.state {
            case .denied:
                VStack(alignment: .leading, spacing: 0) {
                    statusLine(String(localized: "Microphone access is off for MUSQ. Turn it on in Settings › MUSQ, or use the mic on your keyboard."),
                               symbol: "mic.slash")
                    Button {
                        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                    } label: {
                        Text("Open Settings")
                            .goalFont(14, .semibold)
                            .foregroundStyle(DS.silver)
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            case .failed:
                statusLine(String(localized: "MUSQ couldn't listen just now. Try again, or type it."), symbol: "exclamationmark.circle")
            default:
                if kind == .food, !mealFoods.isEmpty {
                    statusLine(String(localized: "Say or type another food, or log the meal below.",
                                      comment: "Quick log Food tab: under the empty field, with foods already in the meal"))
                } else if kind == .food, !FoodLanguage.readsTypedMeals {
                    // Nothing that promises whole meals MUSQ couldn't read
                    // (2026-12-15); a food's name still finds it.
                    EmptyView()
                } else if !showsMic {
                    statusLine(String(localized: "Use the mic on your keyboard."))
                } else if kind == .food {
                    statusLine(String(localized: "Heard on your \(DS.deviceNoun), not recorded",
                                      comment: "Quick log Food tab: one short line under the field with the mic; the device is iPhone or iPad. What's said is turned into words on the device itself and never recorded or sent"))
                }
            }
        }
    }

    /// Words on the Food tab that read as nothing yet: a number alone waits
    /// for Return (it may be on its way to "200g ức gà"); anything else
    /// says what works.
    @ViewBuilder
    private var foodWordsStatus: some View {
        if foodReading == .none, otherReading == nil {
            let words = phrase.trimmingCharacters(in: .whitespacesAndNewlines)
            if !words.isEmpty, words.count <= 5, words.allSatisfy({ $0.isASCII && $0.isNumber }) {
                statusLine(String(localized: "Press Return to log “\(words)” as calories, or keep typing.",
                                  comment: "Quick log Food tab: a number alone typed; Return reads it as a food's calories"),
                           symbol: "keyboard")
            } else if settledWords == words {
                // Only once these words are read in full, never mid-word.
                statusLine(String(localized: "No food found in that yet. Name one, like “phở bò” or “2 eggs”, or give its calories: “phở 450 kcal”.",
                                  comment: "Quick log Food tab: the words typed read as no food. The quoted words are examples to say or type; the app reads them in Vietnamese too"),
                           symbol: "questionmark.circle")
            }
        }
    }

    /// One small line under the field; `isDone`: what was said is in the
    /// form.
    private func statusLine(_ text: String, symbol: String? = nil, isDone: Bool = false) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            if isDone {
                ProgressMark(kind: .reached, size: 14)
            } else if let symbol {
                Image(systemName: symbol)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(ProgressTone.text2)
                    .accessibilityHidden(true)
            }
            Text(text)
                .goalFont(13)
                .foregroundStyle(ProgressTone.text2)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Mic

    private func micDown() {
        pressBegan = Date()
        if isListening {
            // A tap while listening stops it.
            stopsOnRelease = true
        } else {
            stopsOnRelease = false
            startListening()
        }
    }

    private func micUp() {
        let held = pressBegan.map { Date().timeIntervalSince($0) } ?? 0
        pressBegan = nil
        // Held: talk while pressing, read on letting go. A quick tap keeps
        // listening until the next tap.
        if stopsOnRelease || held >= Self.holdSeconds { stopListening() }
    }

    private func toggleListening() {
        if isListening { stopListening() } else { startListening() }
    }

    /// Asks for the microphone the first time (in `VoiceInput.start`), and
    /// listens in the app's language: Vietnamese words in a Vietnamese app,
    /// whatever the device's region.
    private func startListening() {
        focus = nil
        note = nil
        examplesDone = true
        wantsListening = true
        Task {
            await voice.start(locale: VoiceInput.appLocale) {
                // A call, an alarm or leaving the app cut the mic: what it
                // heard is read as after a tap; nothing heard, nothing said.
                wantsListening = false
                Task { await finishListening(saysNothingHeard: false) }
            }
            // Let go, or tapped off, while the mic was getting ready.
            if !wantsListening && voice.state == .listening { await finishListening() }
        }
    }

    private func stopListening() {
        wantsListening = false
        // Still getting ready: it never comes on.
        if voice.state == .preparing {
            Task { await voice.stop() }
            return
        }
        guard voice.state == .listening else { return }
        Task { await finishListening() }
    }

    /// Stops the mic, whatever it's doing, and reads what it heard: before
    /// a sheet opens over the quick log.
    private func stopListeningNow() async {
        wantsListening = false
        if voice.state == .listening || voice.isStopping {
            await finishListening()
        } else if voice.state == .preparing {
            await voice.stop()
        }
    }

    /// Opens a sheet once the mic has let go of what it heard, so it never
    /// listens on under the sheet.
    private func open(_ present: @escaping () -> Void) {
        guard wantsListening || isListening || voice.isStopping else {
            present()
            return
        }
        Task {
            await stopListeningNow()
            present()
        }
    }

    /// What was heard fills the field, after any words typed on the Food
    /// tab ("2 quả trứng" typed, "và một tô phở" said), and reads as done.
    /// "Nothing heard" isn't said when iOS cut the mic, or took the finger
    /// off it as the app left the screen.
    private func finishListening(saysNothingHeard: Bool = true) async {
        guard !voice.isStopping else {
            // Another stop is reading what was heard.
            await voice.stop()
            return
        }
        await voice.stop()
        let heard = voice.transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        voice.reset()
        guard !heard.isEmpty else {
            if saysNothingHeard, UIApplication.shared.applicationState == .active {
                setNote(ReadNote(text: String(localized: "Nothing heard. Hold the mic while you speak, or type it."), filled: false))
            }
            return
        }
        let typed = phrase.trimmingCharacters(in: .whitespacesAndNewlines)
        let words = kind == .food && !typed.isEmpty ? typed + ", " + heard : heard
        phrase = words
        if kind == .food { submittedWords = words }
        heardFood = kind == .food
        read(words)
    }

    // MARK: Reading

    private func readPhrase() {
        let text = phrase.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        focus = nil
        if kind == .food { submittedWords = text }
        read(text)
    }

    /// Whether the Food tab's words are done (Return, the mic) as they are.
    private var isSubmitted: Bool {
        submittedWords != nil && submittedWords == phrase.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Fills in the form from the words; never logs. The Food tab reads its
    /// words as they come (`readFood`), water and walks among them. A meal
    /// said on the Water or Walk tab moves to the Food tab, which reads it;
    /// whether it is one is read off the main thread.
    private func read(_ text: String) {
        guard kind != .food else {
            // Water or a walk, done: on its own tab, as it always went.
            if let other = waterOrWalk(text) {
                withAnimation(.easeOut(duration: 0.15)) { fill(other) }
                setNote(ReadNote(text: filledText(other), filled: true))
            }
            return
        }
        let locale = foodLocale
        let normalized = QuickLogParser.normalize(text)
        let from = kind
        let walk = QuickLogParser.detect(normalized) == .steps || (from == .steps && QuickLogParser.hasWalkAmount(text))
        let plainWater = QuickLogParser.isPlainWater(normalized)
        Task {
            let meal = !walk && !plainWater
                ? await Task.detached(priority: .userInitiated) { Self.namesMeal(text, locale: locale) }.value
                : false
            // Another tab, or other words, since.
            guard kind == from else { return }
            if meal {
                withAnimation(.easeOut(duration: 0.15)) { kind = .food }
                submittedWords = text.trimmingCharacters(in: .whitespacesAndNewlines)
                setNote(ReadNote(text: readAsFood, filled: true))
                return
            }
            guard let log = QuickLogReading.read(text, preferring: kind, walkInMinutes: walkMode == .minutes,
                                                 heightCm: heightCm) else {
                setNote(ReadNote(text: notUnderstood, filled: false))
                return
            }
            if case .food = log {
                withAnimation(.easeOut(duration: 0.15)) { kind = .food }
                submittedWords = text.trimmingCharacters(in: .whitespacesAndNewlines)
                setNote(ReadNote(text: readAsFood, filled: true))
                return
            }
            withAnimation(.easeOut(duration: 0.15)) { fill(log) }
            setNote(ReadNote(text: filledText(log), filled: true))
        }
    }

    /// Words on the Food tab that are plain water or a walk, not food: "2
    /// ly nước", "uống 1 lít nước", "500 ml", "đi bộ 30 phút".
    private func waterOrWalk(_ text: String) -> QuickLog? {
        let normalized = QuickLogParser.normalize(text)
        switch QuickLogParser.detect(normalized) {
        case .water:
            guard QuickLogParser.isPlainWater(normalized) else { return nil }
            return QuickLogParser.parse(text, as: .water, heightCm: heightCm)
        case .steps:
            return QuickLogParser.parse(text, as: .steps, heightCm: heightCm)
        case .food:
            return nil
        }
    }

    /// Words that name a meal rather than water or a walk: not plain water
    /// (drinks are food: "1 ly trà sữa", "a glass of orange juice"), and a
    /// food the table has other than water, or calories ("1 tô phở",
    /// "chicken rice 650 kcal"). Off the main thread: the reader's index is
    /// built when the sheet opens, but may not be ready yet.
    nonisolated private static func namesMeal(_ text: String, locale: String) -> Bool {
        FoodPhraseParser.parse(text, language: FoodLanguage.phraseLanguage(for: locale)).contains {
            ($0.match != nil && $0.match?.id != FoodPhraseParser.waterID) || $0.kcal != nil
        }
    }

    private var readAsFood: String {
        String(localized: "Read as food. Check the foods below, then add them to the meal.",
               comment: "Quick log: words said on the Water or Walk tab named a meal, now on the Food tab")
    }

    private func setNote(_ new: ReadNote) {
        note = new
        AccessibilityNotification.Announcement(new.text).post()
    }

    private func fill(_ log: QuickLog) {
        switch log {
        case .water(let ml):
            kind = .water
            waterMl = ml
        case .steps(let count, let minutes):
            kind = .steps
            if let minutes, count == minutes * QuickLogReading.stepsPerMinute {
                walkMode = .minutes
                walkMinutes = minutes
            } else {
                walkMode = .steps
                walkSteps = count
            }
        case .food:
            // The Food tab reads the words in the field itself.
            kind = .food
        }
    }

    private func filledText(_ log: QuickLog) -> String {
        switch log {
        case .water(let ml):
            return String(localized: "Read as \(DailyStore.litres(ml)) of water. Check it, then tap Add.",
                          comment: "Quick log: the words said or typed filled in the water amount; “Add” is the button under it (Add 750 ml)")
        case .steps(let count, let minutes):
            if let minutes, count == minutes * QuickLogReading.stepsPerMinute {
                return String(localized: "Read as a \(minutes)-minute walk. Check it, then tap Add walk.",
                              comment: "Quick log: the words filled in a walk in minutes; “Add walk” is the button under it")
            }
            return String(localized: "Read as \(count) steps. Check it, then tap Add walk.",
                          comment: "Quick log: the words filled in a walk in steps, 1 or more (“Add walk” is the button under it): Read as 3,000 steps. Check it, then tap Add walk.")
        case .food:
            return readAsFood
        }
    }

    /// Water and a walk only: the Food tab shows what its words read as.
    private var notUnderstood: String {
        switch kind {
        case .water:
            return String(localized: "MUSQ couldn't find an amount in that. Try “500 ml” or “2 glasses”.",
                          comment: "Quick log Water tab: the words held no amount. The quoted words are examples to say or type; the app reads them in Vietnamese too")
        case .steps, .food:
            return String(localized: "MUSQ couldn't find a walk in that. Try “30 minutes” or “4,000 steps”.",
                          comment: "Quick log Walk tab: the words held no walk. The quoted words are examples to say or type; the app reads them in Vietnamese too")
        }
    }

    // MARK: Water

    /// The member's bottles (2026-11-29, `WaterShelf`), a tap logging one;
    /// any other amount (the slider, filled in by what's said or typed),
    /// which can be saved as a bottle; and today's glasses.
    @ViewBuilder
    private var waterSections: some View {
        Section {
            WaterShelf(onLog: { bottle, ml in
                           addWater(ml, from: bottle, text: ml == bottle.ml ? WaterShelfText.added(bottle) : nil)
                       },
                       onEdit: { bottle in
                           open {
                               bottleEdit = bottle.map { WaterBottleEdit(bottle: $0, isNew: false) }
                                   ?? WaterBottleEdit.new(among: daily.waterBottles)
                           }
                       })
                .sheetClearRow()
        } header: {
            SheetHeading(WaterShelfText.section)
        } footer: {
            VStack(alignment: .leading, spacing: 4) {
                if !showsWaterTarget {
                    SheetNote(String(localized: "Ask your doctor how much to drink."))
                }
                SheetNote(String(localized: "Hold a bottle to log part of it or change it",
                                 comment: "Quick log water: one short line under the member's bottles; pressing and holding one opens its menu"))
            }
            .listRowInsets(EdgeInsets(top: 2, leading: 8, bottom: 0, trailing: 8))
        }
        Section {
            otherAmount
                .listRowInsets(EdgeInsets())
                .listRowBackground(DS.surfaceRaised)
        } header: {
            SheetHeading(String(localized: "Another amount", comment: "Quick log water: any amount on a slider, under the member's bottles"))
        }
        todayWaterSection
    }

    private var otherAmount: some View {
        // On a phone the button goes under them as soon as the text grows:
        // beside it the amount and "Save bottle" would be cut.
        let stacks = typeSize.isAccessibilitySize || typeSize >= .xLarge && !layout.isRegular
        let arrangement = stacks ? AnyLayout(VStackLayout(alignment: .leading, spacing: 14))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 14))
        let parts = WaterShelfText.parts(waterMl)
        return arrangement {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 12) {
                    ProgressFigure(parts.value, small: " " + parts.unit)
                        .text(size: 24 * typeSize.goalScale, small: 14.5 * typeSize.goalScale)
                        .monospacedDigit()
                        .lineLimit(1)
                        .fixedSize()
                    if savesAsBottle { saveBottleButton }
                }
                .frame(minHeight: 36)
                SheetSlider(value: $waterMl, range: DailyStore.waterAmountRange, step: 50,
                            title: String(localized: "Water amount"), spoken: DailyStore.litres(waterMl))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Button { addWater(waterMl) } label: {
                HStack(spacing: 6) {
                    Image(systemName: "plus")
                        .font(.system(size: 14, weight: .bold))
                    Text(String(localized: "Add"))
                        .goalFont(16, .semibold)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .foregroundStyle(DS.ink)
                .padding(.horizontal, 18)
                .frame(maxWidth: stacks ? .infinity : nil, minHeight: 48)
                .background(Capsule().fill(DS.silver))
                .contentShape(Capsule())
            }
            .buttonStyle(ProgressPress())
            .dsHover(.highlight, radius: 24)
            .accessibilityLabel(QuickLogText.addWater(waterMl))
        }
        .padding(EdgeInsets(top: 12, leading: 18, bottom: 12, trailing: 14))
    }

    /// The slider's amount can be a bottle: no bottle holds it and there's
    /// room for one (`WaterShelf` says when there isn't).
    private var savesAsBottle: Bool {
        WaterBottle.editorSizes.contains(waterMl) && daily.canAddBottle
            && !daily.waterBottles.contains { $0.ml == waterMl }
    }

    private var saveBottleButton: some View {
        Button {
            open { bottleEdit = WaterBottleEdit.new(ml: waterMl, among: daily.waterBottles) }
        } label: {
            Text("Save bottle", comment: "Quick log water: a small button beside the amount on the slider; opens the bottle editor with that amount as a new bottle. Keep it short")
                .goalFont(13, .semibold)
                .foregroundStyle(DS.silver)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .padding(.horizontal, 12)
                .frame(minHeight: 30)
                .background(Capsule().fill(ProgressTone.track))
                .padding(.vertical, 7)
                .contentShape(Rectangle())
                .padding(.vertical, -7)
        }
        .buttonStyle(ProgressPress())
        .accessibilityLabel(String(localized: "Save \(DailyStore.litres(waterMl)) as a bottle",
                                   comment: "Quick log water: opens the bottle editor with the slider's amount as a new bottle"))
    }

    private var todayWaterSection: some View {
        let entries = Array(daily.entries(on: Date()).reversed())
        let drunk = daily.waterDrunk(on: Date())
        return Section {
            if entries.isEmpty {
                emptyRow(String(localized: "No water logged yet today."))
            } else {
                ForEach(entries) { entry in
                    // The bottle it was logged with, as it's called now.
                    let bottle = daily.waterBottles.first { $0.id == entry.bottleID }
                    let parts = WaterShelfText.parts(entry.ml)
                    LoggedRow(title: bottle?.displayName ?? QuickLogKind.water.tabTitle, detail: time(entry.date),
                              figure: ProgressFigure(parts.value, small: " " + parts.unit)) {
                        LoggedGlyph {
                            if let bottle {
                                WaterBottleGlyph(style: bottle.style).frame(width: 25, height: 25)
                            } else {
                                StyledSymbol(name: "drop.fill", size: 17)
                            }
                        }
                    }
                    .sheetRow()
                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                        deleteButton { deleteWater(entry.id) }
                    }
                }
            }
        } header: {
            SheetHeading(String(localized: "Today"), end: drunk > 0 || showsWaterTarget ? waterTotal(drunk) : nil)
        }
    }

    /// With a heart or kidney condition the amount is the doctor's: no
    /// target unless the user set one (as Today does).
    private var showsWaterTarget: Bool {
        let limitsFluids = store.profile?.health.map { $0.has(.heartDisease) || $0.has(.kidneyDisease) } ?? false
        return !limitsFluids || daily.waterTargetOverride != nil
    }

    private func waterTotal(_ drunk: Int) -> String {
        guard showsWaterTarget else { return DailyStore.litres(drunk) }
        return String(localized: "\(DailyStore.litres(drunk)) of \(DailyStore.litres(daily.waterTarget))",
                      comment: "Water drunk today of the target: 1.25 L of 2.5 L")
    }

    /// Logs water and offers its Undo; `text` in place of the toast's own
    /// words (a whole bottle: "Added Gym bottle · 750 ml").
    private func addWater(_ ml: Int, from bottle: WaterBottle? = nil, clearsPhrase: Bool = true, text: String? = nil) {
        guard ml > 0 else { return }
        let now = Date()
        let before = Set(daily.entries(on: now).map(\.id))
        withAnimation { daily.addWater(ml, from: bottle, at: now) }
        guard let added = daily.entries(on: now).first(where: { !before.contains($0.id) }) else { return }
        showAdded(LastAdd(target: .water(added.id),
                          text: text ?? String(localized: "Added \(DailyStore.litres(ml)) of water", comment: "Quick log toast")),
                  clearsPhrase: clearsPhrase)
    }

    private func deleteWater(_ id: UUID) {
        withAnimation { daily.deleteWater(id: id) }
        if lastAdd?.target == .water(id) { lastAdd = nil }
    }

    // MARK: Walk

    @ViewBuilder
    private var walkSections: some View {
        Section {
            VStack(spacing: 20) {
                ProgressSwitch(options: walkOptions,
                               selection: Binding(get: { walkMode }, set: { switchWalkMode($0) }), onCard: true)
                walkAmount
                SheetMainButton(title: String(localized: "Add walk"), isOn: walkToAdd != nil) { addWalk() }
            }
            .padding(16)
            .sensoryFeedback(.selection, trigger: walkTaps)
            .listRowInsets(EdgeInsets())
            .listRowBackground(DS.surfaceRaised)
        } footer: {
            SheetNote(String(localized: "For walks without your phone or Watch",
                             comment: "Quick log walk: one short line under the walk to add. A phone or Watch carried along counts its own steps"))
        }
        todayWalkSection
    }

    /// Switching keeps the same walk: 30 minutes becomes 3,000 steps and back.
    private func switchWalkMode(_ mode: WalkMode) {
        guard mode != walkMode else { return }
        let pace = QuickLogReading.stepsPerMinute
        switch mode {
        case .minutes:
            if let steps = walkSteps, steps > 0 { walkMinutes = min(600, max(1, Int((Double(steps) / Double(pace)).rounded()))) }
        case .steps:
            if let minutes = walkMinutes, minutes > 0 { walkSteps = minutes * pace }
        }
        walkMode = mode
    }

    private var walkOptions: [(value: WalkMode, title: String)] {
        [(.minutes, String(localized: "Minutes", comment: "Quick log walk: entered in minutes; one of two choices side by side, keep it short")),
         (.steps, String(localized: "Steps", comment: "Journey: an action's name"))]
    }

    /// The minutes or steps, large, typed or stepped, and what they come to.
    @ViewBuilder
    private var walkAmount: some View {
        let amount = VStack(spacing: 5) {
            switch walkMode {
            case .minutes:
                QuickBigNumberField(placeholder: "30", value: $walkMinutes, unit: String(localized: "min", comment: "Minutes, short"),
                                    maxDigits: 3, focus: $focus, field: .walk,
                                    accessibilityTitle: String(localized: "Minutes walked"))
            case .steps:
                QuickBigNumberField(placeholder: "3000", value: $walkSteps, unit: String(localized: "steps", comment: "Unit after a step count"),
                                    maxDigits: 6, focus: $focus, field: .walk,
                                    accessibilityTitle: String(localized: "Steps walked"))
            }
            Text(walkPreview)
                .goalFont(14, .medium, digits: true)
                .foregroundStyle(ProgressTone.text2)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        if typeSize.isAccessibilitySize {
            VStack(spacing: 16) {
                amount
                HStack(spacing: 32) {
                    walkStep(-1)
                    walkStep(1)
                }
            }
        } else {
            HStack(spacing: 6) {
                walkStep(-1)
                amount
                walkStep(1)
            }
        }
    }

    /// − and +: five minutes, or five hundred steps; held, it goes on.
    private func walkStep(_ way: Int) -> some View {
        let isOn = way < 0 ? walkNumber > 0 : walkNumber < walkLimit
        return Button {
            let step = walkMode == .minutes ? 5 : 500
            let next = min(max(walkNumber + way * step, 0), walkLimit)
            walkTaps += 1
            withAnimation(reduceMotion ? nil : .snappy(duration: 0.2)) {
                if walkMode == .minutes { walkMinutes = next } else { walkSteps = next }
            }
        } label: {
            Image(systemName: way < 0 ? "minus" : "plus")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(DS.silver)
                .frame(width: 48, height: 48)
                .background(Circle().fill(ProgressTone.track))
                .contentShape(Circle())
        }
        .buttonStyle(ProgressPress())
        .buttonRepeatBehavior(.enabled)
        .dsHover(.highlight, radius: 24)
        .disabled(!isOn)
        .opacity(isOn ? 1 : 0.4)
        .accessibilityLabel(way < 0
                            ? String(localized: "walk.less", defaultValue: "Less", comment: "VoiceOver: the − button beside the minutes or steps of a walk")
                            : String(localized: "walk.more", defaultValue: "More", comment: "VoiceOver: the + button beside the minutes or steps of a walk"))
        .accessibilityValue(walkMode == .minutes ? String(localized: "\(walkNumber) min")
                            : String(localized: "\(walkNumber) steps", comment: "Steps today: 6,240 steps"))
    }

    private var walkNumber: Int { (walkMode == .minutes ? walkMinutes : walkSteps) ?? 0 }
    private var walkLimit: Int { walkMode == .minutes ? 600 : 100_000 }

    /// The walk the Add button would log: its steps, and its minutes when it
    /// was given in minutes.
    private var walkToAdd: (steps: Int, minutes: Int?)? {
        switch walkMode {
        case .minutes:
            guard let minutes = walkMinutes, minutes > 0, minutes <= 600 else { return nil }
            return (steps: minutes * QuickLogReading.stepsPerMinute, minutes: Optional(minutes))
        case .steps:
            guard let steps = walkSteps, steps > 0, steps <= 100_000 else { return nil }
            return (steps: steps, minutes: nil)
        }
    }

    private var walkPreview: String {
        guard let walk = walkToAdd else {
            return walkMode == .minutes ? String(localized: "Enter the minutes you walked.")
                                        : String(localized: "Enter the steps you walked.")
        }
        let kcal = weightKg.map { WalkSuggestion.walkingKcal(steps: walk.steps, heightCm: heightCm, weightKg: $0) }
        switch walkMode {
        case .minutes:
            if let kcal {
                return String(localized: "≈ \(walk.steps) steps · \(kcal) kcal",
                              comment: "Quick log walk, under the minutes: about how many steps they are (never 1) and their energy: ≈ 3,000 steps · 105 kcal")
            }
            return String(localized: "≈ \(walk.steps) steps", comment: "Quick log walk preview without a weight: the steps of a walk typed in minutes (never 1): ≈ 3,000 steps")
        case .steps:
            let minutes = max(1, Int((Double(walk.steps) / Double(QuickLogReading.stepsPerMinute)).rounded()))
            if let kcal {
                return String(localized: "≈ \(minutes) min · \(kcal) kcal",
                              comment: "Quick log walk, under the steps: about how long they take and their energy: ≈ 30 min · 105 kcal")
            }
            return String(localized: "≈ \(minutes) min of walking", comment: "Quick log walk preview without a weight")
        }
    }

    private var todayWalkSection: some View {
        let entries = Array(daily.stepEntries(on: Date()).reversed())
        let total = stepsToday
        return Section {
            if entries.isEmpty {
                emptyRow(String(localized: "No walks added today."))
            } else {
                ForEach(entries) { entry in
                    LoggedRow(title: walkTitle(entry),
                              detail: String(localized: "\(time(entry.date)) · added by you",
                                             comment: "Quick log walk: when a walk was logged, and that the member added it by hand (a phone or Watch didn't count it): 8:20 AM · added by you"),
                              figure: ProgressFigure(String(localized: "\(entry.steps) steps", comment: "Steps today: 6,240 steps"))) {
                        LoggedGlyph { StyledSymbol(name: "figure.walk", size: 18) }
                    }
                    .sheetRow()
                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                        deleteButton { deleteWalk(entry.id) }
                    }
                }
            }
        } header: {
            SheetHeading(String(localized: "Today"),
                         end: total > 0 ? String(localized: "\(total) steps", comment: "Steps today: 6,240 steps") : nil)
        } footer: {
            SheetNote(String(localized: "Walks you add stay in MUSQ",
                             comment: "Quick log walk: one short line under today's walks; they are never written to Apple Health"))
        }
    }

    /// Apple Health's steps today plus the ones added by hand.
    private var stepsToday: Int {
        (health.stepsToday ?? 0) + daily.manualSteps(on: Date())
    }

    /// "30-minute walk", or "Walk" for one given in steps.
    private func walkTitle(_ entry: StepsEntry) -> String {
        guard let minutes = entry.minutes else {
            return String(localized: "Walk", comment: "Quick log walk: a walk of today's, given in steps")
        }
        return String(localized: "\(minutes)-minute walk", comment: "Quick log walk: a walk of today's, by its length: 30-minute walk")
    }

    private func addWalk() {
        guard let walk = walkToAdd else { return }
        focus = nil
        let now = Date()
        let before = Set(daily.stepEntries(on: now).map(\.id))
        withAnimation { daily.addSteps(walk.steps, minutes: walk.minutes, at: now) }
        guard let added = daily.stepEntries(on: now).first(where: { !before.contains($0.id) }) else { return }
        showAdded(LastAdd(target: .walk(added.id),
                          text: String(localized: "Added \(walk.steps) steps", comment: "Quick log toast: the steps just added, 1 or more: Added 3,000 steps")))
    }

    private func deleteWalk(_ id: UUID) {
        withAnimation { daily.deleteSteps(id: id) }
        if lastAdd?.target == .walk(id) { lastAdd = nil }
    }

    // MARK: Food

    /// The food code's language (`FoodLanguage.tag`: "vi" or "en", or
    /// another with its own food names), for the food table's names and
    /// words.
    private var foodLocale: String { FoodLanguage.tag }

    private var hasFoodWords: Bool {
        !phrase.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Foods found on the Food tab, all with their numbers, not in the meal
    /// yet.
    private var pendingDraftsReady: Bool {
        kind == .food && hasFoodWords && !drafts.isEmpty && drafts.allSatisfy(\.isReady)
    }

    /// A meal put together and not logged, or foods found and not added:
    /// closing asks first.
    private var hasUnloggedFood: Bool {
        !mealFoods.isEmpty || (kind == .food && hasFoodWords && !drafts.isEmpty)
    }

    @ViewBuilder
    private var foodSections: some View {
        if hasFoodWords {
            if let otherReading {
                otherReadingSection(otherReading)
            } else {
                switch foodReading {
                case .none:
                    EmptyView()
                case .search(let query, let results, let hasMore):
                    foodMatchesSection(query: query, results: results, hasMore: hasMore)
                case .foods:
                    if !drafts.isEmpty || waterRead != nil { foodsReadSection }
                }
            }
        }
        if !mealFoods.isEmpty { mealSection }
        // My meals (2026-11-29, the owner's "A · Thẻ ảnh"): the saved meals as
        // photo cards, a tap logging one, while nothing is typed, said or
        // being put together.
        if !hasFoodWords, mealFoods.isEmpty, !isListening {
            SavedMealsSection(sheetSlot: slot, pinned: justSavedMealID,
                              onLogged: { entry in
                                  focus = nil
                                  showAdded(LastAdd(target: .savedMeal(entry.id),
                                                    text: String(localized: "Logged \(entry.title)", comment: "Quick log toast: Logged Chicken rice")),
                                            clearsPhrase: false)
                              },
                              onEdit: { edit in
                                  focus = nil
                                  open { savedMealEdit = edit }
                              },
                              onManage: {
                                  focus = nil
                                  open { managesSavedMeals = true }
                              })
        }
        // Opened from a meal's tile with nothing in it yet: yesterday's,
        // one tap to log again.
        if let slot, !hasFoodWords, mealFoods.isEmpty, daily.meals(on: Date(), slot: slot).isEmpty,
           let again = daily.yesterdaysMeal(slot, before: Date()) {
            sameAsYesterdaySection(again)
        }
        todayMealsSection
    }

    /// Yesterday's meal of the tile's kind, logged again as eaten now with
    /// a tap (Undo is in the toast).
    private func sameAsYesterdaySection(_ meal: MealEntry) -> some View {
        Section {
            Button {
                focus = nil
                let logged = withAnimation { daily.logAgain(meal) }
                showAdded(LastAdd(target: .meal(logged.id),
                                  text: String(localized: "Logged \(logged.title)", comment: "Quick log toast: Logged Chicken rice")),
                          clearsPhrase: false)
            } label: {
                HStack(spacing: 13) {
                    LoggedGlyph {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 16, weight: .semibold))
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Same as yesterday", comment: "Quick log: logs yesterday's breakfast (lunch, dinner, snack) again")
                            .goalFont(16, .semibold)
                            .foregroundStyle(DS.silver)
                        Text(hidesCalories ? meal.shownTitle
                             : String(localized: "\(meal.title) · \(meal.kcal.formatted()) kcal",
                                      comment: "Quick log: yesterday's meal to log again: Beef pho · 450 kcal"))
                            .goalFont(13, .medium)
                            .foregroundStyle(ProgressTone.text2)
                            .lineLimit(2)
                    }
                    .multilineTextAlignment(.leading)
                    Spacer(minLength: 8)
                    SheetPill(title: String(localized: "Log", comment: "Quick log: the button that logs yesterday's meal again"))
                        .fixedSize()
                }
                .padding(.vertical, 10)
                .frame(minHeight: 66)
                .contentShape(Rectangle())
            }
            .buttonStyle(ProgressPress())
            .accessibilityElement(children: .combine)
            .accessibilityHint(String(localized: "Logs yesterday's meal again", comment: "VoiceOver hint: Same as yesterday in the quick log"))
            .sheetRow(trailing: 14)
        }
    }

    // MARK: Food: water or a walk

    /// Water or a walk said on the Food tab: a tap adds the water at once
    /// (Undo is in the toast), or fills in the walk on its tab.
    private func otherReadingSection(_ log: QuickLog) -> some View {
        Section {
            switch log {
            case .water(let ml):
                linkRow(QuickLogText.addWaterSaid(ml), symbol: "drop.fill") { addWater(ml) }
            case .steps(let count, let minutes):
                linkRow(minutes.map { String(localized: "Fill in a \($0)-minute walk",
                                             comment: "Quick log Food tab: walk words typed; moves them to the Walk tab") }
                            ?? String(localized: "Fill in \(count) steps",
                                      comment: "Quick log Food tab: steps typed, 1 or more; moves them to the Walk tab: Fill in 3,000 steps"),
                        symbol: "figure.walk", opens: true) {
                    withAnimation(.easeOut(duration: 0.15)) { fill(log) }
                    setNote(ReadNote(text: filledText(log), filled: true))
                }
            case .food:
                EmptyView()
            }
        } footer: {
            SheetNote(String(localized: "Water and walks have tabs of their own; they don't go in a meal.",
                             comment: "Quick log Food tab: under water or walk words typed there"))
        }
    }

    // MARK: Food: a name's matches

    /// The table's best matches for a food's name, as it's typed: a tap adds
    /// one at its usual size (one piece, or one serving). More are in the
    /// food search, and a food the table hasn't got can be typed in by hand.
    private func foodMatchesSection(query: String, results: [FoodEntry], hasMore: Bool) -> some View {
        Section {
            if results.isEmpty {
                emptyRow(String(localized: "No foods match “\(query)”.", comment: "Meal scan: the food search found nothing"))
            }
            ForEach(results) { entry in
                Button {
                    // Once: a second tap on the row as it goes adds nothing.
                    guard case .search = foodReading else { return }
                    add(MealReviewFood(entry: entry, locale: foodLocale))
                } label: {
                    MealFoodResultLabel(entry: entry, locale: foodLocale)
                        .padding(.vertical, 8)
                        .contentShape(Rectangle())
                }
                .buttonStyle(ProgressPress())
                .accessibilityHint(String(localized: "Adds it to the meal", comment: "VoiceOver hint on a food in the meal scan's food search"))
                .sheetRow(leading: 16)
            }
            if hasMore {
                linkRow(String(localized: "More foods", comment: "Quick log food: opens the food search with the words typed"),
                        symbol: "magnifyingglass", opens: true) {
                    open { foodSearch = QuickFoodSearch(request: MealFoodSearchRequest(query: query)) }
                }
            }
            linkRow(String(localized: "Add “\(query)” by hand", comment: "Food search: type in a food the table hasn't got; the words searched"),
                    symbol: "square.and.pencil", opens: true) {
                open {
                    foodSearch = QuickFoodSearch(request: MealFoodSearchRequest(query: QuickFoodDraft.sentenceCased(query),
                                                                                opensByHand: true))
                }
            }
            .accessibilityHint(String(localized: "Type its calories, and its grams and macros if you know them",
                                      comment: "VoiceOver hint on adding a food by hand"))
        } header: {
            SheetHeading(String(localized: "Matching foods", comment: "Quick log food: the heading over the food table's matches for the name typed"))
        }
    }

    /// A row that does one thing: logs the water said, opens the food
    /// search or another tab.
    private func linkRow(_ title: String, symbol: String, opens: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 13) {
                LoggedGlyph { StyledSymbol(name: symbol, size: 16) }
                Text(verbatim: title)
                    .goalFont(15.5, .semibold)
                    .foregroundStyle(DS.silver)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if opens { ProgressChevron(size: 13) }
            }
            .padding(.vertical, 8)
            .frame(minHeight: 60)
            .contentShape(Rectangle())
        }
        .buttonStyle(ProgressPress())
        .sheetRow()
    }

    // MARK: Food: the foods read

    /// Each food the words hold, as it would go into the meal, and the
    /// button that adds them all; plain water read with them is water.
    private var foodsReadSection: some View {
        let ready = !drafts.isEmpty && drafts.allSatisfy(\.isReady)
        let kcal = drafts.compactMap { $0.food(locale: foodLocale)?.logged.kcal }.reduce(0, +)
        return Section {
            // By id, so a row that's going away never writes past the end.
            ForEach(drafts) { draft in
                draftRow(binding(for: draft))
                    // A food just read slides in after the one before it.
                    .arrives(order: arrivals[draft.id])
                    .sheetRow(leading: 16, trailing: 12)
            }
            if let waterRead {
                linkRow(QuickLogText.addWaterSaid(waterRead.ml), symbol: "drop.fill") { addWaterRead() }
                    .accessibilityHint(String(localized: "Water is logged as water, not in the meal.",
                                              comment: "Quick log food: plain water read with foods is logged as water"))
            }
            if !drafts.isEmpty {
                SheetMainButton(title: QuickLogText.addFoods(drafts.count), isOn: ready) { addDrafts() }
                    .padding(.vertical, 14)
                    .sheetRow(leading: 16)
            }
        } header: {
            // Their energy once every food has its calories: counting up
            // from 0 as the foods first arrive, landing with the last of
            // them, and on to each new total after.
            SheetHeading(title: String(localized: "Foods found", comment: "Quick log food: the heading over the foods read from the words typed or said")) {
                if ready {
                    CountUpText(kcal, fromZero: !arrivals.isEmpty,
                                delay: Double(max(arrivals.count - 1, 0)) * MotionKit.stagger + 0.1, duration: 0.7) { total in
                        String(localized: "\(total.formatted()) kcal", comment: "Energy eaten today: 1,240 kcal")
                    }
                }
            }
        } footer: {
            SheetNote(drafts.isEmpty
                 ? String(localized: "Water and walks have tabs of their own; they don't go in a meal.",
                          comment: "Quick log Food tab: under water or walk words typed there")
                 : drafts.contains(where: \.kcalOutOfRange)
                 ? String(localized: "A food's calories go up to 10,000 kcal.",
                          comment: "Quick log food: calories typed by hand past what a food can be")
                 : !ready
                 ? String(localized: "Type the calories of a food MUSQ didn't find, or tap its arrows to pick one from the food table.",
                          comment: "Quick log food: under the foods read, one typed in by hand still needs its calories")
                 : drafts.contains(where: { $0.entry != nil })
                 ? String(localized: "Estimates from MUSQ's food table. Tap a food to change it.",
                          comment: "Quick log food: one short line under the foods read, all ready to add")
                 : String(localized: "These will be logged with the numbers you gave. Tap the arrows to pick a food from MUSQ's food table instead.",
                          comment: "Quick log food: under foods typed in by hand or said with their calories, all ready to add"))
        }
    }

    /// A table food: the whole row opens what it could be instead. A food
    /// typed in by hand: its name, calories and grams to type, with the same
    /// choices on its arrows.
    @ViewBuilder
    private func draftRow(_ draft: Binding<QuickFoodDraft>) -> some View {
        let value = draft.wrappedValue
        if value.entry != nil, let food = value.food(locale: foodLocale) {
            Menu {
                draftMenu(value)
            } label: {
                // Just read: its calories count up as its row arrives.
                QuickFoodTableLabel(food: food, caption: value.caption, locale: foodLocale,
                                    withWords: value.parsed.grams == nil,
                                    arrivalDelay: arrivals[value.id].map { Double($0) * MotionKit.stagger })
                    .accessibilityElement(children: .combine)
            }
            .menuOrder(.fixed)
            .buttonStyle(.plain)
            .accessibilityHint(String(localized: "Shows other foods it could be",
                                      comment: "VoiceOver hint on a food read from the words, quick log"))
        } else {
            manualDraftRow(draft)
        }
    }

    private func manualDraftRow(_ draft: Binding<QuickFoodDraft>) -> some View {
        let value = draft.wrappedValue
        let name = value.displayName(locale: foodLocale)
        let isFocused = focus == .draftName(value.id)
        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 6) {
                TextField(String(localized: "Food name", comment: "Quick log food: the name of a food typed in by hand"),
                          text: draft.name)
                    .goalFont(16, .semibold)
                    .foregroundStyle(DS.silver)
                    .textInputAutocapitalization(.sentences)
                    .focused($focus, equals: .draftName(value.id))
                    .submitLabel(.next)
                    .onSubmit { focus = .draftKcal(value.id) }
                    .padding(.horizontal, 12)
                    .frame(minHeight: 44)
                    .quickFieldGround(isFocused)
                Menu {
                    draftMenu(value)
                } label: {
                    QuickFoodChangeGlyph()
                }
                .menuOrder(.fixed)
                .accessibilityLabel(String(localized: "Change \(name)",
                                           comment: "VoiceOver: the choices for a food read from the words, quick log; the food's name"))
            }
            Text(verbatim: value.caption)
                .goalFont(13)
                .foregroundStyle(ProgressTone.text2)
                .fixedSize(horizontal: false, vertical: true)
            QuickNumberRow(title: String(localized: "Calories"), value: draft.kcal,
                           unit: String(localized: "kcal", comment: "Unit: kilocalories, beside a number field"),
                           maxDigits: 5, required: true,
                           focus: $focus, field: .draftKcal(value.id),
                           accessibilityTitle: String(localized: "Calories of \(name)",
                                                      comment: "Meal editor: a food's calories, typed; the food's name"))
            QuickNumberRow(title: String(localized: "Grams", comment: "Adding a food by hand: its weight in grams, optional"),
                           value: draft.grams, unit: String(localized: "g", comment: "Unit: grams, beside a number field"),
                           maxDigits: 4, maxValue: Int(MealReviewFood.gramLimits.upperBound),
                           focus: $focus, field: .draftGrams(value.id),
                           accessibilityTitle: String(localized: "Grams of \(name)",
                                                      comment: "Meal scan: a food's exact grams, typed; the food's name"))
        }
        .padding(.vertical, 14)
    }

    /// What a food read could be instead: the parser's match and its next
    /// best from the table (with the amount each comes to), any food from the
    /// search, or one typed in by hand; or it's left out.
    @ViewBuilder
    private func draftMenu(_ draft: QuickFoodDraft) -> some View {
        let candidates = draft.candidates
        if !candidates.isEmpty {
            Section(String(localized: "From MUSQ's food table", comment: "Quick log food: the table foods a food read could be")) {
                ForEach(candidates) { entry in
                    Toggle(isOn: Binding(get: { draft.entry?.id == entry.id },
                                         set: { isOn in if isOn { choose(entry, for: draft.id) } })) {
                        Text(entry.name(foodLocale))
                        Text(verbatim: QuickLogText.amount(QuickFoodDraft.tableFood(entry, read: draft.parsed, locale: foodLocale),
                                                           locale: foodLocale, withWords: draft.parsed.grams == nil))
                    }
                }
            }
        }
        Button(String(localized: "Search foods…", comment: "Quick log food: finds another table food for a food read"),
               systemImage: "magnifyingglass") {
            open { foodSearch = QuickFoodSearch(request: MealFoodSearchRequest(query: draft.parsed.name), draftID: draft.id) }
        }
        if draft.entry != nil {
            Button(String(localized: "Type it in by hand", comment: "Quick log food: a food read, typed in with its own calories"),
                   systemImage: "square.and.pencil") {
                open {
                    foodSearch = QuickFoodSearch(request: MealFoodSearchRequest(query: QuickFoodDraft.sentenceCased(draft.parsed.name),
                                                                                opensByHand: true),
                                                 draftID: draft.id)
                }
            }
        }
        Button(String(localized: "Leave it out", comment: "Quick log food: drops a food read from the words"),
               systemImage: "minus.circle", role: .destructive) {
            leaveOut(draft)
        }
    }

    // MARK: Food: the meal

    /// The meal being put together: its name, its foods (the rows the scan's
    /// review has, Add food under them, the totals), when it was eaten, and
    /// Log meal.
    private var mealSection: some View {
        let now = Date()
        let defaultTitle = QuickLogText.mealTitle(mealFoods)
        return Section {
            VStack(alignment: .leading, spacing: 12) {
                // Empty, the name it takes from its foods shows in full, dim
                // (a placeholder wouldn't wrap); the field grows to show a
                // long name, and Return is done, not a new line.
                ZStack(alignment: .topLeading) {
                    if mealTitle.isEmpty {
                        Text(defaultTitle)
                            .goalFont(20, .bold)
                            .foregroundStyle(ProgressTone.text3)
                            .fixedSize(horizontal: false, vertical: true)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                    TextField("", text: $mealTitle, axis: .vertical)
                        .lineLimit(1...3)
                        .goalFont(20, .bold)
                        .foregroundStyle(DS.silver)
                        .textInputAutocapitalization(.sentences)
                        .focused($focus, equals: .mealTitle)
                        .submitLabel(.done)
                        .onChange(of: mealTitle) { _, title in
                            guard title.contains(where: \.isNewline) else { return }
                            mealTitle = title.filter { !$0.isNewline }
                            focus = nil
                        }
                        .accessibilityLabel(String(localized: "Meal name"))
                        .accessibilityHint(String(localized: "Left empty, it's named “\(defaultTitle)”",
                                                  comment: "VoiceOver hint on the name of a meal put together in the quick log; the name it takes from its foods"))
                }
                .frame(minHeight: 44)
                ProgressRule(inset: 0)
                // Cards, as the scan's review (owner 2026-11-28: the plain
                // rows' Add food was hard to see, foods ran together).
                MealItemsEditor(foods: $mealFoods, locale: foodLocale, style: .card)
                ProgressRule(inset: 0)
                SideOrStack {
                    Text("Eaten", comment: "Meal editor: when the meal was eaten, before a date and time")
                        .goalFont(16, .semibold)
                        .foregroundStyle(DS.silver)
                        .accessibilityHidden(true)
                    DatePicker(String(localized: "Eaten", comment: "Meal editor: when the meal was eaten, before a date and time"),
                               selection: Binding(get: { min(eatenAt ?? now, now) }, set: { eatenAt = $0 }),
                               in: ...now, displayedComponents: [.date, .hourAndMinute])
                        .datePickerStyle(.compact)
                        .labelsHidden()
                        .tint(DS.silver)
                        // Larger, its two buttons run past the card.
                        .dynamicTypeSize(...(layout.isRegular ? DynamicTypeSize.accessibility2 : .xLarge))
                }
                // Another day: the meal won't be in today's list.
                if let eatenAt, !Calendar.current.isDate(eatenAt, inSameDayAs: now) {
                    Text(String(localized: "Logs on \(eatenAt.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))), not today.",
                                comment: "Quick log: the meal put together was eaten on another day; the day: Logs on Sat, 21 Nov, not today."))
                        .goalFont(13)
                        .foregroundStyle(ProgressTone.text2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                // My meals (2026-11-29): logged and saved in one go; "In My
                // meals" for foods saved already.
                SavedMealAlsoSaveRow(isOn: $alsoSavesMeal,
                                     alreadySaved: SavedMealSuggestions.savedMeal(matching: mealFoods.map(\.logged),
                                                                                  in: daily.savedMeals))
                SheetMainButton(title: String(localized: "Log meal")) { logMeal() }
                    .padding(.top, 4)
                    .confirmationDialog(String(localized: "Some foods found still need their calories",
                                               comment: "Quick log: Log meal tapped while foods read from the words wait for calories typed by hand"),
                                        isPresented: $confirmsLogWithout, titleVisibility: .visible) {
                        Button(String(localized: "Log meal without them",
                                      comment: "Quick log: logs the meal, leaving the foods that still need calories as words")) {
                            logMeal(withDrafts: false)
                        }
                        Button(String(localized: "Cancel"), role: .cancel) {}
                    }
            }
            .padding(EdgeInsets(top: 12, leading: 16, bottom: 16, trailing: 16))
            .listRowInsets(EdgeInsets())
            .listRowBackground(DS.surfaceRaised)
        } header: {
            SheetHeading(String(localized: "This meal", comment: "Quick log food: the heading over the meal being put together, not logged yet"))
        }
    }

    // MARK: Food: today

    private var todayMealsSection: some View {
        let meals = Array(daily.meals(on: Date()).reversed())
        let eaten = daily.eaten(on: Date())
        return Section {
            if meals.isEmpty {
                emptyRow(String(localized: "No meals logged yet today."))
            } else {
                ForEach(meals) { meal in
                    // A tap opens it to change or delete; a swipe shows
                    // Delete (a meal never goes in one long swipe).
                    Button {
                        focus = nil
                        open { editingMeal = meal }
                    } label: {
                        MealListRow(meal: meal, showsEnergy: !hidesCalories)
                    }
                    .buttonStyle(ProgressPress())
                    .accessibilityHint(String(localized: "Opens it to change or delete", comment: "VoiceOver hint on a logged meal on Today"))
                    .sheetRow()
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        deleteButton { deleteMeal(meal.id) }
                    }
                }
            }
        } header: {
            SheetHeading(String(localized: "Today"),
                         end: meals.isEmpty ? nil
                         : hidesCalories ? String(localized: "\(eaten.proteinG) g protein")
                         : String(localized: "\(eaten.kcal.formatted()) kcal", comment: "Energy eaten today: 1,240 kcal"))
        }
    }

    /// The member hides calorie numbers (Balance settings).
    private var hidesCalories: Bool { BalanceSettings.shared.hidesCalories }

    // MARK: Food: actions

    /// Reads the Food tab's words a moment after the last change (at once
    /// when they're done), off the main thread; what the member changed on
    /// a food read just as before stays. Water and walks read as such. A
    /// food at the end the table hasn't got, while its word is typed, waits
    /// for a longer pause.
    private func readFood() async {
        let typed = phrase
        let words = typed.trimmingCharacters(in: .whitespacesAndNewlines)
        guard kind == .food else { return }
        guard !words.isEmpty else {
            clearFoodReading()
            return
        }
        let submitted = isSubmitted
        if !submitted {
            do { try await Task.sleep(for: .milliseconds(300)) } catch { return }
        }
        if let other = waterOrWalk(words) {
            withAnimation(.easeOut(duration: 0.15)) {
                otherReading = other
                foodReading = .none
                drafts = []
                waterRead = nil
            }
            settledWords = words
            announce(filledText(other))
            return
        }
        let locale = foodLocale
        let typing = !submitted && (typed.last?.isLetter ?? false)
        let reading = await Task.detached(priority: .userInitiated) {
            QuickFoodReading.read(words, locale: locale, submitted: submitted, typing: typing)
        }.value
        guard !Task.isCancelled else { return }
        apply(reading, words: words)
        guard typing else {
            settledWords = words
            return
        }
        do { try await Task.sleep(for: .milliseconds(900)) } catch { return }
        let whole = await Task.detached(priority: .userInitiated) {
            QuickFoodReading.read(words, locale: locale, submitted: false, typing: false)
        }.value
        guard !Task.isCancelled else { return }
        if whole != reading { apply(whole, words: words) }
        settledWords = words
    }

    private func apply(_ reading: QuickFoodReading, words: String) {
        // What the member changed waits for its food to read again.
        for draft in drafts where draft.isChanged {
            if let index = changedDrafts.firstIndex(where: { $0.id == draft.id }) {
                changedDrafts[index] = draft
            } else {
                changedDrafts.append(draft)
            }
        }
        // Foods left out stay out while the words up to them do.
        leftOut.removeAll { !words.hasPrefix($0.wordsUpToIt) }
        let before = drafts
        withAnimation(.easeOut(duration: 0.15)) {
            otherReading = nil
            foodReading = reading
            guard case .foods(let foods) = reading else {
                drafts = []
                waterRead = nil
                return
            }
            var out = leftOut.map(\.food)
            var kept = foods.filter { food in
                guard let index = out.firstIndex(of: food) else { return true }
                out.remove(at: index)
                return false
            }
            // Plain water with the foods is water, never a 0 kcal food.
            let water = kept.filter(Self.isPlainWater)
            kept.removeAll(where: Self.isPlainWater)
            let ml = water.reduce(0) { $0 + Int(($1.amountGrams ?? 250).rounded()) }
            waterRead = water.isEmpty ? nil : (water, min(max(ml, 1), 5_000))
            drafts = QuickFoodDraft.merge(kept, into: drafts, changed: changedDrafts)
        }
        // In the same update as the rows, so each new one is made arriving.
        noteArrivals(since: before)
        // A field of a row that went away lets go of the keyboard.
        switch focus {
        case .draftName(let id), .draftKcal(let id), .draftGrams(let id):
            if !drafts.contains(where: { $0.id == id }) { focus = nil }
        default:
            break
        }
        announce(readingSummary)
    }

    /// The foods a reading added after the rows already there, in the order
    /// read (2026-11-29): they arrive one after another, 0.12 s apart, their
    /// calories counting up, and the total after them. A food read again
    /// keeps its row, and one read anew where a row already was (a word
    /// typed on, "1 bowl" becoming "1 bowl of pho") changes in place, so
    /// typing a meal out never replays a row; said in one go (the mic), the
    /// foods arrive one by one. With VoiceOver they're simply there, and the
    /// reading's summary says them (`announce`).
    private func noteArrivals(since before: [QuickFoodDraft]) {
        guard !voiceOver else {
            arrivals = [:]
            return
        }
        let old = Set(before.map(\.id))
        var fresh: [UUID: Int] = [:]
        for (index, draft) in drafts.enumerated() where index >= before.count && !old.contains(draft.id) {
            fresh[draft.id] = fresh.count
        }
        arrivals = fresh
    }

    /// The table's plain water, said without calories.
    nonisolated private static func isPlainWater(_ food: ParsedFood) -> Bool {
        food.match?.id == FoodPhraseParser.waterID && food.kcal == nil && food.proteinG == nil
    }

    /// What the words read as, for VoiceOver: "2 foods found, 155 kcal", "6
    /// matching foods".
    private var readingSummary: String? {
        switch foodReading {
        case .none:
            return nil
        case .search(_, let results, _):
            return results.isEmpty
                ? String(localized: "No matching foods", comment: "VoiceOver: the food table has nothing for the name typed")
                : String(localized: "\(results.count) matching foods", comment: "VoiceOver: the food table's matches for the name typed: 6 matching foods")
        case .foods:
            guard !drafts.isEmpty else { return waterRead.map { QuickLogText.addWaterSaid($0.ml) } }
            let kcal = drafts.compactMap { $0.food(locale: foodLocale)?.logged.kcal }.reduce(0, +)
            guard drafts.allSatisfy(\.isReady) else {
                return String(localized: "\(drafts.count) foods found",
                              comment: "VoiceOver: the foods read from the words: 1 food found, 2 foods found")
            }
            // One sentence, one key (2026-12-15).
            return String(localized: "\(drafts.count) foods found, \(kcal.formatted()) kcal",
                          comment: "VoiceOver: the foods read from the words and their energy, the number as the app writes it: 1 food found, 155 kcal; 2 foods found, 1,240 kcal")
        }
    }

    /// Says a reading to VoiceOver when it changes, or once after the mic.
    private func announce(_ text: String?) {
        guard let text, heardFood || voiceOver else { return }
        guard heardFood || text != lastAnnounced else { return }
        heardFood = false
        lastAnnounced = text
        AccessibilityNotification.Announcement(text).post()
    }

    private func clearFoodReading() {
        foodReading = .none
        otherReading = nil
        waterRead = nil
        drafts = []
        arrivals = [:]
        changedDrafts = []
        leftOut = []
        submittedWords = nil
        settledWords = nil
    }

    /// A row's draft by its id, so a row that's going away never reads or
    /// writes past the end of the list; a change marks it the member's.
    private func binding(for draft: QuickFoodDraft) -> Binding<QuickFoodDraft> {
        Binding(get: { drafts.first { $0.id == draft.id } ?? draft },
                set: { changed in
                    guard let index = drafts.firstIndex(where: { $0.id == changed.id }) else { return }
                    var changed = changed
                    if changed != drafts[index] { changed.isChanged = true }
                    drafts[index] = changed
                })
    }

    /// The words up to a food's, as typed now.
    private func wordsUpTo(_ food: ParsedFood) -> String {
        let words = phrase.trimmingCharacters(in: .whitespacesAndNewlines)
        // The reader joins thousands: its "1200" may be typed "1 200".
        let typed = NSRegularExpression.escapedPattern(for: food.phrase)
            .replacingOccurrences(of: #"(\d)(?=\d{3}(?!\d))"#, with: "$1[ \u{00A0}\u{202F}'’]?", options: .regularExpression)
        guard !food.phrase.isEmpty,
              let range = words.range(of: food.phrase) ?? words.range(of: typed, options: .regularExpression)
        else { return words }
        return String(words[..<range.upperBound])
    }

    /// The plain water read with the foods, logged as water at once (Undo is
    /// in the toast); the foods' words stay.
    private func addWaterRead() {
        guard let waterRead else { return }
        leftOut += waterRead.foods.map { LeftOutFood(food: $0, wordsUpToIt: wordsUpTo($0)) }
        self.waterRead = nil
        addWater(waterRead.ml, clearsPhrase: drafts.isEmpty)
    }

    /// The words, and what they read as, cleared for the next food.
    private func clearFoodWords() {
        phrase = ""
        clearFoodReading()
    }

    /// A food into the meal: a match tapped, or one from the food search.
    private func add(_ food: MealReviewFood) {
        focus = nil
        withAnimation(.easeOut(duration: 0.2)) {
            mealFoods.append(food)
            clearFoodWords()
        }
        foodsAdded += 1
        setNote(ReadNote(text: String(localized: "Added \(food.name) to the meal. Add more, or log it.",
                                      comment: "Quick log food: a food went into the meal; its name"),
                         filled: true))
    }

    /// Every food read into the meal, once each has its numbers.
    private func addDrafts() {
        let foods = drafts.compactMap { $0.food(locale: foodLocale) }
        guard let first = foods.first, foods.count == drafts.count else { return }
        focus = nil
        withAnimation(.easeOut(duration: 0.2)) {
            mealFoods += foods
            clearFoodWords()
        }
        foodsAdded += 1
        setNote(ReadNote(text: foods.count == 1
                         ? String(localized: "Added \(first.name) to the meal. Add more, or log it.",
                                  comment: "Quick log food: a food went into the meal; its name")
                         : String(localized: "Added \(foods.count) foods to the meal. Add more, or log it.",
                                  comment: "Quick log food: the foods read went into the meal, 2 or more (one food says its name instead): Added 2 foods to the meal"),
                         filled: true))
    }

    /// A food read is this table food instead, at the amount said.
    private func choose(_ entry: FoodEntry, for draftID: UUID) {
        guard let index = drafts.firstIndex(where: { $0.id == draftID }) else { return }
        withAnimation(.easeOut(duration: 0.15)) {
            drafts[index].entry = entry
            drafts[index].isChanged = true
        }
    }

    /// From the food search: into the meal, or in place of a food read (a
    /// table food at the amount said, or one typed in by hand).
    private func picked(_ food: MealReviewFood, for draftID: UUID?) {
        guard let draftID else {
            add(food)
            return
        }
        guard let index = drafts.firstIndex(where: { $0.id == draftID }) else { return }
        if let entry = food.entry {
            drafts[index].entry = entry
            drafts[index].isChanged = true
        } else {
            drafts[index].typeIn(food)
        }
    }

    private func leaveOut(_ draft: QuickFoodDraft) {
        // A field of the row going away lets go of the keyboard first.
        switch focus {
        case .draftName(draft.id), .draftKcal(draft.id), .draftGrams(draft.id): focus = nil
        default: break
        }
        withAnimation(.easeOut(duration: 0.15)) { drafts.removeAll { $0.id == draft.id } }
        changedDrafts.removeAll { $0.id == draft.id }
        leftOut.append(LeftOutFood(food: draft.parsed, wordsUpToIt: wordsUpTo(draft.parsed)))
    }

    /// The meal as it's set: its foods with the table's numbers (or the ones
    /// typed), its name (its foods' when none is typed) and its time. Foods
    /// found and not added yet go in too (`withDrafts`); with some still
    /// needing calories, it asks first.
    private func logMeal(withDrafts: Bool = true) {
        if withDrafts, kind == .food, hasFoodWords, !drafts.isEmpty {
            guard drafts.allSatisfy(\.isReady) else {
                focus = nil
                confirmsLogWithout = true
                return
            }
            addDrafts()
        }
        guard !mealFoods.isEmpty else { return }
        focus = nil
        let typed = mealTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let title = typed.isEmpty ? QuickLogText.mealTitle(mealFoods) : typed
        let meal = MealEntry(date: min(eatenAt ?? Date(), Date()), title: title, items: mealFoods.map(\.logged),
                             source: .manual, slot: slot)
        var saved: SavedMeal?
        withAnimation {
            daily.addMeal(meal)
            // "Also save to My meals" (2026-11-29): saved under the meal's
            // name, linked to it, first in the row; not again when these
            // foods are saved already (the switch said "In My meals").
            if alsoSavesMeal, SavedMealSuggestions.savedMeal(matching: meal.items, in: daily.savedMeals) == nil,
               let logged = daily.meals.first(where: { $0.id == meal.id }) {
                saved = daily.saveMeal(logged, name: title)
            }
            mealFoods = []
            mealTitle = ""
            eatenAt = nil
        }
        alsoSavesMeal = false
        if let saved { justSavedMealID = saved.id }
        note = nil
        // Words typed for the next meal stay in the field.
        let text = saved == nil
            ? String(localized: "Logged \(title)", comment: "Quick log toast: Logged Chicken rice")
            : String(localized: "Logged \(title) · Saved to My meals",
                     comment: "Quick log toast after Log meal with Also save to My meals on: Logged Chicken rice · Saved to My meals")
        showAdded(LastAdd(target: .meal(meal.id), text: text, savedMealID: saved?.id), clearsPhrase: false)
    }

    /// Done: with a meal not logged yet, or foods found and not added, asks
    /// first.
    private func close() {
        guard hasUnloggedFood else {
            dismiss()
            return
        }
        focus = nil
        confirmsClose = true
    }

    private func deleteMeal(_ id: UUID) {
        withAnimation { daily.deleteMeal(id: id) }
        MealPhotoStore.delete(for: id)
        if lastAdd?.target == .meal(id) || lastAdd?.target == .savedMeal(id) { lastAdd = nil }
    }

    // MARK: Shared pieces

    private var heightCm: Double { store.profile?.heightCm ?? 170 }

    /// The 7-day average weigh-in, else the profile's weight; nil without
    /// either, and then no energy estimate is shown.
    private var weightKg: Double? { daily.trendWeight() ?? store.profile?.weightKg }

    private func time(_ date: Date) -> String {
        date.formatted(date: .omitted, time: .shortened)
    }

    private func emptyRow(_ text: String) -> some View {
        Text(text)
            .goalFont(15)
            .foregroundStyle(ProgressTone.text2)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
            .sheetRow(leading: 16)
    }

    private func deleteButton(_ action: @escaping () -> Void) -> some View {
        Button(role: .destructive, action: action) {
            Label(String(localized: "Delete"), systemImage: "trash")
        }
    }

    // MARK: Toast

    @ViewBuilder
    private var toast: some View {
        if let lastAdd {
            HStack(spacing: 8) {
                ProgressMark(kind: .reached, size: 17)
                Text(lastAdd.text)
                    .goalFont(14, .semibold)
                    .lineLimit(2)
                Button {
                    undo(lastAdd)
                } label: {
                    Text("Undo")
                        .goalFont(14, .bold)
                        .foregroundStyle(DS.ink)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 12)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(String(localized: "Undo: \(lastAdd.text)", comment: "VoiceOver: undo the last quick log"))
            }
            .foregroundStyle(DS.ink)
            .padding(.leading, 16)
            .padding(.trailing, 4)
            .background(Capsule().fill(DS.silver))
            .padding(.horizontal, DS.Metric.gutter)
            .padding(.bottom, 12)
            .accessibilityElement(children: .contain)
            .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }

    /// Over a phone's number pad, which has no key to put it away. Not a
    /// keyboard toolbar: its strip takes every tap across the screen, and a
    /// button standing under it doesn't work (2026-12-24).
    @ViewBuilder
    private var hideKeyboard: some View {
        if isTyping, focus?.isNumber == true {
            HStack(spacing: 0) {
                Spacer(minLength: 0)
                Button { focus = nil } label: {
                    Image(systemName: "keyboard.chevron.compact.down")
                        .font(.system(size: 17, weight: .medium))
                        .foregroundStyle(DS.silver)
                        .frame(width: 44, height: 44)
                        .background {
                            Circle().fill(DS.surfaceRaised)
                                .shadow(color: .black.opacity(0.12), radius: 8, y: 3)
                        }
                        .overlay(Circle().strokeBorder(ProgressTone.hairline, lineWidth: 1))
                        .contentShape(Circle())
                }
                .buttonStyle(ProgressPress())
                .accessibilityLabel(String(localized: "Hide keyboard"))
            }
            .padding(.trailing, cardInset)
            .padding(.bottom, 10)
            .transition(.opacity)
        }
    }

    private func showAdded(_ add: LastAdd, clearsPhrase: Bool = true) {
        withAnimation(.easeOut(duration: 0.2)) { lastAdd = add }
        addCount += 1
        // What filled the form has been logged.
        if clearsPhrase {
            note = nil
            phrase = ""
        }
        AccessibilityNotification.Announcement(add.text).post()
    }

    private func undo(_ add: LastAdd) {
        withAnimation(.easeOut(duration: 0.2)) {
            switch add.target {
            case .water(let id): daily.deleteWater(id: id)
            case .walk(let id): daily.deleteSteps(id: id)
            case .meal(let id):
                let meal = daily.meals.first { $0.id == id }
                daily.deleteMeal(id: id)
                // Logged too soon: its foods, name and time come back to the
                // meal being put together, to add to and log again.
                if let meal, mealFoods.isEmpty {
                    let foods = meal.items.map { MealReviewFood(saved: $0, mealSource: meal.source, locale: foodLocale) }
                    mealFoods = foods
                    mealTitle = meal.title == QuickLogText.mealTitle(foods) ? "" : meal.title
                    eatenAt = abs(meal.date.timeIntervalSince(add.at)) < 60 ? nil : meal.date
                }
                // Saved with it ("Also save to My meals"): the save goes
                // too, and the switch is back on for the next Log meal.
                if let saved = add.savedMealID {
                    daily.deleteSavedMeal(id: saved)
                    if justSavedMealID == saved { justSavedMealID = nil }
                    alsoSavesMeal = true
                }
            case .savedMeal(let id):
                // A card's tap (My meals): exactly that meal and its photo
                // copy, nothing back in the meal being put together.
                daily.undoMeal(id: id)
            }
            lastAdd = nil
        }
    }
}

// MARK: - State types

private enum WalkMode: Hashable {
    case minutes, steps
}

/// What the last reading of a phrase came to.
private struct ReadNote: Equatable {
    var text: String
    /// Filled in the form (true), or not understood.
    var filled: Bool
}

/// The last thing added, for the toast's Undo.
private struct LastAdd: Identifiable, Equatable {
    /// `savedMeal`: a meal logged from one of My meals' cards (2026-11-29).
    enum Target: Equatable {
        case water(UUID), walk(UUID), meal(UUID), savedMeal(UUID)
    }

    let id = UUID()
    var target: Target
    var text: String
    /// When it was added.
    var at = Date()
    /// The saved meal made with it ("Also save to My meals"), which its
    /// Undo takes back too.
    var savedMealID: UUID? = nil
}

/// The food search, open: to add a food to the meal, or in place of a food
/// read from the words (`draftID`).
private struct QuickFoodSearch: Identifiable {
    let id = UUID()
    var request: MealFoodSearchRequest
    var draftID: UUID? = nil
}

/// A food read and left out, and the words up to it as they were then: it
/// stays out while they do, and comes back when they're deleted or replaced.
private struct LeftOutFood: Equatable {
    var food: ParsedFood
    var wordsUpToIt: String
}

/// The Food tab's words, and whether they're done (Return, the mic).
/// (Named apart from `FoodWords`, a language's meal vocabulary, 2026-12-15.)
private struct TypedFoodWords: Hashable {
    var text: String
    var submitted: Bool
}

// MARK: - Launch preview (DEBUG)

#if DEBUG
/// `-quicklog.preview <mode> ["<words>"]` opens the quick log's Food tab from
/// Today's Meals, for screenshots, with no microphone: `food` with the words
/// typed and read (default "một tô phở bò tái và hai quả trứng luộc");
/// `food-search` the same for a food's name, whose matches list live
/// (default "com tam"); `food-added` with the foods read already in the meal;
/// `food-listening` the mic hearing the words. `meals` instead scrolls Today
/// to its Meals section and its ways in. Compiled out of Release.
enum QuickLogLaunchPreview: String {
    case food, foodSearch = "food-search", foodAdded = "food-added", foodListening = "food-listening", meals

    static let requested: QuickLogLaunchPreview? = {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: "-quicklog.preview") else { return nil }
        let next = index + 1 < arguments.count ? arguments[index + 1] : ""
        return QuickLogLaunchPreview(rawValue: next) ?? .food
    }()

    /// The words after the mode ("" for the empty tab), else the mode's own.
    static let words: String = {
        let arguments = ProcessInfo.processInfo.arguments
        if let index = arguments.firstIndex(of: "-quicklog.preview"), index + 2 < arguments.count,
           !arguments[index + 2].hasPrefix("-") {
            return arguments[index + 2]
        }
        return requested == .foodSearch ? "com tam" : "một tô phở bò tái và hai quả trứng luộc"
    }()

    /// Opened once a launch, not again whenever Today comes back.
    static var hasOpened = false
    private static var isTaken = false

    /// The requested preview for the first quick log of the launch; nil for
    /// every later one.
    static func takePending() -> QuickLogLaunchPreview? {
        guard !isTaken else { return nil }
        isTaken = true
        return requested
    }

    /// Scrolls the screen's tallest scroll view (Today's) so a view whose
    /// top is at `top`, in window points, sits just under the status bar.
    static func scroll(toTop top: CGFloat) {
        let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows)
        guard let window = windows.first(where: \.isKeyWindow) ?? windows.first else { return }
        var tallest: UIScrollView?
        func visit(_ view: UIView) {
            if let scroll = view as? UIScrollView, scroll.contentSize.height > scroll.bounds.height,
               scroll.contentSize.height > (tallest?.contentSize.height ?? 0) {
                tallest = scroll
            }
            view.subviews.forEach(visit)
        }
        visit(window)
        guard let scroll = tallest else { return }
        let lowest = -scroll.adjustedContentInset.top
        let highest = max(lowest, scroll.contentSize.height + scroll.adjustedContentInset.bottom - scroll.bounds.height)
        let target = scroll.contentOffset.y + top - window.safeAreaInsets.top - 12
        scroll.setContentOffset(CGPoint(x: scroll.contentOffset.x, y: min(max(target, lowest), highest)), animated: false)
    }
}

extension QuickLogContent {
    /// The launch preview's words on the Food tab, through the same paths as
    /// typing (`readFood`) and the Add button (`addDrafts`).
    fileprivate func applyLaunchPreview() {
        guard kind == .food, phrase.isEmpty, mealFoods.isEmpty, let preview = QuickLogLaunchPreview.takePending() else { return }
        let words = QuickLogLaunchPreview.words
        switch preview {
        case .food, .foodSearch:
            phrase = words
        case .foodAdded:
            apply(QuickFoodReading.read(words, locale: foodLocale), words: words)
            addDrafts()
        case .foodListening:
            if showsMic {
                wantsListening = true
                voice.previewListening(heard: words)
            }
        case .meals:
            break
        }
    }
}
#endif

// MARK: - Previews

private struct QuickLogPreview: View {
    var kind: QuickLogKind
    var device: DSPreviewDevice = .phone

    @State private var daily = DailyStore(fileURL: URL.temporaryDirectory.appending(path: "quicklog-preview-daily.json"))
    @State private var store = WorkoutStore(fileURL: URL.temporaryDirectory.appending(path: "quicklog-preview-store.json"))
    @State private var health = AppleHealth()

    var body: some View {
        QuickLogSheet(kind: kind)
            .environment(daily)
            .environment(store)
            .environment(health)
            .dsPreview(device)
    }
}

#Preview("Quick log · water") {
    QuickLogPreview(kind: .water)
}

#Preview("Quick log · walk · dark") {
    QuickLogPreview(kind: .steps)
        .preferredColorScheme(.dark)
}

#Preview("Quick log · food · iPad") {
    QuickLogPreview(kind: .food, device: .pad11Portrait750)
}
