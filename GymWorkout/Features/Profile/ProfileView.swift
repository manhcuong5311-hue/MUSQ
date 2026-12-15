//
//  ProfileView.swift
//  GymWorkout
//
//  Tab 4. The plan offer up top for anyone without a plan (Pro wherever it's
//  on sale since 2026-11-30, else Premium; `PremiumHeroCard`), the name the app
//  greets you by, the onboarding answers and the plan they add up to, the
//  settings that shape every other tab (units, experience for recovery
//  estimates, rest timer, Apple Health, Today layout, Balance, card colours), Premium and ad
//  privacy, and Help & FAQ. The totals, personal records and history live on the Muscles tab.
//
//  On iPad the same sections sit under a header that carries the name, goal
//  and plan, in two columns once the content column reaches 700pt.
//

import StoreKit
import SwiftUI

struct ProfileView: View {
    @Binding var tab: AppTab

    @Environment(WorkoutStore.self) private var store
    @Environment(Purchases.self) private var purchases
    @Environment(Ads.self) private var ads
    @Environment(Paywall.self) private var paywall
    @Environment(AppleHealth.self) private var health
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL
    @Environment(\.dsLayout) private var layout
    @AppStorage(ModelLook.storageKey) private var modelLook: ModelLook = .charcoal
    @AppStorage(ProgressChartStyle.storageKey) private var progressChartStyle: ProgressChartStyle = .auto
    /// Today on the Lock Screen and in the Dynamic Island (2026-11-28, off by default).
    @AppStorage(LiveActivitySettings.todayKey) private var todayActivityOn = false
    /// The island, Lock Screen and widget look, kept in the App Group for
    /// the widget extension; read again when Preferences opens.
    @State private var islandStyle: IslandStyle = .current
    @State private var editsProfile = false
    /// The personal preferences sheet (2026-11-28, owner: keep Settings short).
    @State private var showsPreferences = false
    /// The name as it's typed; saved when the field is left.
    @State private var nameDraft = ""
    @FocusState private var editsName: Bool
    /// The About You card's width on iPad, which decides whether its facts
    /// sit four across or two by two.
    @State private var aboutWidth: CGFloat = 0
    /// Apple's Manage Subscriptions, from a Premium subscriber's ACTIVE while
    /// Pro is on sale (`premiumStatus`).
    @State private var managesSubscription = false
    private let cardColors = CardColorPrefs()

    var body: some View {
        NavigationStack {
            ZStack {
                DS.ink.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    if layout.isRegular {
                        regularPage
                    } else {
                        VStack(alignment: .leading, spacing: 0) {
                            Text("Profile")
                                .font(.ui(28, .semibold))
                                .tracking(-0.7)
                                .foregroundStyle(DS.silver)

                            if !purchases.isPremium {
                                PremiumHeroCard()
                                    .padding(.top, 18)
                                    .transition(.opacity)
                            }
                            aboutYou
                                .padding(.top, purchases.isPremium ? 18 : 28)
                            settings
                                .padding(.top, 28)
                            if AIService.isLive {
                                AccountSection()
                                    .padding(.top, 28)
                            }
                            premiumAndPrivacy
                                .padding(.top, 28)
                            followSection
                                .padding(.top, 28)
                            legalLinks
                                .padding(.top, 12)
                        }
                        .padding(.horizontal, DS.Metric.gutter)
                        .padding(.top, 22)
                        .padding(.bottom, 24)
                        .animation(.easeOut(duration: 0.3), value: purchases.isPremium)
                    }
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                TabBarView(selection: $tab)
            }
            .statusBarScrim()
            .toolbar(.hidden, for: .navigationBar)
        }
        .tint(DS.silver)
        .sheet(isPresented: $showsPreferences) { preferencesSheet }
        .manageSubscriptionsSheet(isPresented: $managesSubscription)
        // A cancellation or plan change made there shows up here at once.
        .onChange(of: managesSubscription) { _, showing in
            if !showing { Task { await purchases.refreshEntitlements() } }
        }
        // A full-screen cover on iPhone; a page sheet on iPad that a stray
        // swipe can't close with the answers half changed.
        .dsCover(isPresented: $editsProfile) {
            OnboardingView(isEditing: true, onClose: { editsProfile = false })
                .environment(store)
                .environment(purchases)
                .environment(health)
                .dsLayoutRoot()
        }
    }

    // MARK: - iPad

    /// Two columns from a 700pt content column, one readable column below
    /// it. `DSColumns` only moves the sections between the two, so the name
    /// field keeps its focus and the hero its loaded price through a rotation
    /// or a Split View drag.
    private var regularPage: some View {
        let columns = layout.containerWidth >= 700 ? 2 : 1
        return VStack(alignment: .leading, spacing: 0) {
            header

            if !purchases.isPremium {
                PremiumHeroCard(layout: layout.isWide ? .wide : .stacked)
                    .padding(.top, 24)
                    .transition(.opacity)
            }

            DSColumns(columns: columns, spacing: 24, rowSpacing: 28) {
                // Source order is the one-column order; in two columns the
                // left takes you and your settings, the right the Train
                // colours and Premium, which keeps the two about level.
                aboutYouRegular
                    .dsColumn(0)
                settings
                    .dsColumn(0)
                if AIService.isLive {
                    AccountSection()
                        .dsColumn(1)
                }
                premiumSection
                    .dsColumn(1)
                supportSection
                    .dsColumn(0)
                followSection
                    .dsColumn(1)
                legalLinks
                    // The links belong to the card above them, not a section
                    // of their own: pulled up from the column's 28 to 12.
                    .padding(.top, -16)
                    .dsColumn(1)
            }
            .padding(.top, purchases.isPremium ? 28 : layout.sectionSpacing)
        }
        .dsReadable(columns == 2 ? 1120 : 620)
        .dsGutter()
        .padding(.top, 28)
        .padding(.bottom, 32)
        .animation(.easeOut(duration: 0.3), value: purchases.isPremium)
    }

    /// The tab title with who this is underneath, and the way into the
    /// answers beside it, where the About You eyebrow keeps it on iPhone.
    private var header: some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Profile")
                    .font(.ui(layout.text(.largeTitle), .semibold))
                    .tracking(layout.largeTitleTracking)
                    .foregroundStyle(DS.silver)
                MetaLine(text: headerMeta)
                    .lineLimit(1)
            }
            Spacer(minLength: 16)
            if store.profile != nil {
                Button { editsProfile = true } label: {
                    HStack(spacing: 7) {
                        Image(systemName: "pencil")
                            .font(.system(size: 12, weight: .semibold))
                        Text("Edit Profile")
                            .font(.ui(14, .semibold))
                    }
                    .foregroundStyle(DS.silver)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Capsule().fill(DS.silver.opacity(0.07)))
                    .overlay(Capsule().strokeBorder(DS.silver.opacity(0.10), lineWidth: 1))
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .dsHover()
            }
        }
    }

    /// "SAM · BUILD MUSCLE · FREE"
    private var headerMeta: String {
        var parts: [String] = []
        if let name = store.profile?.name, !name.isEmpty { parts.append(name.uppercased()) }
        if let goal = store.profile?.goal { parts.append(goal.title.uppercased()) }
        parts.append(purchases.isPro ? String(localized: "PRO", comment: "Plan: MUSQ Pro")
                     : purchases.isPremium ? String(localized: "PREMIUM", comment: "Plan: MUSQ Premium")
                     : String(localized: "FREE", comment: "Plan: the free version"))
        return parts.joined(separator: " · ")
    }

    @ViewBuilder
    private var aboutYouRegular: some View {
        if let profile = store.profile {
            let factColumns = aboutWidth >= 500 ? 4 : 2
            VStack(alignment: .leading, spacing: 10) {
                SectionEyebrow(text: String(localized: "ABOUT YOU"))
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 14) {
                        avatar
                        nameField
                    }
                    Hairline(opacity: 0.06)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12, alignment: .topLeading),
                                             count: factColumns),
                              alignment: .leading, spacing: 14) {
                        fact("GOAL", profile.goal.title)
                        fact("SEX", profile.sex == .unspecified ? "–" : profile.sex.title)
                        fact("HEIGHT", store.unit.height(profile.heightCm))
                        fact("WEIGHT", store.unit.total(profile.weightKg))
                    }
                    Hairline(opacity: 0.06)
                    Text(planSummary(profile))
                        .font(.ui(14))
                        .cssLineHeight(14, 1.5)
                        .foregroundStyle(DS.silver.opacity(0.55))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(18)
                .background(card)
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { aboutWidth = $0 }
            }
        }
    }

    /// The name's first letter in the avatar well, live as it's typed.
    private var avatar: some View {
        let initial = nameDraft.trimmingCharacters(in: .whitespacesAndNewlines).first.map { String($0).uppercased() }
        return ZStack {
            Circle().fill(DS.surfaceRaised)
            Circle().strokeBorder(DS.silver.opacity(0.08), lineWidth: 1)
            if let initial {
                Text(initial)
                    .font(.ui(22, .semibold))
                    .foregroundStyle(DS.silver)
            } else {
                Image(systemName: "person.fill")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(DS.silver.opacity(0.45))
            }
        }
        .frame(width: 56, height: 56)
        .accessibilityHidden(true)
    }

    /// Premium and ad privacy without the FAQ row and links, which take
    /// their own places in the columns.
    private var premiumSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionEyebrow(text: String(localized: "PREMIUM & PRIVACY"))
            premiumRows
        }
    }

    private var supportSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionEyebrow(text: String(localized: "SUPPORT"))
            faqLink
        }
    }

    // MARK: - About you

    @ViewBuilder
    private var aboutYou: some View {
        if let profile = store.profile {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline) {
                    SectionEyebrow(text: String(localized: "ABOUT YOU"))
                    Spacer()
                    Button("Edit") { editsProfile = true }
                        .font(.ui(13, .semibold))
                        .foregroundStyle(DS.silver)
                        .buttonStyle(.plain)
                }
                VStack(alignment: .leading, spacing: 12) {
                    nameField
                    Hairline(opacity: 0.06)
                    HStack(spacing: 8) {
                        fact("GOAL", profile.goal.title)
                        fact("SEX", profile.sex == .unspecified ? "–" : profile.sex.title)
                    }
                    HStack(spacing: 8) {
                        fact("HEIGHT", store.unit.height(profile.heightCm))
                        fact("WEIGHT", store.unit.total(profile.weightKg))
                    }
                    Hairline(opacity: 0.06)
                    Text(planSummary(profile))
                        .font(.ui(12.5))
                        .cssLineHeight(12.5, 1.45)
                        .foregroundStyle(DS.silver.opacity(0.55))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(DS.surfaceAlt))
            }
        }
    }

    /// What Train greets the lifter by. Saved, trimmed, when the field is
    /// left or Return is pressed; cleared, it takes the name away.
    private var nameField: some View {
        VStack(alignment: .leading, spacing: 3) {
            MetaLine(text: String(localized: "NAME"), size: layout.value(8.5, 10))
                .accessibilityHidden(true)
            TextField("Add your name", text: $nameDraft)
                .accessibilityLabel("Name")
                .font(.ui(layout.value(15, 20), .semibold))
                .foregroundStyle(DS.silver)
                .textContentType(.givenName)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .submitLabel(.done)
                .focused($editsName)
                .onSubmit(saveName)
        }
        .onAppear { nameDraft = store.profile?.name ?? "" }
        .onChange(of: nameDraft) { _, name in
            if name.count > Self.nameLimit { nameDraft = String(name.prefix(Self.nameLimit)) }
        }
        .onChange(of: editsName) { _, editing in if !editing { saveName() } }
        .onDisappear(perform: saveName)
        // Leaving the app keeps the field focused, so nothing above runs;
        // save before it can be closed.
        .onChange(of: scenePhase) { _, phase in if phase != .active { saveName() } }
    }

    /// Enough for a first name or a nickname. The Train header greets with
    /// it on one line, and longer greeting lines leave a long name out.
    private static let nameLimit = 24

    private func saveName() {
        let name = nameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        nameDraft = name
        guard store.profile != nil, (store.profile?.name ?? "") != name else { return }
        store.profile?.name = name.isEmpty ? nil : name
    }

    private func fact(_ label: String.LocalizationValue, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            MetaLine(text: label, size: layout.value(8.5, 10))
            Text(value)
                .font(.ui(layout.value(15, 17), .semibold))
                .foregroundStyle(DS.silver)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    /// "Front / Back, 3 days a week · Lower-body focus · Basic presets · walk
    /// 3,000 steps after workouts."
    private func planSummary(_ profile: UserProfile) -> String {
        let split = ProgramAdvisor.split(for: profile).title
        var parts = [profile.daysPerWeek.map {
            String(localized: "\(split), \($0) days a week", comment: "Plan summary: the split, e.g. Front / Back, 3 days a week")
        } ?? split]
        if ProgramAdvisor.isLowerFocused(profile) { parts.append(String(localized: "Lower-body focus")) }
        parts.append(String(localized: "\(store.suggestedLevel.name) presets", comment: "Plan summary, e.g. Basic presets"))
        if let walk = store.walkSuggestion {
            parts.append(String(localized: "walk \(walk.steps.formatted()) steps after workouts",
                                comment: "Plan summary, the last item after a ·, so lower case"))
        }
        return parts.joined(separator: " · ") + "."
    }

    // MARK: - Settings

    private var settings: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionEyebrow(text: String(localized: "SETTINGS"))
            VStack(spacing: 0) {
                preferencesRow
                // Nothing at all where there's no Health (some iPads).
                if health.access != .unavailable {
                    Hairline(opacity: 0.06)
                    healthSetting
                }
                Hairline(opacity: 0.06)
                balanceSetting
                Hairline(opacity: 0.06)
                notificationSetting
            }
            .padding(.horizontal, cardPadding)
            .background(card)
        }
    }

    // MARK: - Preferences sheet

    /// "Units, rest timer, model color…": the settings that only shape how
    /// MUSQ looks and behaves for this user, one row that opens them.
    private var preferencesRow: some View {
        Button { showsPreferences = true } label: {
            pushRowLabel(String(localized: "Preferences", comment: "Profile: opens the personal preferences sheet"),
                         detail: "\(store.unit.symbol) · \(store.rest.title) · \(modelLook.title)")
        }
        .buttonStyle(.plain)
        .dsHover(.highlight, radius: 12)
        .padding(.horizontal, -cardPadding)
        .accessibilityHint(String(localized: "Units, training experience, rest timer, language, model color, progress chart and Train card colors",
                                  comment: "VoiceOver hint on Profile › Preferences"))
    }

    private var preferencesSheet: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 28) {
                    generalPreferences
                    islandPreferences
                    VStack(alignment: .leading, spacing: 10) {
                        SectionEyebrow(text: String(localized: "MODEL", comment: "Preferences: the 3D model's look"))
                        modelColorSetting
                            .padding(.horizontal, cardPadding)
                            .background(card)
                    }
                    progressChartPreferences
                    cardColorSettings
                }
                .padding(.horizontal, DS.Metric.gutter)
                .padding(.top, 8)
                .padding(.bottom, 32)
                .frame(maxWidth: 640)
                .frame(maxWidth: .infinity)
            }
            .background(DS.ink.ignoresSafeArea())
            .navigationTitle(String(localized: "Preferences", comment: "Profile: opens the personal preferences sheet"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "Done")) { showsPreferences = false }
                        .fontWeight(.semibold)
                }
            }
        }
        .tint(DS.silver)
        .presentationDragIndicator(.visible)
    }

    private var generalPreferences: some View {
        @Bindable var store = store
        return VStack(alignment: .leading, spacing: 10) {
            SectionEyebrow(text: String(localized: "GENERAL", comment: "Preferences: units, experience, rest, language"))
            VStack(spacing: 0) {
                // MUSQ follows the iPhone's language (2026-11-02); iOS keeps a
                // per-app Language choice on the app's page in Settings, which
                // relaunches the app in it.
                settingRow("Language", detail: "MUSQ follows your \(DS.deviceNoun)'s language. Pick another one for MUSQ alone in Settings.") {
                    pillButton(L10n.currentLanguageName.uppercased()) {
                        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                    }
                }
                Hairline(opacity: 0.06)
                settingRow("Units", detail: "Switching only changes how weights and body measurements are shown.") {
                    MonoSegmentedControl(
                        options: WeightUnit.allCases.map { ($0, $0.symbol.uppercased()) },
                        selection: $store.unit,
                        fontSize: 10,
                        itemPaddingH: layout.value(13, 15),
                        itemPaddingV: 7
                    )
                }
                Hairline(opacity: 0.06)
                settingRow("Training experience", detail: "Sets how long recovery estimates run.") {
                    menu(selection: $store.experience, options: TrainingExperience.allCases, title: \.title)
                }
                Hairline(opacity: 0.06)
                settingRow("Rest timer", detail: store.rest == .auto
                           ? "Auto: 3 min for 6 reps or fewer, 2 min up to 9, 90 s above, 1 min after holds."
                           : store.rest == .off ? "No timer after sets."
                           : "Starts when a set is marked done.") {
                    menu(selection: $store.rest, options: RestSetting.allCases, title: \.title)
                }
            }
            .padding(.horizontal, cardPadding)
            .background(card)
        }
    }

    // MARK: - Lock Screen & Dynamic Island

    /// The Today Live Activity switch (iPhone) and the look of the island,
    /// Lock Screen and widgets: three labelled options side by side.
    private var islandPreferences: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionEyebrow(text: String(localized: "LOCK SCREEN & WIDGETS",
                                        comment: "Preferences: Live Activities, Dynamic Island and widgets"))
            VStack(spacing: 0) {
                if LiveActivitySettings.isSupportedDevice {
                    settingRow(String(localized: "Today on Lock Screen & Dynamic Island",
                                      comment: "Preferences: switch for the Today Live Activity"),
                               // With Apple Health connected it leads with
                               // today's steps and has no next-workout line
                               // (2026-11-30).
                               detail: !LiveActivitySettings.areActivitiesEnabled
                               ? String(localized: "Live Activities are off for MUSQ. Turn them on in Settings › MUSQ.",
                                        comment: "Preferences: Live Activities are turned off in iOS Settings")
                               : health.access == .asked
                               ? String(localized: "Steps, water and calories, with +250 ml and Log meal buttons. A running workout always shows instead.",
                                        comment: "Preferences: what the Today Live Activity shows when Apple Health is connected (today's steps lead it)")
                               : String(localized: "Water, calories and your next workout, with +250 ml and Log meal buttons. A running workout always shows instead.",
                                        comment: "Preferences: what the Today Live Activity shows")) {
                        Toggle("", isOn: $todayActivityOn)
                            .labelsHidden()
                            .tint(DS.activation)
                    }
                    Hairline(opacity: 0.06)
                }
                VStack(alignment: .leading, spacing: layout.value(12, 14)) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Style", comment: "Preferences: the look of the Dynamic Island, Lock Screen and widgets")
                            .font(.ui(layout.value(14.5, 16), .semibold))
                            .foregroundStyle(DS.silver)
                        Text(islandStyle.detail)
                            .font(.ui(layout.value(12, 13.5)))
                            .cssLineHeight(layout.value(12, 13.5), 1.4)
                            .foregroundStyle(DS.silver.opacity(0.5))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    HStack(spacing: 8) {
                        ForEach(IslandStyle.allCases, id: \.self) { islandSwatch($0) }
                    }
                }
                .padding(.vertical, layout.value(13, 16))
            }
            .padding(.horizontal, cardPadding)
            .background(card)
        }
        .onAppear { islandStyle = .current }
        .onChange(of: todayActivityOn) { _, on in
            if on { UserDefaults.standard.set(true, forKey: LiveActivitySettings.suggestionDismissedKey) }
            LiveActivityManager.shared.todaySettingChanged()
        }
    }

    private func islandSwatch(_ style: IslandStyle) -> some View {
        let selected = islandStyle == style
        return Button {
            withAnimation(.easeOut(duration: 0.2)) { islandStyle = style }
            IslandStyle.current = style
            LiveActivityManager.shared.styleChanged()
        } label: {
            VStack(spacing: 8) {
                IslandStylePreview(style: style)
                    .frame(height: 58)
                Text(style.title)
                    .font(.ui(layout.value(11.5, 12.5), .semibold))
                    .foregroundStyle(DS.silver.opacity(selected ? 1 : 0.55))
                    .lineLimit(1)
            }
            .padding(6)
            .padding(.bottom, 2)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(DS.silver.opacity(selected ? 0.07 : 0)))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(DS.silver.opacity(selected ? 0.9 : 0.1), lineWidth: selected ? 1.5 : 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .dsHover()
        .accessibilityLabel(style.title)
        .accessibilityHint(style.detail)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    // MARK: - Apple Health

    /// Apple Health (phase 2, 2026-11-22): connecting, the goals and the
    /// plan's steps switch, pushed like Help & FAQ. "Connected" means the
    /// Health sheet was shown; HealthKit never says what was allowed.
    private var healthSetting: some View {
        NavigationLink {
            HealthSettingsView()
        } label: {
            pushRowLabel(String(localized: "Apple Health"),
                         detail: health.access == .asked
                             ? String(localized: "Connected", comment: "Apple Health status")
                             : String(localized: "Not connected", comment: "Apple Health status"))
        }
        .buttonStyle(.plain)
        .dsHover(.highlight, radius: 12)
        .padding(.horizontal, -cardPadding)
    }

    // MARK: - Balance

    /// Balance (2026-11-22): the card's look, whether it's on Today, what
    /// counts, its reminders and pausing a week, pushed like Apple Health.
    /// "Bars · On Today".
    private var balanceSetting: some View {
        let balance = BalanceSettings.shared
        return NavigationLink {
            BalanceSettingsView()
        } label: {
            pushRowLabel(String(localized: "Balance"),
                         detail: "\(balance.style.title) · \(BalanceSettingsView.placement(balance.showsOnToday))")
        }
        .buttonStyle(.plain)
        .dsHover(.highlight, radius: 12)
        .padding(.horizontal, -cardPadding)
    }

    /// Notifications (2026-11-27): the nudges, one switch per kind, and
    /// what friends set off (2026-12-14).
    private var notificationSetting: some View {
        NavigationLink {
            NotificationSettingsView()
        } label: {
            pushRowLabel(String(localized: "Notifications"),
                         detail: String(localized: "Nudges and friends", comment: "Notification settings header: the two groups of switches below"))
        }
        .buttonStyle(.plain)
        .dsHover(.highlight, radius: 12)
        .padding(.horizontal, -cardPadding)
    }

    /// A row that pushes a settings screen: its name, where it stands, and a
    /// chevron. Spans the card, so the whole row hovers and takes the tap.
    private func pushRowLabel(_ title: String, detail: String) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.ui(layout.value(14.5, 16), .semibold))
                    .foregroundStyle(DS.silver)
                Text(detail)
                    .font(.ui(layout.value(12, 13.5)))
                    .foregroundStyle(DS.silver.opacity(0.5))
            }
            Spacer(minLength: 8)
            Image(systemName: "chevron.right")
                .font(.system(size: layout.value(11, 12), weight: .semibold))
                .foregroundStyle(DS.silver.opacity(0.28))
                .accessibilityHidden(true)
        }
        .padding(.horizontal, cardPadding)
        .padding(.vertical, layout.value(13, 16))
        .contentShape(Rectangle())
    }

    // MARK: - Model color

    /// The lifter the Model color preview shows.
    private static let lookPreview = SampleData.exercises
        .first { $0.name == "Back Squat" }
        .flatMap { SampleData.model(for: $0) }

    /// The four looks side by side, a tap picks one, and a live lifter under
    /// them shows it at once.
    private var modelColorSetting: some View {
        VStack(alignment: .leading, spacing: layout.value(12, 14)) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Model color")
                    .font(.ui(layout.value(14.5, 16), .semibold))
                    .foregroundStyle(DS.silver)
                Text(modelLook.detail)
                    .font(.ui(layout.value(12, 13.5)))
                    .cssLineHeight(layout.value(12, 13.5), 1.4)
                    .foregroundStyle(DS.silver.opacity(0.5))
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 6) {
                ForEach(ModelLook.allCases) { lookSwatch($0) }
            }
            if let preview = Self.lookPreview {
                Viewport(slot: "", model: preview.resource, framing: preview.framing,
                         speed: preview.speed, cornerRadius: 14)
                    .frame(height: layout.value(300, 360))
            }
        }
        .padding(.vertical, layout.value(13, 16))
    }

    private func lookSwatch(_ look: ModelLook) -> some View {
        let selected = modelLook == look
        return Button {
            withAnimation(.easeOut(duration: 0.2)) { modelLook = look }
        } label: {
            VStack(spacing: 7) {
                Circle()
                    .fill(look.groundInner)
                    .overlay(Circle().fill(look.swatch).padding(7))
                    .frame(width: 34, height: 34)
                    .padding(3)
                    .overlay(Circle().strokeBorder(DS.silver.opacity(selected ? 1 : 0.12),
                                                   lineWidth: selected ? 2 : 1))
                Text(look.title)
                    .font(.ui(layout.value(11, 12), .semibold))
                    .foregroundStyle(DS.silver.opacity(selected ? 1 : 0.55))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(DS.silver.opacity(selected ? 0.07 : 0)))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .dsHover()
        .accessibilityLabel(look.title)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    // MARK: - Card colors

    /// The Train tab's card edges: which show, when green starts over, and
    /// the colours themselves.
    // MARK: - Progress chart

    /// The chart under each exercise's sets (2026-12-07): the three looks the
    /// owner kept, side by side, and Auto, which takes a new one each week.
    private var progressChartPreferences: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionEyebrow(text: String(localized: "PROGRESS CHART",
                                        comment: "Preferences: the chart under each exercise's sets on the Train list"))
            VStack(alignment: .leading, spacing: layout.value(12, 14)) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Style", comment: "Preferences: the look of the progress chart under each exercise's sets")
                        .font(.ui(layout.value(14.5, 16), .semibold))
                        .foregroundStyle(DS.silver)
                    Text(progressChartStyle.detail)
                        .font(.ui(layout.value(12, 13.5)))
                        .cssLineHeight(layout.value(12, 13.5), 1.4)
                        .foregroundStyle(DS.silver.opacity(0.5))
                        .fixedSize(horizontal: false, vertical: true)
                }
                HStack(spacing: 8) {
                    ForEach(ProgressChartStyle.allCases) { chartSwatch($0) }
                }
            }
            .padding(.vertical, layout.value(13, 16))
            .padding(.horizontal, cardPadding)
            .background(card)
        }
    }

    private func chartSwatch(_ style: ProgressChartStyle) -> some View {
        let selected = progressChartStyle == style
        return Button {
            withAnimation(.easeOut(duration: 0.2)) { progressChartStyle = style }
        } label: {
            VStack(spacing: 8) {
                ProgressChartStylePreview(style: style)
                    .frame(height: 46)
                Text(style.title)
                    .font(.ui(layout.value(11.5, 12.5), .semibold))
                    .foregroundStyle(DS.silver.opacity(selected ? 1 : 0.55))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .padding(6)
            .padding(.bottom, 2)
            .frame(maxWidth: .infinity)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(DS.silver.opacity(selected ? 0.07 : 0)))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(DS.silver.opacity(selected ? 0.9 : 0.1), lineWidth: selected ? 1.5 : 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .dsHover()
        .accessibilityLabel(style.title)
        .accessibilityHint(style.detail)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var cardColorSettings: some View {
        let reset = cardColors.reset
        return VStack(alignment: .leading, spacing: 10) {
            SectionEyebrow(text: String(localized: "TRAIN CARD COLORS"))
            VStack(spacing: 0) {
                settingRow(String(localized: "Card colors"), detail: cardColorDetail) {
                    menu(selection: cardColors.$mode, options: CardColorMode.allCases, title: \.title)
                }
                if cardColors.mode != .off {
                    Hairline(opacity: 0.06)
                    settingRow("Green starts over", detail: reset == .weekly
                               ? "Each new week, every group not trained yet that week turns green."
                               : "Once every group in your split has been trained, a new round starts and each turns green again as it recovers.") {
                        menu(selection: cardColors.$reset, options: TrainingRound.Reset.allCases, title: \.title)
                    }
                    ForEach(cardColors.mode.tones, id: \.self) { tone in
                        Hairline(opacity: 0.06)
                        settingRow(tone.title(reset: reset), detail: toneDetail(tone, reset: reset)) {
                            ColorPicker(tone.title(reset: reset), selection: cardColors.binding(for: tone),
                                        supportsOpacity: false)
                                .labelsHidden()
                        }
                    }
                    if cardColors.hasCustomColors {
                        Hairline(opacity: 0.06)
                        moreButton("Reset to default colors") { cardColors.resetColors() }
                    }
                }
            }
            .padding(.horizontal, cardPadding)
            .background(card)
        }
    }

    private var cardColorDetail: String {
        switch cardColors.mode {
        case .all: return cardColors.reset == .weekly
            ? String(localized: "Red while a group recovers, yellow once it's done this week, green while it's still due.")
            : String(localized: "Red while a group recovers, yellow once it's done this round, green while it's still due.")
        case .redGreen: return String(localized: "Red while a group recovers, green while it's still due.")
        case .off: return String(localized: "No colored edges on the Train tab.")
        }
    }

    private func toneDetail(_ tone: MuscleCardTone, reset: TrainingRound.Reset) -> String {
        switch tone {
        case .waiting: return String(localized: "Trained and still recovering.")
        case .recent: return reset == .weekly
            ? String(localized: "Trained this week and recovered.")
            : String(localized: "Trained this round and recovered; it waits for the rest of the round.")
        case .due: return reset == .weekly
            ? String(localized: "Not trained yet this week.")
            : String(localized: "Not trained yet this round.")
        }
    }

    // MARK: - Premium & privacy

    private var premiumAndPrivacy: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionEyebrow(text: String(localized: "PREMIUM & PRIVACY"))
            premiumRows
            faqLink
        }
    }

    // MARK: - Follow MUSQ

    /// MUSQ's social accounts at the end of the page, above the legal links
    /// (2026-11-30, owner: "link tiktok ig facebook cho vào setting cuối app
    /// cho tôi như các app khác"; picked layout B, one row of round brand
    /// icons). A tap opens the network's app when it's installed (the links
    /// are universal links), else the page in Safari.
    private var followSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionEyebrow(text: String(localized: "FOLLOW MUSQ", comment: "Profile: header over the row of MUSQ's social accounts (TikTok, Instagram, Facebook)"))
            HStack(spacing: 0) {
                ForEach(SocialAccount.allCases) { account in
                    Link(destination: account.url) {
                        VStack(spacing: 7) {
                            SocialBadge(account: account, size: layout.value(48, 54))
                            Text(verbatim: account.name)
                                .font(.ui(layout.value(11.5, 12.5), .semibold))
                                .foregroundStyle(DS.silver.opacity(0.75))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                        .frame(maxWidth: .infinity)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(account.spoken)
                    .dsHover(.highlight, radius: layout.cardRadius)
                }
            }
            .padding(.vertical, layout.value(14, 18))
            .padding(.horizontal, 6)
            .background(card)
        }
    }

    /// The plan rows. Where Pro is on sale (2026-11-30, owner: "ở setting tôi
    /// muốn hiện gói pro cơ") a member without it sees a MUSQ Pro row to
    /// upgrade, under their active Premium row when they have one (whose
    /// ACTIVE is about that plan, `premiumStatus`); a Pro member sees Pro
    /// active. Where it isn't, the one Premium row as before.
    private var premiumRows: some View {
        VStack(spacing: 0) {
            if purchases.isPro {
                settingRow(String(localized: "MUSQ Pro"), detail: premiumDetail) {
                    pillButton("ACTIVE") { paywall.show(.profile) }
                }
            } else if sellsPro {
                if purchases.isPremium {
                    settingRow(String(localized: "MUSQ Premium"), detail: premiumDetail) {
                        premiumStatus
                    }
                    Hairline(opacity: 0.06)
                }
                // The paywall opens on Pro: its first plan for a member
                // without one, the upgrade for a Premium member.
                settingRow(String(localized: "MUSQ Pro"), detail: proSummary) {
                    pillButton("UPGRADE", prominent: true) { paywall.show(.profile) }
                }
            } else {
                settingRow(String(localized: "MUSQ Premium"), detail: premiumDetail) {
                    pillButton(purchases.isPremium ? "ACTIVE" : "UPGRADE", prominent: !purchases.isPremium) {
                        paywall.show(.profile)
                    }
                }
            }
            if ads.privacyOptionsRequired {
                Hairline(opacity: 0.06)
                settingRow("Privacy choices", detail: "Change what you agreed to for ads.") {
                    pillButton("OPEN") { Task { await ads.presentPrivacyOptions() } }
                }
            }
        }
        .padding(.horizontal, cardPadding)
        .background(card)
    }

    private var faqLink: some View {
        NavigationLink {
            FAQView()
        } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Help & FAQ")
                        .font(.ui(layout.value(14.5, 16), .semibold))
                        .foregroundStyle(DS.silver)
                    Text("Premium, billing, recovery, your data, and contact.")
                        .font(.ui(layout.value(12, 13.5)))
                        .foregroundStyle(DS.silver.opacity(0.5))
                }
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.system(size: layout.value(11, 12), weight: .semibold))
                    .foregroundStyle(DS.silver.opacity(0.28))
            }
            .padding(.horizontal, cardPadding)
            .padding(.vertical, layout.value(13, 16))
            .background(card)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .dsHover(.highlight, radius: layout.cardRadius)
    }

    private var legalLinks: some View {
        HStack(spacing: layout.value(14, 18)) {
            Link("Privacy Policy", destination: AppLinks.privacy)
            Link("Terms of Use", destination: AppLinks.terms)
            Link("Support", destination: AppLinks.support)
        }
        .font(.ui(layout.value(12, 13), .semibold))
        .foregroundStyle(DS.silver.opacity(0.55))
        .padding(.horizontal, 4)
        .padding(.top, 2)
    }

    private var premiumDetail: String {
        switch purchases.activePlan {
        case Purchases.ProductID.proYearly: return String(localized: "Your Pro yearly plan is active.")
        case Purchases.ProductID.proMonthly: return String(localized: "Your Pro monthly plan is active.")
        case Purchases.ProductID.yearly: return String(localized: "Your yearly plan is active.")
        case Purchases.ProductID.monthly: return String(localized: "Your monthly plan is active.")
        case Purchases.ProductID.lifetime: return String(localized: "Lifetime. Premium is yours for good.")
        default:
            return purchases.isPro ? String(localized: "Pro is on.")
                : purchases.isPremium ? String(localized: "Premium is on.")
                // No stretches: Pro only since 2026-11-30.
                : String(localized: "Common mistakes, Preset 2 and 3, no ads.",
                         comment: "Profile, the MUSQ Premium row without a plan: what Premium adds, in short")
        }
    }

    /// Pro is sold here as on the paywall (`PremiumView.showsPro`): with the
    /// AI live, unless the App Store answered without Pro's plans.
    private var sellsPro: Bool { AIService.isLive && purchases.sellsPro }

    /// A Premium member's ACTIVE above the MUSQ Pro row: their own plan, not
    /// another way into the paywall, which for them is Pro's upgrade, the
    /// MUSQ Pro row's UPGRADE (review, 2026-11-30: both pills opened the
    /// same Pro offer, so a tap meant to see or manage the plan landed on
    /// an upsell). A Premium subscription opens Apple's Manage
    /// Subscriptions; lifetime, or a plan not on record, has nothing to
    /// manage, so its ACTIVE is a label.
    @ViewBuilder
    private var premiumStatus: some View {
        if [Purchases.ProductID.yearly, Purchases.ProductID.monthly].contains(purchases.activePlan ?? "") {
            pillButton("ACTIVE") { managesSubscription = true }
                .accessibilityHint(String(localized: "Opens your subscription in the App Store",
                                          comment: "VoiceOver hint: Profile, the ACTIVE pill on a Premium subscriber's MUSQ Premium row opens Apple's Manage Subscriptions"))
        } else {
            pillLabel(String(localized: "ACTIVE", comment: "Profile: the pill on a plan row whose plan is on (shown in capitals)"),
                      prominent: false)
        }
    }

    /// The MUSQ Pro row's line for a member without Pro, at Pro's own
    /// allowances (`Purchases.Tier.pro.ai`), so it never says more than
    /// the server gives.
    private var proSummary: String {
        let pro = Purchases.Tier.pro.ai
        return String(localized: "Everything in Premium, plus stretches, \(pro?.mealScansPerDay ?? 0) meal scans and \(pro?.chatPerDay ?? 0) questions a day.",
                      comment: "Profile, the MUSQ Pro row for a member without Pro: what Pro has in one line, e.g. Everything in Premium, plus stretches, 20 meal scans and 30 questions a day.")
    }

    // MARK: - Pieces

    /// Every settings card: 16pt corners and 14pt sides on iPhone, the
    /// tier's 20 and 18 on iPad.
    private var card: some View {
        RoundedRectangle(cornerRadius: layout.cardRadius, style: .continuous).fill(DS.surfaceAlt)
    }

    private var cardPadding: CGFloat { layout.value(14, 18) }

    /// A small capsule action; prominent (silver) when it's an offer. A
    /// literal title is localized; a String (the language's own name) shows
    /// as given.
    private func pillButton(_ title: String.LocalizationValue, prominent: Bool = false,
                            action: @escaping () -> Void) -> some View {
        pillButton(String(localized: title), prominent: prominent, action: action)
    }

    /// Generic like `Text`'s StringProtocol init: with a plain `String`
    /// parameter, a lone literal (`pillButton("OPEN") { … }`) picked this
    /// overload over the one above and was never translated.
    @_disfavoredOverload
    private func pillButton<Title: StringProtocol>(_ title: Title, prominent: Bool = false,
                                                   action: @escaping () -> Void) -> some View {
        Button(action: action) {
            pillLabel(title, prominent: prominent)
        }
        .buttonStyle(.plain)
        .dsHover()
    }

    /// The pill's capsule on its own: a pill button's look, or a status
    /// that does nothing when tapped (`premiumStatus`). Shown as given.
    private func pillLabel<Title: StringProtocol>(_ title: Title, prominent: Bool) -> some View {
        let size: CGFloat = layout.value(10, 11)
        return Text(title)
            .font(.mono(size, .semibold))
            .trackingEm(0.08, size: size)
            .foregroundStyle(prominent ? DS.ink : DS.silver.opacity(0.8))
            .padding(.horizontal, layout.value(11, 14))
            .padding(.vertical, layout.value(8, 9))
            .background(Capsule().fill(prominent ? DS.silver : DS.silver.opacity(0.07)))
    }

    /// Title and what it does, then the control. On iPad the text stops at
    /// 380pt, so in a wide column the control stays near the words it sets
    /// instead of drifting to the far edge. Literal text is localized here;
    /// Strings show as given, so a literal beside a String is wrapped in
    /// String(localized:) at the call.
    private func settingRow<Control: View>(_ title: String.LocalizationValue, detail: String.LocalizationValue,
                                           @ViewBuilder control: () -> Control) -> some View {
        settingRow(String(localized: title), detail: String(localized: detail), control: control)
    }

    @_disfavoredOverload
    private func settingRow<Control: View>(_ title: String, detail: String,
                                           @ViewBuilder control: () -> Control) -> some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.ui(layout.value(14.5, 16), .semibold))
                    .foregroundStyle(DS.silver)
                Text(detail)
                    .font(.ui(layout.value(12, 13.5)))
                    .cssLineHeight(layout.value(12, 13.5), 1.4)
                    .foregroundStyle(DS.silver.opacity(0.5))
                    .fixedSize(horizontal: false, vertical: true)
            }
            // Bounds are nil in compact, which leaves the phone's layout as
            // it was.
            .frame(maxWidth: layout.isRegular ? 380 : nil, alignment: .leading)
            Spacer(minLength: 8)
            control()
        }
        .padding(.vertical, layout.value(13, 16))
    }

    private func menu<Value: Hashable & Identifiable>(selection: Binding<Value>, options: [Value],
                                                      title: KeyPath<Value, String>) -> some View {
        let size: CGFloat = layout.value(10, 11)
        return Menu {
            Picker(selection: selection) {
                ForEach(options) { Text($0[keyPath: title]).tag($0) }
            } label: { EmptyView() }
        } label: {
            HStack(spacing: 5) {
                Text(selection.wrappedValue[keyPath: title].uppercased())
                    .font(.mono(size, .semibold))
                    .trackingEm(0.08, size: size)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: layout.value(8, 9), weight: .bold))
            }
            .foregroundStyle(DS.silver.opacity(0.8))
            .padding(.horizontal, layout.value(11, 14))
            .padding(.vertical, layout.value(8, 9))
            .background(Capsule().fill(DS.silver.opacity(0.07)))
        }
        .dsHover()
    }

    private func moreButton(_ title: String.LocalizationValue, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(String(localized: title))
                .font(.ui(layout.value(13, 14), .semibold))
                .foregroundStyle(DS.silver.opacity(0.7))
                .frame(maxWidth: .infinity)
                .padding(.vertical, layout.value(10, 13))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

#Preview("Profile · iPad mini portrait") {
    let purchases = Purchases()
    return ProfileView(tab: .constant(.profile))
        .environment(WorkoutStore())
        .environment(RestTimer())
        .environment(purchases)
        .environment(Ads(purchases: purchases))
        .environment(Paywall())
        .environment(AppleHealth())
        .dsPreview(.mini660)
}

#Preview("Profile · 13-inch landscape") {
    let purchases = Purchases()
    return ProfileView(tab: .constant(.profile))
        .environment(WorkoutStore())
        .environment(RestTimer())
        .environment(purchases)
        .environment(Ads(purchases: purchases))
        .environment(Paywall())
        .environment(AppleHealth())
        .dsPreview(.pad13Landscape1110)
}

// MARK: - Island style previews

extension IslandStyle {
    /// One line under the picker on what the look is.
    var detail: String {
        switch self {
        case .bold: String(localized: "Black with a vivid orange ring and big numbers.",
                           comment: "Island style Bold, described")
        case .glass: String(localized: "Frosted glass with a color per metric: blue water, orange calories.",
                            comment: "Island style Glass, described")
        case .minimal: String(localized: "Monochrome, thin rings, just the type.",
                              comment: "Island style Minimal, described")
        }
    }
}

/// A small drawing of the Dynamic Island's expanded rest view in a style,
/// so the three can be compared side by side (the real ones are drawn by
/// MUSQWidgets).
private struct IslandStylePreview: View {
    var style: IslandStyle

    private static let orange = Color(red: 1, green: 0.42, blue: 0.1)
    private static let water = Color(red: 0.29, green: 0.62, blue: 1)

    var body: some View {
        ZStack {
            background
            HStack(spacing: 8) {
                ring
                    .frame(width: 30, height: 30)
                VStack(alignment: .leading, spacing: 1) {
                    Text(verbatim: "1:24")
                        .font(.system(size: style == .minimal ? 15 : 17, weight: style == .minimal ? .medium : .bold))
                        .fontDesign(.rounded)
                        .monospacedDigit()
                        .foregroundStyle(style == .glass ? Color.primary : .white)
                    Text(verbatim: "4/9")
                        .font(.system(size: 10, weight: .semibold))
                        .fontDesign(.rounded)
                        .monospacedDigit()
                        .foregroundStyle(accent.opacity(style == .minimal ? 0.6 : 1))
                }
            }
            .padding(.horizontal, 6)
        }
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityHidden(true)
    }

    private var accent: Color {
        switch style {
        case .bold: Self.orange
        case .glass: Self.orange
        case .minimal: .white
        }
    }

    @ViewBuilder
    private var background: some View {
        switch style {
        case .bold, .minimal:
            Color.black
        case .glass:
            ZStack {
                LinearGradient(colors: [Self.water.opacity(0.55), Self.orange.opacity(0.45)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                Rectangle().fill(.ultraThinMaterial)
            }
        }
    }

    @ViewBuilder
    private var ring: some View {
        switch style {
        case .bold:
            ZStack {
                Circle().stroke(Self.orange.opacity(0.25), lineWidth: 4.5)
                Circle().trim(from: 0, to: 0.62)
                    .stroke(Self.orange, style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
        case .glass:
            ZStack {
                Circle().stroke(Self.water.opacity(0.25), lineWidth: 3.5)
                Circle().trim(from: 0, to: 0.6)
                    .stroke(Self.water, style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Circle().stroke(Self.orange.opacity(0.25), lineWidth: 3.5).padding(5.5)
                Circle().trim(from: 0, to: 0.45)
                    .stroke(Self.orange, style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .padding(5.5)
            }
        case .minimal:
            ZStack {
                Circle().stroke(Color.white.opacity(0.18), lineWidth: 1.5)
                Circle().trim(from: 0, to: 0.62)
                    .stroke(Color.white, style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
        }
    }
}
