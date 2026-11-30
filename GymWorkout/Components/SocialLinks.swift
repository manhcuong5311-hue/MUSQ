//
//  SocialLinks.swift
//  GymWorkout
//
//  MUSQ's social accounts (2026-11-30): the Profile page's Follow MUSQ row
//  (owner picked layout B, one row of round brand icons). The accounts and
//  the glyphs are the ones musq.app's footer uses (Assets Icons/social-*,
//  white on each network's own colour), so the app and the site match.
//

import SwiftUI

/// One of MUSQ's social accounts.
enum SocialAccount: String, CaseIterable, Identifiable {
    case tiktok, instagram, facebook

    var id: Self { self }

    /// The network's own name, the same in every language.
    var name: String {
        switch self {
        case .tiktok: return "TikTok"
        case .instagram: return "Instagram"
        case .facebook: return "Facebook"
        }
    }

    var url: URL {
        switch self {
        case .tiktok: return AppLinks.tiktok
        case .instagram: return AppLinks.instagram
        case .facebook: return AppLinks.facebook
        }
    }

    /// The template glyph in the asset catalog.
    var glyph: String { "social-\(rawValue)" }

    /// What VoiceOver reads for the link: "MUSQ on TikTok".
    var spoken: String {
        String(localized: "MUSQ on \(name)",
               comment: "VoiceOver: a link to MUSQ's account on a social network, e.g. MUSQ on TikTok")
    }
}

/// A round badge in the network's colours with its white glyph: TikTok
/// black with the cyan and red edges of its logo, Instagram's warm
/// gradient, Facebook blue (the site's `.page-social` look).
struct SocialBadge: View {
    var account: SocialAccount
    var size: CGFloat

    var body: some View {
        ZStack {
            background
            glyph
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .overlay {
            // Black reads on the dark card only with an edge.
            if account == .tiktok {
                Circle().strokeBorder(Color.white.opacity(0.22), lineWidth: 1)
            }
        }
        .shadow(color: .black.opacity(0.12), radius: 4, y: 2)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var background: some View {
        switch account {
        case .tiktok:
            Color.black
        case .instagram:
            // CSS "radial-gradient(circle at 30% 107%, …)": the farthest
            // corner (top right) is about 1.28 sizes from that centre.
            RadialGradient(stops: [
                .init(color: Color(hex: 0xFDF497), location: 0),
                .init(color: Color(hex: 0xFDF497), location: 0.05),
                .init(color: Color(hex: 0xFD5949), location: 0.45),
                .init(color: Color(hex: 0xD6249F), location: 0.60),
                .init(color: Color(hex: 0x285AEB), location: 0.90),
            ], center: UnitPoint(x: 0.3, y: 1.07), startRadius: 0, endRadius: size * 1.28)
        case .facebook:
            Color(hex: 0x1877F2)
        }
    }

    @ViewBuilder
    private var glyph: some View {
        let side = size * (account == .facebook ? 0.5 : 0.46)
        let shape = Image(account.glyph)
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .frame(width: side, height: side)
        if account == .tiktok {
            ZStack {
                shape.foregroundStyle(Color(hex: 0x25F4EE)).offset(x: -1, y: -1)
                shape.foregroundStyle(Color(hex: 0xFE2C55)).offset(x: 1, y: 1)
                shape.foregroundStyle(Color.white)
            }
        } else {
            shape.foregroundStyle(Color.white)
        }
    }
}

#Preview {
    HStack(spacing: 24) {
        ForEach(SocialAccount.allCases) { SocialBadge(account: $0, size: 48) }
    }
    .padding()
}
