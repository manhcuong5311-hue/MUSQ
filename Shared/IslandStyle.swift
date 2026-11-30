//
//  IslandStyle.swift
//  Shared
//
//  The look of the Dynamic Island, Lock Screen activities and widgets,
//  picked by the owner/user and shared through the App Group:
//    bold    — black, vivid orange ring, big numbers (MUSQ brand)
//    glass   — translucent material, a colour per metric (water blue, kcal orange)
//    minimal — monochrome, thin rings, typographic
//

import Foundation

nonisolated enum IslandStyle: String, Codable, CaseIterable, Hashable, Sendable {
    case bold
    case glass
    case minimal

    static let `default`: IslandStyle = .bold

    var title: String {
        switch self {
        case .bold: String(localized: "islandStyle.bold", defaultValue: "Bold", comment: "Island style name")
        case .glass: String(localized: "islandStyle.glass", defaultValue: "Glass", comment: "Island style name")
        case .minimal: String(localized: "islandStyle.minimal", defaultValue: "Minimal", comment: "Island style name")
        }
    }

    /// The style in the shared suite (what widgets and activities draw).
    static var current: IslandStyle {
        get {
            AppGroup.defaults.string(forKey: AppGroup.Key.islandStyle)
                .flatMap(IslandStyle.init(rawValue:)) ?? .default
        }
        set { AppGroup.defaults.set(newValue.rawValue, forKey: AppGroup.Key.islandStyle) }
    }

    /// App only, call once at launch: copies a DEBUG `-island.style glass`
    /// launch argument into the shared suite (the extension never sees the
    /// app's launch arguments). Returns true when it changed the style.
    @discardableResult
    static func applyLaunchArgument() -> Bool {
        #if DEBUG
        if let raw = UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain)[AppGroup.Key.islandStyle] as? String,
           let style = IslandStyle(rawValue: raw), style != current {
            current = style
            return true
        }
        #endif
        return false
    }
}

/// The steps colour the member picked in the app (Profile › Settings ›
/// Apple Health › Colors; the app's `StepsTone`, whose raw values these
/// are), shared through the App Group (2026-11-30 review: one steps colour
/// everywhere — the island and the Lock Screen card drew a fixed teal while
/// Today's card, the dock and Progress drew the pick). The app also stamps
/// it on the Today activity's state, as it does the style, so unsigned lab
/// builds (no shared App Group) draw it too. Each look decides how to use
/// it (`WidgetTheme.steps`; minimal stays monochrome).
nonisolated enum StepsHue: String, Codable, CaseIterable, Hashable, Sendable {
    case teal, lime, aqua

    /// The pick in the shared suite; teal (the app's default) until the app
    /// has written one.
    static var current: StepsHue {
        get {
            AppGroup.defaults.string(forKey: AppGroup.Key.stepsTone)
                .flatMap(StepsHue.init(rawValue:)) ?? .teal
        }
        set { AppGroup.defaults.set(newValue.rawValue, forKey: AppGroup.Key.stepsTone) }
    }
}
