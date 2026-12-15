//
//  AppDelegate.swift
//  GymWorkout
//
//  The launch hook SwiftUI's App doesn't have (2026-11-30, steps on the
//  Dynamic Island and the Lock Screen): Apple Health's steps observer is
//  registered here, while the app finishes launching and before any scene,
//  as HealthKit's background delivery needs — when new steps wake MUSQ in
//  the background, the update is delivered to the observer registered at
//  launch; one registered later, from a view, would miss the wake that
//  launched the app (and no scene is made for it anyway). The live stores
//  are made here then (`AppStores`), as a Live Activity button does when it
//  wakes the app with no scene.
//

import UIKit

final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        // Once Health was asked: the observer and background delivery
        // (`AppleHealth.watchSteps`); a new count then reaches the snapshot,
        // the Today Live Activity and the Steps widget (`onStepsRead`).
        AppStores.shared.health.watchSteps()
        return true
    }

    // Friends' notifications (2026-12-14). Firebase doesn't swizzle here
    // (FirebaseAppDelegateProxyEnabled is off), so Apple's token is passed on.
    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        FriendsPushService.shared.received(deviceToken)
    }
}
