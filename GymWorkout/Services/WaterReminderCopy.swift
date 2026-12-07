//
//  WaterReminderCopy.swift
//  GymWorkout
//
//  What the water reminders say (2026-12-05). The owner found the one
//  fixed line every time rigid: each reminder now says something of its
//  own, a friendly nudge, a practical tip or what water does for you, from
//  27 messages written for the part of the day they go off in.
//
//  - Parts of the day: morning (5-10: the night's loss, focus, coffee and
//    breakfast), midday (11-13: lunch, the heat), afternoon (14-17: the
//    slump, before an evening workout), evening (18-20: after training,
//    dinner) and late (21 on: a few sips, so sleep isn't broken). The
//    training lines ask rather than assume ("Training later?"): reminders
//    don't know when the member trains.
//  - Chosen by the day and the hour, never at random, so re-laying the
//    reminders each time the app opens keeps every slot's words. A part's
//    messages take turns in order, each day carrying on where the day
//    before stopped: none comes back before the part's others have had
//    their turn, two reminders in a row never match (across midnight too),
//    and the same hour tomorrow says something else. Every setting the
//    pickers allow (from 5-12, until 14-23, every 1-3 h) has no more
//    reminders in a part than the part has messages, so a day never
//    repeats one.
//  - Benefits are the well-established ones (focus and energy, muscles and
//    training, keeping cool, joints, kidneys, headaches, thirst taken for
//    hunger), said gently ("can help", "may"): no medical promises.
//  - A few name the day's target as the Today card writes it
//    (`DailyStore.litres`). Titles stay within about 30 characters, bodies
//    about 110; at most one emoji in a message, and few messages have one.
//

import Foundation

enum WaterReminderCopy {

    struct Message {
        let title: String
        let body: String
    }

    /// The part of the day a reminder goes off in; each has its own words.
    enum Part {
        case morning, midday, afternoon, evening, late

        init(hour: Int) {
            switch hour {
            case 5..<11: self = .morning
            case 11..<14: self = .midday
            case 14..<18: self = .afternoon
            case 18..<21: self = .evening
            default: self = .late
            }
        }
    }

    /// The words for the reminder at `hour` on `day`, one of that day's
    /// reminder `hours`; `target` is the day's water in millilitres.
    static func message(hour: Int, among hours: [Int], on day: Date, target: Int,
                        calendar: Calendar = .current) -> Message {
        let part = Part(hour: hour)
        let pool = messages(for: part, target: DailyStore.litres(target))
        // This part's reminders in the day, in order, and this one's place.
        let slots = hours.filter { Part(hour: $0) == part }.sorted()
        let place = slots.firstIndex(of: hour) ?? 0
        // Each day carries on where the day before stopped. A day that used
        // the part's whole pool would give every hour the same words daily,
        // so then each day moves on one more.
        let perDay = max(1, slots.count)
        let step = perDay % pool.count == 0 ? perDay + 1 : perDay
        let turn = (dayNumber(day, calendar: calendar) * step + place) % pool.count
        return pool[turn < 0 ? turn + pool.count : turn]
    }

    /// Days from 1 January 2026 to `day`'s date, Gregorian in the current
    /// time zone: one more each day whatever the calendar setting, across
    /// daylight-saving changes too; negative before 2026.
    static func dayNumber(_ day: Date, calendar: Calendar = .current) -> Int {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = calendar.timeZone
        guard let start = gregorian.date(from: DateComponents(year: 2026, month: 1, day: 1)) else { return 0 }
        return gregorian.dateComponents([.day], from: start, to: gregorian.startOfDay(for: day)).day ?? 0
    }

    // MARK: - The words

    /// A part's messages in the order they take turns: nudges, tips and
    /// benefits alternate, and no two with an emoji sit side by side.
    /// `target` is the day's water, written ("2.5 L").
    private static func messages(for part: Part, target: String) -> [Message] {
        switch part {
        case .morning:
            return [
                Message(title: String(localized: "Good morning ☀️", comment: "Water reminder title, morning"),
                        body: String(localized: "You lose water overnight through breath and sweat. A glass this morning helps put it back.",
                                     comment: "Water reminder body, morning")),
                Message(title: String(localized: "Keep it in sight", comment: "Water reminder title, morning"),
                        body: String(localized: "Fill your bottle and keep it where you can see it. Water in view is water you'll drink.",
                                     comment: "Water reminder body, morning")),
                Message(title: String(localized: "Fuel your focus", comment: "Water reminder title, morning"),
                        body: String(localized: "Even mild dehydration can make it harder to concentrate. A glass now can help you stay sharp.",
                                     comment: "Water reminder body, morning")),
                Message(title: String(localized: "Coffee time?", comment: "Water reminder title, morning"),
                        body: String(localized: "Pour a glass of water to go with it. Pairing water with a daily habit helps it stick.",
                                     comment: "Water reminder body, morning: a glass of water beside the morning coffee")),
                Message(title: String(localized: "Today's target: \(target) 💧",
                                      comment: "Water reminder title, morning; the day's water target, e.g. Today's target: 2.5 L"),
                        body: String(localized: "Little and often gets you there: a glass every hour or two, no big catch-up needed.",
                                     comment: "Water reminder body, morning, under the day's target")),
                Message(title: String(localized: "Beat the thirst", comment: "Water reminder title, morning"),
                        body: String(localized: "Thirst tends to show up a little late. Sip before you feel it, not after.",
                                     comment: "Water reminder body, morning")),
                Message(title: String(localized: "A glass with breakfast", comment: "Water reminder title, morning"),
                        body: String(localized: "Have a glass with each meal and that's three easy glasses before you know it.",
                                     comment: "Water reminder body, morning")),
            ]
        case .midday:
            return [
                Message(title: String(localized: "Lunch break?", comment: "Water reminder title, around lunch"),
                        body: String(localized: "Have a glass of water with your meal. Your afternoon self will thank you.",
                                     comment: "Water reminder body, around lunch")),
                Message(title: String(localized: "Hungry, or thirsty?", comment: "Water reminder title, around lunch"),
                        body: String(localized: "Thirst can feel a lot like hunger. Try a glass of water first, then see how you feel.",
                                     comment: "Water reminder body, around lunch")),
                Message(title: String(localized: "Feeling the heat?", comment: "Water reminder title, around lunch"),
                        body: String(localized: "Water helps you sweat and stay cool. Hot day or sweaty session? Drink a little extra.",
                                     comment: "Water reminder body, around lunch")),
                Message(title: String(localized: "Quick hydration check", comment: "Water reminder title, around lunch"),
                        body: String(localized: "Pale yellow urine usually means you're drinking enough. Darker? Time for a glass.",
                                     comment: "Water reminder body, around lunch")),
                Message(title: String(localized: "Time for water", comment: "Water reminder title, around lunch"),
                        body: String(localized: "A glass now keeps you on track for \(target) today.",
                                     comment: "Water reminder body, around lunch; the day's water target, e.g. 2.5 L")),
            ]
        case .afternoon:
            return [
                Message(title: String(localized: "Afternoon slump?", comment: "Water reminder title, afternoon"),
                        body: String(localized: "Tiredness can be a sign you're low on fluids. Try a glass of water before another coffee.",
                                     comment: "Water reminder body, afternoon")),
                Message(title: String(localized: "Training later? 💪", comment: "Water reminder title, afternoon"),
                        body: String(localized: "Sip a glass or two this afternoon. Starting hydrated can help you train harder and feel better.",
                                     comment: "Water reminder body, afternoon, before an evening workout")),
                Message(title: String(localized: "Clear head", comment: "Water reminder title, afternoon"),
                        body: String(localized: "Being even a little low on fluids can bring on a headache. A glass now may help keep it away.",
                                     comment: "Water reminder body, afternoon")),
                Message(title: String(localized: "Make it tasty 🍋", comment: "Water reminder title, afternoon"),
                        body: String(localized: "Plain water getting boring? Add a slice of lemon, some cucumber or a few mint leaves.",
                                     comment: "Water reminder body, afternoon")),
                Message(title: String(localized: "Refill time", comment: "Water reminder title, afternoon"),
                        body: String(localized: "Stand up, stretch, refill your bottle. Two small wins in one go.",
                                     comment: "Water reminder body, afternoon")),
                Message(title: String(localized: "Muscles are mostly water", comment: "Water reminder title, afternoon"),
                        body: String(localized: "About three-quarters, in fact. Staying hydrated can help them work and recover well.",
                                     comment: "Water reminder body, afternoon, under the title Muscles are mostly water")),
                Message(title: String(localized: "Snack smart", comment: "Water reminder title, afternoon"),
                        body: String(localized: "Watermelon, oranges and strawberries are packed with water, so a juicy snack helps hydrate you too.",
                                     comment: "Water reminder body, afternoon")),
            ]
        case .evening:
            return [
                Message(title: String(localized: "Workout today?", comment: "Water reminder title, evening"),
                        body: String(localized: "Sweat takes water with it. Sip before and after your session to help your body recover.",
                                     comment: "Water reminder body, evening")),
                Message(title: String(localized: "Joints need water too", comment: "Water reminder title, evening"),
                        body: String(localized: "Water helps cushion your joints and keep them moving smoothly. One more glass?",
                                     comment: "Water reminder body, evening")),
                Message(title: String(localized: "Water with dinner", comment: "Water reminder title, evening"),
                        body: String(localized: "Add a glass to dinner. It's an easy step toward \(target) today.",
                                     comment: "Water reminder body, evening; the day's water target, e.g. 2.5 L")),
                Message(title: String(localized: "Help your kidneys", comment: "Water reminder title, evening"),
                        body: String(localized: "Water helps your kidneys flush out waste. Steady sips through the day make their job easier.",
                                     comment: "Water reminder body, evening")),
                Message(title: String(localized: "Before it gets late", comment: "Water reminder title, evening"),
                        body: String(localized: "Get most of today's water in before late evening, so sleep isn't broken by bathroom trips.",
                                     comment: "Water reminder body, evening")),
            ]
        case .late:
            return [
                Message(title: String(localized: "Last sips 🌙", comment: "Water reminder title, late evening"),
                        body: String(localized: "A few sips is plenty this late. Keeping it small can help you sleep through the night.",
                                     comment: "Water reminder body, late evening")),
                Message(title: String(localized: "Ready for tomorrow", comment: "Water reminder title, late evening"),
                        body: String(localized: "Leave a glass of water by your bed, so it's the first thing you reach for in the morning.",
                                     comment: "Water reminder body, late evening")),
                Message(title: String(localized: "Wrapping up the day", comment: "Water reminder title, late evening"),
                        body: String(localized: "Every glass today counted. A few sips if you're thirsty, then rest well.",
                                     comment: "Water reminder body, late evening")),
            ]
        }
    }
}
