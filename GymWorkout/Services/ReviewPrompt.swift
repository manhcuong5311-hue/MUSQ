//
//  ReviewPrompt.swift
//  GymWorkout
//
//  Asks for an App Store rating at a moment the app has just been useful.
//  The system shows the prompt at most three times a year and may skip any
//  request (a development build always shows it, TestFlight never does), so
//  the moments below are the only ones worth spending it on.
//
//  The moments that ask:
//  - A finished workout, the 3rd, 10th, 25th and 60th: the first moment,
//    from when MUSQ was a workout log, and still its core.
//  - The AI goal photo, once the member has seen it (2026-11-30, owner:
//    "cho rating sau khi users làm ảnh AI mục tiêu"): the app's biggest
//    "wow". It asks once the photo's sheet has closed on the photo it kept,
//    or the Goal page that sheet opened into, so it never covers the photo
//    itself, and never after a sheet closed on a failure, the allowance's
//    upsell or a photo backed out of; a photo whose ask was held back asks
//    after the Goal page is next closed. Deleting the photo or reporting it
//    as a bad image drops its ask (`goalPhotoDiscarded`): those are the
//    members least happy with it. Once per photo made.
//  - The step goal reached on a second day (2026-11-30, "và 2 cái nữa tuỳ
//    bạn xếp"), as Today's steps card shows it, in view with Today on
//    screen: a habit starting, not a lucky first day. Once, ever.
//  - Breakfast, lunch and dinner all logged on a third day (2026-11-30), the
//    food card's "meals3" moment, its three tiles popping: the food log has
//    become a routine. A third day rather than a second, since logging
//    every meal is more work than a walk, and a rating should come once
//    that work is clearly paying off. Once, ever.
//
//  Every moment shares the same limits:
//  - at most one ask per app version, whichever moment it was;
//  - none in the first two days after the first launch (`noteLaunch`): a
//    rating is asked of people who know the app by now;
//  - never over a sheet, a full-screen cover or a full-screen ad, and never
//    during a running workout (`workoutRunning`), checked again as it asks;
//  - always a short beat after the moment itself, once its own animation
//    and haptic have played.
//  A moment that was due but held back by one of them is picked up the next
//  time it comes round: the next finished workout, the next day the step
//  goal or all three meals are in, the Goal page closed again.
//
//  `-review.demo workout|goalphoto|steps|meals` (DEBUG): that moment asks
//  once, a moment after launch (`runDemo`) or wherever it comes round
//  first, past its own count and the shared limits except the sheet and
//  workout checks, and nothing is remembered.
//

import StoreKit
import SwiftUI
import UIKit

enum ReviewPrompt {
    /// The moments that may ask; the raw values are the demo's names.
    enum Moment: String {
        case workout
        case goalPhoto = "goalphoto"
        case steps
        case meals
    }

    /// Completed-workout counts worth asking at. A milestone missed (an ad was
    /// showing) is picked up at the next finished workout.
    private static let milestones = [3, 10, 25, 60]
    /// Days with the step goal reached before the steps moment asks.
    private static let stepDaysToAsk = 2
    /// Days with breakfast, lunch and dinner all logged before the meals
    /// moment asks.
    private static let mealDaysToAsk = 3
    /// No moment asks this soon after the first launch.
    private static let firstLaunchGrace: TimeInterval = 2 * 24 * 3600

    private static let askedCountKey = "reviewPrompt.askedAtCount"
    private static let askedVersionKey = "reviewPrompt.askedVersion"
    private static let firstLaunchKey = "reviewPrompt.firstLaunch"
    /// A goal photo made and not asked about yet.
    private static let goalPhotoPendingKey = "reviewPrompt.goalPhotoPending"
    /// The days ("2026-11-30") each counted moment came round on, newest
    /// last; a few are kept, enough to count to its threshold.
    private static let stepDaysKey = "reviewPrompt.stepGoalDays"
    private static let mealDaysKey = "reviewPrompt.mealDays"
    /// The once-ever moments that have asked.
    private static let spentKey = "reviewPrompt.spent"

    /// Whether a workout is under way: RootView points it at the store, as it
    /// does the ads' own (`Ads.workoutInProgress`), but without the rest
    /// timer, which can still be counting after Complete Workout.
    static var workoutRunning: () -> Bool = { false }

    /// An ask waiting out its beat, so two moments coming round together
    /// don't both wait; the second is picked up the next time.
    private static var waiting = false

    private static var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }

    // MARK: - Launch

    /// Keeps the first launch, once: no moment asks for two days after it.
    /// A member who used MUSQ before this was kept (an update) counts from
    /// their first logged workout or meal when that's earlier, so the two
    /// days don't start over for them.
    static func noteLaunch(earliestUse: Date?) {
        let defaults = UserDefaults.standard
        guard defaults.object(forKey: firstLaunchKey) == nil else { return }
        let now = Date()
        defaults.set(min(now, earliestUse ?? now), forKey: firstLaunchKey)
    }

    // MARK: - Moments

    /// Call right after a workout is completed, with the new total.
    @MainActor
    static func workoutCompleted(count: Int, request: RequestReviewAction) {
        let askedAt = UserDefaults.standard.integer(forKey: askedCountKey)
        guard isDemo(.workout) || milestones.contains(where: { $0 > askedAt && $0 <= count }) else { return }
        // Past the full-screen ad's 1.2 s delay, so the two never meet.
        ask(.workout, after: .seconds(2.5), request: request) {
            UserDefaults.standard.set(count, forKey: askedCountKey)
        }
    }

    /// A goal photo has been made and is on screen (`GoalPhotoSheet`); the
    /// ask waits for its sheet to close (`goalPhotoClosed`).
    static func goalPhotoMade() {
        UserDefaults.standard.set(true, forKey: goalPhotoPendingKey)
    }

    /// The goal photo was deleted, or reported as a bad image: nothing is
    /// asked about it, then or later (review, 2026-11-30: the ask came a
    /// second after "Delete it"). The next photo made asks again.
    static func goalPhotoDiscarded() {
        UserDefaults.standard.removeObject(forKey: goalPhotoPendingKey)
    }

    /// The goal photo's sheet, closed on the photo it kept, or the Goal page,
    /// has closed with nothing opening after it and the goal still kept
    /// (`GoalLauncher`): asks about a photo made and not asked about yet.
    @MainActor
    static func goalPhotoClosed(request: RequestReviewAction) {
        guard isDemo(.goalPhoto) || UserDefaults.standard.bool(forKey: goalPhotoPendingKey) else { return }
        // A sheet takes about a third of a second to go down; then a beat.
        ask(.goalPhoto, after: .seconds(1), request: request) {
            UserDefaults.standard.removeObject(forKey: goalPhotoPendingKey)
        }
    }

    /// Today's steps card shows the step goal reached on `date`'s day, in
    /// view (`TodayStepsCard`). The day counts once, however often it shows.
    @MainActor
    static func stepGoalReached(on date: Date, request: RequestReviewAction) {
        let demo = isDemo(.steps)
        let days = demo ? stepDaysToAsk : note(date, in: stepDaysKey)
        guard days >= stepDaysToAsk, demo || !isSpent(.steps) else { return }
        ask(.steps, after: .seconds(1.5), request: request) { spend(.steps) }
    }

    /// The food card's three tiles pop: breakfast, lunch and dinner all
    /// logged on the waking day starting at `day` (`TodayFoodCard`), once a
    /// day (`SuccessMoments`).
    @MainActor
    static func allMealsLogged(on day: Date, request: RequestReviewAction) {
        let demo = isDemo(.meals)
        let days = demo ? mealDaysToAsk : note(day, in: mealDaysKey)
        guard days >= mealDaysToAsk, demo || !isSpent(.meals) else { return }
        // Once the tiles' pop, about half a second after the stamp, has settled.
        ask(.meals, after: .seconds(2), request: request) { spend(.meals) }
    }

    // MARK: - The shared limits

    /// Asks after `delay` if every shared limit allows it: checked first, so a
    /// held-back moment isn't kept waiting, and again as it asks, when a
    /// sheet or an ad may have come up, another moment asked or a workout
    /// begun. `asked` keeps the moment's own record, only once it has really
    /// asked.
    @MainActor
    private static func ask(_ moment: Moment, after delay: Duration, request: RequestReviewAction,
                            asked: @escaping () -> Void) {
        let demo = isDemo(moment)
        guard !waiting, demo || isAllowed(at: Date()), !workoutRunning() else { return }
        waiting = true
        Task { @MainActor in
            defer { waiting = false }
            try? await Task.sleep(for: delay)
            guard demo || isAllowed(at: Date()), !isCoveredByModal, !workoutRunning() else { return }
            if demo {
                #if DEBUG
                demoTaken = true
                #endif
            } else {
                UserDefaults.standard.set(version, forKey: askedVersionKey)
                asked()
            }
            request()
        }
    }

    /// Not asked yet in this version, and two days past the first launch.
    private static func isAllowed(at now: Date) -> Bool {
        let defaults = UserDefaults.standard
        guard defaults.string(forKey: askedVersionKey) != version,
              let first = defaults.object(forKey: firstLaunchKey) as? Date else { return false }
        return now.timeIntervalSince(first) >= firstLaunchGrace
    }

    @MainActor
    private static var isCoveredByModal: Bool {
        let scene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }
        guard let scene else { return true }
        return scene.windows.contains { $0.isKeyWindow && $0.rootViewController?.presentedViewController != nil }
    }

    // MARK: - Counting days

    /// Adds `date`'s day to the list under `key`, once, and returns how many
    /// days the list holds.
    private static func note(_ date: Date, in key: String) -> Int {
        let defaults = UserDefaults.standard
        var days = defaults.stringArray(forKey: key) ?? []
        let day = dayKey(date)
        if !days.contains(day) {
            days = Array((days + [day]).suffix(7))
            defaults.set(days, forKey: key)
        }
        return days.count
    }

    private static func isSpent(_ moment: Moment) -> Bool {
        UserDefaults.standard.stringArray(forKey: spentKey)?.contains(moment.rawValue) == true
    }

    private static func spend(_ moment: Moment) {
        let defaults = UserDefaults.standard
        var spent = defaults.stringArray(forKey: spentKey) ?? []
        guard !spent.contains(moment.rawValue) else { return }
        spent.append(moment.rawValue)
        defaults.set(spent, forKey: spentKey)
    }

    /// "2026-11-30" by the device's calendar.
    private static func dayKey(_ date: Date) -> String {
        let parts = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return "\(parts.year ?? 0)-\(parts.month ?? 0)-\(parts.day ?? 0)"
    }

    // MARK: - Checks

    /// The launch arguments' demo moment, before it has asked.
    private static func isDemo(_ moment: Moment) -> Bool {
        #if DEBUG
        return demo == moment && !demoTaken
        #else
        return false
        #endif
    }

    #if DEBUG
    /// `-review.demo workout|goalphoto|steps|meals`, read through the
    /// standard defaults like every `-key value` launch argument.
    static var demo: Moment? {
        UserDefaults.standard.string(forKey: "review.demo").flatMap { Moment(rawValue: $0.lowercased()) }
    }

    private static var demoTaken = false

    /// RootView, a moment after launch: the demo's moment comes round
    /// through its own entry point, as if it had just happened.
    @MainActor
    static func runDemo(request: RequestReviewAction) {
        guard let demo, !demoTaken else { return }
        switch demo {
        case .workout: workoutCompleted(count: milestones[0], request: request)
        case .goalPhoto: goalPhotoClosed(request: request)
        case .steps: stepGoalReached(on: Date(), request: request)
        case .meals: allMealsLogged(on: Date(), request: request)
        }
    }
    #endif
}
