//
//  PremiumHeroCard.swift
//  GymWorkout
//
//  The Premium offer at the top of Profile, for anyone without it: the two
//  lifters from head to knee, everything Premium adds, and a button that
//  starts the yearly plan right from the card — with its free trial when the
//  Apple Account can still take one — instead of opening the Premium sheet.
//  Since the card is a purchase screen of its own, it carries what Apple asks
//  of one: the billed price, what happens when the trial ends, the terms and
//  a way to restore.
//
//  Dark in both appearances: the photo is shot on charcoal, and the card is
//  drawn as the photo's own ground.
//
//  On iPad the photo never follows the card's width — the asset is a single
//  1024px still, soft past about 460pt — so the card either puts it in a
//  side pane (`.wide`) or in a fixed-height band (`.stacked`).
//
//  2026-11-30 (owner: "ở setting tôi muốn hiện gói pro cơ"): wherever Pro is
//  on sale the card sells Pro instead, to a member with no plan (Premium
//  members never see the card; their way to Pro is the settings row). It
//  says what Pro adds at the app's own allowances (`Purchases.Tier.pro.ai`,
//  which mirror the server's limits), the guided stretches and everything in
//  Premium; Pro Yearly's billed price is the card's biggest price, with what
//  it comes to a month in the paywall's green capsule (`PerMonthPill`) under
//  it and the free trial in a small grey line under that, both smaller and
//  after it, as App Review 3.1.2 wants; the trial shows only when this
//  Apple Account can still take it; Pro's renewal terms sit right under its
//  button; and a small "Or Premium" link after them opens the plans on
//  Premium Yearly, so the cheaper plan stays one tap away. Where the App
//  Store returns no Pro plans, the card is the Premium one it always was.
//

import StoreKit
import SwiftUI

struct PremiumHeroCard: View {
    /// `.stacked` is the phone's card, photo over pitch; in regular it keeps
    /// the photo to a 400pt band. `.wide` puts the photo in a pane beside the
    /// pitch, for a card that spans a wide iPad column.
    enum Layout { case stacked, wide }

    var layout: Layout = .stacked

    @Environment(Purchases.self) private var purchases
    @Environment(Paywall.self) private var paywall
    /// The member, for Pro's goal photos: named only to those who can make
    /// one (`GoalPhotoCard.canCreate`), as on the paywall. Optional, so the
    /// card still draws where a preview leaves the store out.
    @Environment(WorkoutStore.self) private var store: WorkoutStore?
    @Environment(\.dsLayout) private var dsLayout
    @State private var hasLoaded = false
    /// Whether this Apple Account can still take the yearly free trial. Nil
    /// until asked: no price or trial shows before the card knows which.
    @State private var isEligibleForTrial: Bool?
    /// The same for Pro Yearly's free trial. Trials are one per subscription
    /// group, so a Premium trial taken before has used it up.
    @State private var isEligibleForProTrial: Bool?
    @State private var isWorking = false
    @State private var alert: String?
    /// The card's width on iPad, which sizes the photo pane and decides
    /// whether the price and its button share a row.
    @State private var cardWidth: CGFloat = 0

    /// The photo's backdrop, so photo and card read as one surface.
    private static let ground = Color(hex: 0x1B1B1C)
    /// The part of the photo that shows, width over height: all of it across,
    /// down to just under the knees (1,160 of its 1,536 rows).
    private static let photoAspect: CGFloat = 1024 / 1160

    private var radius: CGFloat { dsLayout.value(22, 26) }

    /// The card sells Pro where the paywall does (`PremiumView.showsPro`):
    /// with the AI live, unless the App Store answered without Pro's plans.
    /// While prices load, or can't be loaded, it stays Pro's card, as the
    /// sheet keeps its tiers then.
    private var sellsPro: Bool { AIService.isLive && purchases.sellsPro }

    var body: some View {
        // One container for every arrangement, so switching between them on
        // a resize keeps the loaded price and never re-runs the tasks below.
        VStack(alignment: .leading, spacing: 0) {
            if usesWideCard {
                wideCard
            } else if dsLayout.isRegular {
                stackedRegularCard
            } else {
                photo
                VStack(alignment: .leading, spacing: 0) {
                    pitch
                    benefits
                        .padding(.top, 22)
                    Hairline(opacity: 0.08)
                        .padding(.top, 22)
                    checkout()
                        .padding(.top, 18)
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 18)
            }
        }
        .background(Self.ground)
        .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .strokeBorder(DS.silver.opacity(0.08), lineWidth: 1)
        )
        // Every DS colour inside resolves to its dark value, whatever the
        // system appearance.
        .environment(\.colorScheme, .dark)
        .task {
            await purchases.loadProducts()
            hasLoaded = true
        }
        .task(id: purchases.yearly?.id) {
            isEligibleForTrial = purchases.yearly == nil ? nil : await purchases.isEligibleForTrial()
        }
        .task(id: purchases.proYearly?.id) {
            guard let pro = purchases.proYearly else {
                isEligibleForProTrial = nil
                return
            }
            isEligibleForProTrial = await purchases.isEligibleForTrial(pro)
        }
        .alert(sellsPro ? "MUSQ Pro" : "MUSQ Premium", isPresented: Binding(get: { alert != nil }, set: { if !$0 { alert = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(alert ?? "")
        }
    }

    // MARK: - iPad arrangements

    /// The measured width, or a guess from the column before the first
    /// measurement lands.
    private var width: CGFloat {
        cardWidth > 0 ? cardWidth : max(0, dsLayout.containerWidth - 2 * dsLayout.gutter)
    }

    /// The side pane only once the pitch beside it keeps about 500pt; a
    /// narrower wide card (a 13-inch in portrait) reads better as the band.
    /// The parent sets the width either way, so switching can't feed back.
    private var usesWideCard: Bool {
        layout == .wide && dsLayout.isRegular && width >= 940
    }

    /// Photo pane on the leading side, as tall as the pitch beside it and
    /// at least 540: the lifters head to knee at the card's full height.
    private var wideCard: some View {
        let pane = min(max(width * 0.40, 380), 460)
        let content = width - pane - 64
        return VStack(alignment: .leading, spacing: 0) {
            pitch
            benefitGrid(columns: content >= 480 ? 2 : 1)
                .padding(.top, 28)
            Hairline(opacity: 0.08)
                .padding(.top, 28)
            checkout(ctaWidth: content >= 560 ? 300 : nil)
                .padding(.top, 22)
        }
        .padding(.horizontal, 32)
        .padding(.top, 30)
        .padding(.bottom, 32)
        .padding(.leading, pane)
        .frame(maxWidth: .infinity, minHeight: 540, alignment: .topLeading)
        // A background takes the card's height, however tall the pitch runs.
        .background(alignment: .leading) {
            widePhoto
                .frame(width: pane)
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { cardWidth = $0 }
    }

    private var stackedRegularCard: some View {
        let content = width - 48
        return VStack(alignment: .leading, spacing: 0) {
            bandPhoto
            VStack(alignment: .leading, spacing: 0) {
                pitch
                benefitGrid(columns: 2)
                    .padding(.top, 26)
                Hairline(opacity: 0.08)
                    .padding(.top, 26)
                checkout(ctaWidth: content >= 560 ? 280 : nil)
                    .padding(.top, 20)
            }
            .padding(24)
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { cardWidth = $0 }
    }

    // MARK: - Photo

    private var photo: some View {
        Color.clear
            .aspectRatio(Self.photoAspect, contentMode: .fit)
            .overlay(alignment: .top) {
                // Fills the width, so it runs past the bottom and is cut there.
                Image("Heropremium")
                    .resizable()
                    .scaledToFill()
            }
            .clipped()
            // A soft edge just under the knees, into the card.
            .overlay {
                LinearGradient(stops: [
                    .init(color: Self.ground.opacity(0), location: 0.9),
                    .init(color: Self.ground, location: 1),
                ], startPoint: .top, endPoint: .bottom)
            }
            .overlay(alignment: .top) {
                badges.padding(14)
            }
            .accessibilityHidden(true)
    }

    /// The side pane: height-driven and top-anchored, so the crop is the
    /// phone's head-to-knee whatever the card's height, feathered into the
    /// pitch on its trailing edge.
    private var widePhoto: some View {
        Color.clear
            .overlay(alignment: .top) {
                Image("Heropremium")
                    .resizable()
                    .scaledToFill()
            }
            .clipped()
            .overlay {
                LinearGradient(stops: [
                    .init(color: Self.ground.opacity(0), location: 0.8),
                    .init(color: Self.ground, location: 1),
                ], startPoint: .leading, endPoint: .trailing)
            }
            .overlay(alignment: .top) {
                badges.padding(16)
            }
            .accessibilityHidden(true)
    }

    /// A 400pt band across the card: the photo at its phone crop, centred,
    /// with its sides feathered into the charcoal so the band reads as one
    /// backdrop rather than a picture in a box.
    private var bandPhoto: some View {
        Color.clear
            .aspectRatio(Self.photoAspect, contentMode: .fit)
            .overlay(alignment: .top) {
                Image("Heropremium")
                    .resizable()
                    .scaledToFill()
            }
            .clipped()
            .overlay {
                LinearGradient(stops: [
                    .init(color: Self.ground.opacity(0), location: 0.88),
                    .init(color: Self.ground, location: 1),
                ], startPoint: .top, endPoint: .bottom)
            }
            .overlay {
                HStack(spacing: 0) {
                    LinearGradient(colors: [Self.ground, Self.ground.opacity(0)],
                                   startPoint: .leading, endPoint: .trailing)
                        .frame(width: 48)
                    Spacer(minLength: 0)
                    LinearGradient(colors: [Self.ground.opacity(0), Self.ground],
                                   startPoint: .leading, endPoint: .trailing)
                        .frame(width: 48)
                }
            }
            .frame(height: 400)
            .frame(maxWidth: .infinity)
            .overlay(alignment: .top) {
                badges.padding(16)
            }
            .accessibilityHidden(true)
    }

    private var badges: some View {
        HStack {
            Group {
                if sellsPro {
                    Text(String(localized: "MUSQ PRO", comment: "The MUSQ Pro name in capitals: the paywall's eyebrow over the Pro upgrade, and the badge over the photo of Profile's plan card when it sells Pro; keep it as it is"))
                } else {
                    Text("MUSQ PREMIUM")
                }
            }
            .font(.mono(9.5, .semibold))
            .trackingEm(0.1, size: 9.5)
            .foregroundStyle(DS.silver)
            .padding(.horizontal, 9)
            .padding(.vertical, 6)
            .background(Capsule().fill(DS.glass(0.6)))
            .overlay(Capsule().strokeBorder(DS.silver.opacity(0.14), lineWidth: 1))
            Spacer(minLength: 8)
            if let trial = trialBadge {
                Text("\(trial.uppercased()) FREE", comment: "Caps badge on the plan's photo: the free trial's length, a phrase in caps (3 DAYS, 1 MONTH)")
                    .font(.mono(9.5, .semibold))
                    .trackingEm(0.1, size: 9.5)
                    .foregroundStyle(DS.ink)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(DS.silver))
            }
        }
    }

    // MARK: - Pitch

    private var pitch: some View {
        let isWide = usesWideCard
        let titleSize: CGFloat = isWide ? 34 : dsLayout.value(27, 32)
        let bodySize: CGFloat = isWide ? 16 : dsLayout.value(14, 15.5)
        return VStack(alignment: .leading, spacing: dsLayout.value(10, 12)) {
            Group {
                if sellsPro {
                    Text(String(localized: "Train, eat and stretch with a coach.",
                                comment: "Profile's plan card selling MUSQ Pro: its headline (Pro has the AI coach, meal scans and the guided stretches)"))
                } else {
                    Text("Train like a coach is watching.")
                }
            }
            .font(.ui(titleSize, .semibold))
            .tracking(isWide ? -0.9 : dsLayout.value(-0.7, -0.85))
            .foregroundStyle(DS.silver)
            .fixedSize(horizontal: false, vertical: true)
            Group {
                if sellsPro {
                    Text(String(localized: "Pro is everything in Premium, plus the guided stretches and warm-ups and the AI at its full allowance, meal scans included.",
                                comment: "Profile's plan card selling MUSQ Pro: the line under its headline"))
                } else {
                    Text("Premium shows you what bad form looks like before it sneaks into your sets. Plus room to save more of your own sessions, and not a single ad.")
                }
            }
            .font(.ui(bodySize))
            .cssLineHeight(bodySize, 1.5)
            .foregroundStyle(DS.silver.opacity(0.62))
            .fixedSize(horizontal: false, vertical: true)
        }
        // A measure, not a stretch, across a wide card; nil on iPhone.
        .frame(maxWidth: dsLayout.isRegular ? 520 : nil, alignment: .leading)
    }

    private var benefits: some View {
        VStack(alignment: .leading, spacing: 16) {
            if sellsPro { proBenefitRows } else { benefitRows }
        }
    }

    /// The rows as an even grid, two by two where there are two columns.
    private func benefitGrid(columns: Int) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 24, alignment: .topLeading),
                                 count: max(1, columns)),
                  alignment: .leading, spacing: 18) {
            if sellsPro { proBenefitRows } else { benefitRows }
        }
    }

    /// What Premium adds, and what the plan funds. No stretches: they're Pro
    /// only since 2026-11-30 (owner: "à tôi muốn đổi stretching chỉ cho pro
    /// thôi"), and this card sells Premium alone, so it's back to the four
    /// rows it had before they joined Premium earlier that day.
    @ViewBuilder
    private var benefitRows: some View {
        BenefitRow(symbol: "exclamationmark.triangle", title: "See the common mistakes",
                   detail: "The form faults most lifters make, shown right on the 3D lifter as it moves.")
        BenefitRow(symbol: "square.stack.3d.up", title: "Save 3 presets per muscle",
                   detail: "Keep Preset 2 and 3 of your own for each group, so a different session is one tap away.")
        BenefitRow(symbol: "nosign", title: "Zero ads",
                   detail: "No banners, no full-screen breaks. Just you and the bar.")
        BenefitRow(symbol: "heart", title: "Keep MUSQ growing",
                   detail: "Your plan funds the new exercises and features still to come.")
    }

    /// What Pro adds, at Pro's own allowances (`Purchases.Tier.pro.ai`, the
    /// server's limits mirrored; App Store 3.1.2 wants a plan's amounts
    /// said), then the stretches and everything Premium has. The goal photo
    /// row only for members who can make one, as on the paywall.
    @ViewBuilder
    private var proBenefitRows: some View {
        let pro = Purchases.Tier.pro.ai
        if let pro {
            BenefitRow(symbol: "sparkles",
                       title: String(localized: "Ask MUSQ \(pro.chatPerDay) questions a day",
                                     comment: "Profile's plan card selling MUSQ Pro: a benefit's title, the AI coach's questions a day on Pro, e.g. Ask MUSQ 30 questions a day"),
                       detail: String(localized: "Your training questions, answered with your plan in mind.",
                                      comment: "Profile's plan card selling MUSQ Pro: under 'Ask MUSQ 30 questions a day'"))
            if pro.mealScansPerDay > 0 {
                BenefitRow(symbol: "camera.viewfinder",
                           title: String(localized: "Scan up to \(pro.mealScansPerDay) meals a day",
                                         comment: "Profile's plan card selling MUSQ Pro: a benefit's title, Pro's meal scans a day, e.g. Scan up to 20 meals a day"),
                           detail: String(localized: "Snap a meal and MUSQ logs its calories and macros for you to check.",
                                          comment: "Profile's plan card selling MUSQ Pro: under 'Scan up to 20 meals a day'"))
            }
            if GoalPhotoCard.canCreate(for: store?.profile), let photos = pro.goalPhotosPerYear {
                BenefitRow(symbol: "figure.strengthtraining.traditional",
                           title: String(localized: "Make \(photos) goal photos a year",
                                         comment: "Profile's plan card selling MUSQ Pro: a benefit's title, Pro's AI goal photos a year, e.g. Make 5 goal photos a year"),
                           detail: String(localized: "You at the goal you pick, with your own face.",
                                          comment: "Profile's plan card selling MUSQ Pro: under 'Make 5 goal photos a year' (an AI photo of the member at their goal)"))
            }
        }
        BenefitRow(symbol: "figure.flexibility",
                   title: String(localized: "Guided stretches & warm-ups",
                                 comment: "Profile's plan card selling MUSQ Pro: a benefit's title (the stretches and warm-ups are Pro only)"),
                   detail: String(localized: "\(StretchCatalog.all.count) guided stretches and warm-ups, in 3D."))
        BenefitRow(symbol: "checkmark.seal",
                   title: String(localized: "Everything in Premium",
                                 comment: "Profile's plan card selling MUSQ Pro: a benefit's title, Pro includes all of Premium"),
                   detail: String(localized: "The common mistakes, Preset 2 and 3 for every group, and no ads.",
                                  comment: "Profile's plan card selling MUSQ Pro: under 'Everything in Premium', what Premium has"))
    }

    // MARK: - Checkout

    private enum Offer {
        case loading
        case unavailable
        /// Premium Yearly, with its free trial when this Apple Account can
        /// still take one.
        case yearly(Product, trial: Bool)
        /// Pro Yearly (2026-11-30), with its free trial's length when this
        /// Apple Account can still take it.
        case pro(Product, trial: String?)
    }

    private var offer: Offer {
        if sellsPro {
            if let pro = purchases.proYearly {
                guard let isEligibleForProTrial else { return .loading }
                return .pro(pro, trial: isEligibleForProTrial ? Purchases.freeTrialLength(of: pro) : nil)
            }
            return !hasLoaded || purchases.isLoadingProducts ? .loading : .unavailable
        }
        if let yearly = purchases.yearly {
            guard let isEligibleForTrial else { return .loading }
            return .yearly(yearly, trial: isEligibleForTrial && purchases.yearlyOffersFreeTrial)
        }
        return !hasLoaded || purchases.isLoadingProducts ? .loading : .unavailable
    }

    /// The free trial's length on the badge over the photo, when the card's
    /// plan has one this Apple Account can take.
    private var trialBadge: String? {
        switch offer {
        case .yearly(_, trial: true): return purchases.trialLength
        case .pro(_, trial: let trial?): return trial
        default: return nil
        }
    }

    /// `ctaWidth` puts the price and its button side by side, the button at
    /// that width; nil stacks them, as on iPhone.
    @ViewBuilder
    private func checkout(ctaWidth: CGFloat? = nil) -> some View {
        switch offer {
        case .loading:
            ProgressView()
                .tint(DS.silver.opacity(0.5))
                .frame(maxWidth: .infinity, minHeight: 130)
                .accessibilityLabel("Loading price")
        case .unavailable:
            VStack(alignment: .leading, spacing: 12) {
                Text(purchases.products.isEmpty
                     ? String(localized: "Prices couldn't be loaded from the App Store. Check your connection and try again.")
                     : sellsPro
                     ? String(localized: "Pro Yearly couldn't be loaded right now. The other plans are under See Plans.",
                              comment: "Profile's plan card selling MUSQ Pro, when the App Store returned the other plans but not Pro Yearly; See Plans is the button under it")
                     : String(localized: "The yearly plan couldn't be loaded right now. The other plans are in Premium."))
                    .font(.ui(dsLayout.value(13, 14)))
                    .foregroundStyle(DS.silver.opacity(0.55))
                    .fixedSize(horizontal: false, vertical: true)
                WideButton(title: purchases.products.isEmpty ? "Try Again" : "See Plans", prominent: false) {
                    if purchases.products.isEmpty {
                        Task { await purchases.loadProducts() }
                    } else {
                        paywall.show(.profile)
                    }
                }
                .dsCTA(300, alignment: .leading)
            }
            // The same room as the price block it stands in for, so the card
            // doesn't jump when prices arrive.
            .frame(minHeight: dsLayout.isRegular ? 130 : nil, alignment: .top)
        case .yearly(let yearly, let trial):
            yearlyCheckout(yearly, trial: trial, ctaWidth: ctaWidth)
        case .pro(let pro, let trial):
            proCheckout(pro, trial: trial, ctaWidth: ctaWidth)
        }
    }

    /// Pro Yearly (2026-11-30), as the paywall's plan card prices it: the
    /// billed price first and biggest whether or not there's a trial, what
    /// it comes to a month after it in the paywall's green capsule, and the
    /// free trial in the small grey line under that. App Review 3.1.2 wants
    /// the billed amount the most prominent price, with a month's price and
    /// a trial "in a subordinate position and size" (review, same day: "3
    /// days free, then $39.99/year" as the big line put the trial first, at
    /// the price's own size). Then the button with Pro's renewal terms right
    /// under it, so the charge after the trial reads as the button's; "Or
    /// Premium" after those, not between them; the legal links and Restore
    /// last. "Start Free Trial" only when this Apple Account can still take
    /// Pro Yearly's trial; otherwise the button names the price.
    private func proCheckout(_ pro: Product, trial: String?, ctaWidth: CGFloat?) -> some View {
        let price = pro.displayPrice
        let monthly = (pro.price / 12).formatted(pro.priceFormatStyle)
        let detailSize: CGFloat = dsLayout.value(12.5, 13.5)
        let termsSize: CGFloat = dsLayout.value(11, 12)

        let prices = VStack(alignment: .leading, spacing: 0) {
            Text(String(localized: "\(price)/year"))
                .font(.ui(dsLayout.value(18, 22), .semibold))
                .tracking(-0.3)
                .foregroundStyle(DS.silver)
                .fixedSize(horizontal: false, vertical: true)
            PerMonthPill(price: monthly)
                .padding(.top, 8)
            if let trial {
                Text(String(localized: "\(trial) free, then \(price)/year"))
                    .font(.ui(detailSize))
                    .cssLineHeight(detailSize, 1.45)
                    .foregroundStyle(DS.silver.opacity(0.6))
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 6)
            }
        }
        let cta = WideButton(title: trial == nil
                             ? String(localized: "Get Pro · \(price)/year",
                                      comment: "Profile's plan card: the button that buys MUSQ Pro's yearly plan when no free trial can be offered, e.g. Get Pro · $39.99/year")
                             : String(localized: "Start Free Trial"),
                             prominent: true, fontSize: 16, verticalPadding: 16, cornerRadius: 14) {
            buy(pro)
        }
        .disabled(isWorking)
        .opacity(isWorking ? 0.6 : 1)
        .overlay { if isWorking { ProgressView().tint(DS.ink) } }

        return VStack(alignment: .leading, spacing: 0) {
            if let ctaWidth {
                HStack(alignment: .center, spacing: 24) {
                    prices
                        .frame(maxWidth: .infinity, alignment: .leading)
                    cta
                        .frame(width: ctaWidth)
                }
            } else {
                prices
                cta
                    // Capped on iPad, where the card can run 600pt wide;
                    // nil bounds on iPhone.
                    .dsCTA(DS.Layout.ctaMaxWidth, alignment: .leading)
                    .padding(.top, 16)
            }

            Text(trial.map {
                String(localized: "Free for \($0), then \(price) a year for MUSQ Pro, renewing until cancelled. Cancel at least 24 hours before the trial ends and you won't be charged. Manage it in Settings › Apple Account › Subscriptions.",
                       comment: "Profile's plan card: the terms under the button for MUSQ Pro's yearly plan with its free trial; the first value is the trial's length (3 days), the second the yearly price")
            } ?? String(localized: "MUSQ Pro renews at \(price) a year until cancelled. Cancel at least 24 hours before a renewal to stop it, in Settings › Apple Account › Subscriptions.",
                        comment: "Profile's plan card: the terms under the button for MUSQ Pro's yearly plan without a free trial, e.g. $39.99"))
                .font(.ui(termsSize))
                .cssLineHeight(termsSize, 1.45)
                .foregroundStyle(DS.silver.opacity(0.42))
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: dsLayout.isRegular ? 560 : nil, alignment: .leading)
                .padding(.top, dsLayout.value(12, 16))

            // The cheaper plan, after Pro's button and its terms: under the
            // button's own column beside the price on iPad, centred under
            // the button otherwise.
            if let yearly = purchases.yearly {
                if let ctaWidth {
                    orPremium(yearly)
                        .frame(width: ctaWidth)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .padding(.top, 10)
                } else {
                    orPremium(yearly)
                        .dsCTA(DS.Layout.ctaMaxWidth, alignment: .leading)
                        .padding(.top, 10)
                }
            }

            legalLinks
                .padding(.top, dsLayout.value(12, 14))
        }
    }

    /// "Or Premium · $19.99/year", small after Pro's button and terms, so
    /// the cheaper plan stays one tap away. It opens the plans on Premium
    /// Yearly (`Paywall.plan`), whose own button, price and terms take it
    /// from there. Left out when the App Store didn't return Premium Yearly:
    /// there'd be no price to name, and the plans are still in the settings
    /// row below.
    private func orPremium(_ yearly: Product) -> some View {
        Button {
            paywall.show(.profile, plan: Purchases.ProductID.yearly)
        } label: {
            Text(String(localized: "Or Premium · \(yearly.displayPrice)/year",
                        comment: "Profile's plan card selling MUSQ Pro: a small link under its button to the cheaper MUSQ Premium yearly plan, e.g. Or Premium · $19.99/year"))
                .font(.ui(dsLayout.value(13, 14), .semibold))
                .foregroundStyle(DS.silver.opacity(0.75))
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(isWorking)
        .dsHover(.highlight, radius: 10)
        .accessibilityHint(String(localized: "Opens the plans with Premium Yearly chosen",
                                  comment: "VoiceOver hint: Profile's plan card's 'Or Premium' link opens the plans sheet with the Premium yearly plan selected"))
    }

    /// Terms, Privacy and Restore at the foot of either plan's checkout: one
    /// row while it fits, else Restore on a line of its own, so no label
    /// breaks. Vietnamese needs the second on an iPhone (review, 2026-11-30:
    /// "Chính sách bảo mật" wrapped onto two centred lines between the
    /// other two).
    private var legalLinks: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 14) {
                termsLink
                privacyLink
                Spacer(minLength: 0)
                restoreButton
            }
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 14) {
                    termsLink
                    privacyLink
                }
                restoreButton
            }
        }
        .font(.ui(dsLayout.value(12, 13), .semibold))
        .foregroundStyle(DS.silver.opacity(0.7))
    }

    private var termsLink: some View {
        Link("Terms of Use", destination: AppLinks.terms)
            .lineLimit(1)
    }

    private var privacyLink: some View {
        Link("Privacy Policy", destination: AppLinks.privacy)
            .lineLimit(1)
    }

    private var restoreButton: some View {
        Button("Restore") { restore() }
            .buttonStyle(.plain)
            .lineLimit(1)
            .disabled(isWorking)
    }

    private func yearlyCheckout(_ yearly: Product, trial: Bool, ctaWidth: CGFloat?) -> some View {
        let price = yearly.displayPrice
        let monthly = (yearly.price / 12).formatted(yearly.priceFormatStyle)
        let trialLength = purchases.trialLength
        let detailSize: CGFloat = dsLayout.value(12.5, 13.5)
        let termsSize: CGFloat = dsLayout.value(11, 12)

        // The billed price is the biggest number on the card.
        let priceLine = Text(trial ? "\(trialLength) free, then \(price)/year" : "\(price)/year")
            .font(.ui(dsLayout.value(18, 22), .semibold))
            .tracking(-0.3)
            .foregroundStyle(DS.silver)
        let monthlyLine = Text(trial
                               ? "That's just \(monthly) a month, billed yearly after the trial."
                               : "That's just \(monthly) a month, billed yearly. Cancel anytime.")
            .font(.ui(detailSize))
            .cssLineHeight(detailSize, 1.45)
            .foregroundStyle(DS.silver.opacity(0.6))
            .fixedSize(horizontal: false, vertical: true)
        // English title-cases the trial on the button ("Try 7 Days Free"):
        // a key per unit, so the case is the translation's, not code's.
        let tryFree = switch purchases.trialSpan {
        case .days(let days):
            String(localized: "Try \(days) Days Free",
                   comment: "Paywall button, starts the yearly plan's free trial of 1 or more days; English is title case: Try 1 Day Free, Try 7 Days Free")
        case .months(let months):
            String(localized: "Try \(months) Months Free",
                   comment: "Paywall button, starts the yearly plan's free trial of 1 or more months; English is title case: Try 1 Month Free")
        case .years(let years):
            String(localized: "Try \(years) Years Free",
                   comment: "Paywall button, starts the yearly plan's free trial of 1 or more years; English is title case: Try 1 Year Free")
        }
        let cta = WideButton(title: trial ? tryFree : String(localized: "Get Premium · \(price)/year"),
                             prominent: true, fontSize: 16, verticalPadding: 16, cornerRadius: 14) {
            buy(yearly)
        }
        .disabled(isWorking)
        .opacity(isWorking ? 0.6 : 1)
        .overlay { if isWorking { ProgressView().tint(DS.ink) } }

        return VStack(alignment: .leading, spacing: 0) {
            if let ctaWidth {
                HStack(alignment: .center, spacing: 24) {
                    VStack(alignment: .leading, spacing: 4) {
                        priceLine
                            .fixedSize(horizontal: false, vertical: true)
                        monthlyLine
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    cta
                        .frame(width: ctaWidth)
                }
            } else {
                priceLine
                monthlyLine
                    .padding(.top, 4)
                cta
                    // Capped on iPad, where the card can run 600pt wide;
                    // nil bounds on iPhone.
                    .dsCTA(DS.Layout.ctaMaxWidth, alignment: .leading)
                    .padding(.top, 16)
            }

            Text(trial
                 ? "Free for \(trialLength), then \(price) a year, renewing until cancelled. Cancel at least 24 hours before the trial ends and you won't be charged. Manage it in Settings › Apple Account › Subscriptions."
                 : "Renews at \(price) a year until cancelled. Cancel at least 24 hours before a renewal to stop it, in Settings › Apple Account › Subscriptions.")
                .font(.ui(termsSize))
                .cssLineHeight(termsSize, 1.45)
                .foregroundStyle(DS.silver.opacity(0.42))
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: dsLayout.isRegular ? 560 : nil, alignment: .leading)
                .padding(.top, dsLayout.value(12, 16))

            legalLinks
                .padding(.top, dsLayout.value(12, 14))
        }
    }

    // MARK: - Actions

    /// Straight to the App Store's own purchase sheet. Once it goes through,
    /// Premium or Pro turns on and Profile drops this card.
    private func buy(_ product: Product) {
        isWorking = true
        Task {
            defer { isWorking = false }
            do {
                if try await purchases.purchase(product) == .pending {
                    alert = Purchases.ProductID.tier(of: product.id) == .pro
                        ? String(localized: "Your purchase is waiting for approval. Pro turns on as soon as it goes through.")
                        : String(localized: "Your purchase is waiting for approval. Premium turns on as soon as it goes through.")
                }
            } catch {
                alert = error.localizedDescription
            }
        }
    }

    private func restore() {
        isWorking = true
        Task {
            defer { isWorking = false }
            do {
                try await purchases.restore()
                if !purchases.isPremium {
                    alert = String(localized: "No MUSQ Premium or Pro purchase was found for this Apple Account.")
                }
            } catch {
                alert = error.localizedDescription
            }
        }
    }
}
