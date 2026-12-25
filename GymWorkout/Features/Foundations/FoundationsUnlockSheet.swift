//
//  FoundationsUnlockSheet.swift
//  GymWorkout
//
//  A locked tip's offer (2026-12-15, the owner's design, screen 4): five
//  seconds of the tip first, then what Premium and Pro add — the training
//  tips, with the lessons themselves free — and one button to the paywall.
//  Bought there, the sheet closes onto the tip.
//

import SwiftUI
import UIKit

struct FoundationsUnlockSheet: View {
    let tip: Foundations.Lesson

    @Environment(\.dismiss) private var dismiss
    @Environment(Purchases.self) private var purchases
    @Environment(WorkoutStore.self) private var store
    @Environment(FoundationsRouter.self) private var router
    @State private var preview: FoundationsStage?
    @State private var showsPaywall = false
    /// From the tap until the paywall's onDismiss has run: `showsPaywall`
    /// turns false as the paywall starts to close, onDismiss once it is gone.
    @State private var paywallUp = false

    private var tips: [Foundations.Lesson] { Foundations.lessons.filter(\.isTip) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Spacer()
                CircleIconButton(diameter: 32, border: DS.silver.opacity(0.1), action: { dismiss() }) {
                    Image(systemName: "xmark")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(DS.silver.opacity(0.8))
                }
                .accessibilityLabel(FT("Close"))
            }
            .padding(.top, 14)

            // Everything between the close button and the two buttons scrolls
            // (2026-12-18): with the fourth tip ("Don't shrug", outside the
            // course) the list no longer fits under the 250-pt preview on a
            // phone, and a fixed stack pushed Close and "Not now" off screen.
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    previewCard
                        .padding(.top, 8)

                    Text(FT("Easier to learn,\nright from the start"))
                        .font(.system(size: 31, weight: .bold, design: .serif))
                        .tracking(-0.5)
                        .foregroundStyle(DS.silver)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 24)
                    Text(FT("Included in Premium and Pro. The basic lessons stay free."))
                        .font(.ui(15))
                        .foregroundStyle(DS.silver.opacity(0.62))
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 10)

                    VStack(spacing: 0) {
                        ForEach(Array(tips.enumerated()), id: \.element.id) { index, item in
                            if index > 0 { Rectangle().fill(DS.silver.opacity(0.07)).frame(height: 1).padding(.leading, 70) }
                            HStack(spacing: 14) {
                                FoundationsThumb(id: item.id, side: 44, radius: 11)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(FT(item.title))
                                        .font(.ui(15.5, .semibold))
                                        .foregroundStyle(DS.silver)
                                    if let tagline = item.tagline {
                                        Text(FT(tagline))
                                            .font(.ui(13))
                                            .foregroundStyle(DS.silver.opacity(0.55))
                                    }
                                }
                                .lineLimit(1)
                                .minimumScaleFactor(0.85)
                                Spacer(minLength: 0)
                            }
                            .padding(.vertical, 11)
                            .padding(.horizontal, 12)
                            .accessibilityElement(children: .combine)
                        }
                    }
                    .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(DS.silver.opacity(0.05)))
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(DS.silver.opacity(0.08), lineWidth: 1))
                    .padding(.top, 20)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.bottom, 16)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicatorsFlash(onAppear: true)

            Button { paywallUp = true; showsPaywall = true } label: {
                HStack(spacing: 8) {
                    Image(systemName: "lock.fill").font(.system(size: 14, weight: .semibold))
                    Text(FT("Unlock training tips")).font(.ui(17, .semibold))
                }
                .foregroundStyle(Color(hex: 0x08090A))
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .background(Capsule().fill(Color(hex: 0xF5F6F7)))
            }
            .buttonStyle(.plain)

            Button { dismiss() } label: {
                Text(FT("Not now"))
                    .font(.ui(15.5))
                    .foregroundStyle(DS.silver.opacity(0.6))
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
            }
            .buttonStyle(.plain)
            .padding(.top, 4)
        }
        .padding(.horizontal, 22)
        .padding(.bottom, 8)
        .frame(maxWidth: 560)
        .frame(maxWidth: .infinity)
        .background(FoundationsTone.panel.ignoresSafeArea())
        .environment(\.colorScheme, .dark)
        .presentationDetents([.large])
        .presentationCornerRadius(32)
        .presentationDragIndicator(.visible)
        // Bought in the paywall: on to the tip once the paywall has been
        // closed, so a buyer still sees "Premium is on" and, signed out, the
        // sign-in (`PurchaseNextStep`), as from every other paywall
        // (2026-12-18; it used to be closed over them the moment Premium
        // turned on).
        .sheet(isPresented: $showsPaywall, onDismiss: {
            paywallUp = false
            handOff()
        }) {
            PremiumView(reason: .tip, profile: store.profile)
                .environment(purchases)
        }
        .onChange(of: purchases.isPremium) { _, premium in
            // Premium that lands with the paywall gone (an Ask to Buy
            // approval, a restore): straight on to the tip. While the paywall
            // is up or still closing, its onDismiss goes on instead.
            guard premium, !paywallUp else { return }
            handOff()
        }
    }

    /// On to the tip, once: only while this offer is still up. Whichever way
    /// in comes first closes it, so the other finds it gone, in any order.
    private func handOff() {
        guard purchases.isPremium, router.unlock == tip else { return }
        router.unlock = nil
        router.open(tip, premium: true)
    }

    // MARK: Preview

    /// A still of the tip; play shows its five seconds in 3D, once.
    private var previewCard: some View {
        ZStack {
            Color(white: 0.085)
            if let image = UIImage(named: "Foundations_preview_\(tip.id).jpg") {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .opacity(preview?.status == .ready ? 0 : 1)
            }
            if let preview {
                FoundationsViewport(stage: preview, interactive: false)
            }
            if preview == nil || preview?.finished == true {
                Button(action: play) {
                    Image(systemName: preview?.finished == true ? "arrow.counterclockwise" : "play.fill")
                        .font(.system(size: 19, weight: .bold))
                        .foregroundStyle(DS.silver)
                        .frame(width: 58, height: 58)
                        .background(Circle().fill(.ultraThinMaterial))
                        .overlay(Circle().strokeBorder(DS.silver.opacity(0.18), lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(FT("Play the preview"))
            } else if preview?.status == .loading {
                ProgressView().tint(DS.silver.opacity(0.5))
            }
        }
        .frame(height: 250)
        .frame(maxWidth: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(DS.silver.opacity(0.08), lineWidth: 1))
        .overlay(alignment: .topLeading) {
            Text(FT("TRAINING TIP"))
                .font(.mono(9.5, .semibold))
                .trackingEm(0.14, size: 9.5)
                .foregroundStyle(DS.silver.opacity(0.85))
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(Capsule().fill(Color.black.opacity(0.35)))
                .overlay(Capsule().strokeBorder(DS.silver.opacity(0.25), lineWidth: 1))
                .padding(12)
        }
        .overlay(alignment: .topTrailing) { FoundationsPremiumTag().padding(12) }
        .overlay(alignment: .bottom) {
            HStack {
                Text(FT("5-SECOND PREVIEW"))
                Spacer()
                Text(verbatim: Foundations.clock(tip.seconds))
            }
            .font(.mono(9.5, .semibold))
            .trackingEm(0.12, size: 9.5)
            .foregroundStyle(DS.silver.opacity(0.7))
            .padding(.horizontal, 14)
            .padding(.bottom, 11)
        }
    }

    private func play() {
        if let preview {
            preview.restart()
        } else if let range = tip.preview, range.count == 2 {
            preview = FoundationsStage(lesson: tip, range: Double(range[0])...Double(range[1]))
        }
    }
}
