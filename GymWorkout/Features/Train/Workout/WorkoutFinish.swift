//
//  WorkoutFinish.swift
//  GymWorkout
//
//  The end of a workout gone through in the player (2026-12-24): the ring
//  closed in green, or in orange as far as it got with sets left; the mascot
//  in it, what was done in three numbers, and the button that completes the
//  workout.
//

import SwiftUI

struct WorkoutFinish: View {
    let run: WorkoutRun
    let place: WorkoutPlace

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var summary = WorkoutRun.Summary()
    @State private var cheer = MascotPerformance(move: .celebrate, fps: 11, sequence: Array(0..<12) + Array(0...2))
    @State private var isDrawn = false

    var body: some View {
        ZStack {
            WorkoutGround(isStrong: true)
            VStack(spacing: 0) {
                Spacer(minLength: 0)
                if !place.isShort { ring }
                Text("Workout done!", comment: "The end of a workout in the workout player, large, under the cheering mascot")
                    .workoutFont(40, .bold)
                    .foregroundStyle(DS.silver)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .padding(.top, diameter * 0.12)
                    .accessibilityAddTraits(.isHeader)
                if summary.left > 0 {
                    Text("\(summary.left) sets not done yet",
                         comment: "Asked by Complete Workout while sets are left, 1 or more: 1 set not done yet, 35 sets not done yet")
                        .workoutFont(18, .medium)
                        .foregroundStyle(ProgressTone.text2)
                        .padding(.top, 6)
                }
                if summary.records > 0 {
                    Label {
                        Text("\(summary.records) new records", comment: "Week recap: personal records set this week, 1 or more; the exercise names follow")
                    } icon: {
                        Image(systemName: "trophy.fill").accessibilityHidden(true)
                    }
                    .workoutFont(18, .semibold)
                    .foregroundStyle(DS.rhythmDue)
                    .padding(.top, 6)
                }
                Spacer(minLength: 0)
                numbers
                WorkoutGoButton(title: String(localized: "Complete Workout"), symbol: "checkmark", height: place.plainGoHeight) {
                    // The tick of the last set isn't the answer to this.
                    guard !run.justMoved else { return }
                    run.completeWorkout()
                    WorkoutPlayer.shared.closeFinished()
                }
                .keyboardShortcut(.defaultAction)
                .padding(.top, 14)
            }
            .padding(.top, place.headerBottom)
            .padding(.bottom, place.plainFoot)
            .padding(.horizontal, WorkoutPlace.panelInset)
            .frame(width: place.plainWidth)
        }
        .frame(width: place.size.width, height: place.size.height)
        .onAppear {
            summary = run.summary
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.9).delay(0.15)) { isDrawn = true }
            AccessibilityNotification.ScreenChanged().post()
        }
        .onChange(of: run.session) { summary = run.summary }
    }

    private var diameter: CGFloat {
        let rest = place.headerBottom + place.plainFoot + place.plainGoHeight + 14 + 132 + 130
        return max(90, min(place.form == .phone ? 284 : 320, place.size.height - rest, place.plainWidth - 110))
    }

    private var ring: some View {
        let line = diameter * 0.07
        return ZStack {
            Circle().fill(WorkoutTone.row).padding(line - 0.5)
            Circle().inset(by: line / 2).stroke(ProgressTone.idle, lineWidth: line)
            Circle()
                .inset(by: line / 2)
                .trim(from: 0, to: isDrawn || reduceMotion ? max(summary.share, 0.004) : 0.004)
                .stroke(LinearGradient(colors: GoalTone(share: summary.share).ends, startPoint: .top, endPoint: .bottom),
                        style: StrokeStyle(lineWidth: line, lineCap: .round))
                .rotationEffect(.degrees(-90))
            MascotPlayer(performance: cheer, standHeight: diameter * 0.5)
                .offset(y: diameter * 0.04)
        }
        .frame(width: diameter, height: diameter)
        .accessibilityHidden(true)
    }

    private var numbers: some View {
        HStack(spacing: 0) {
            number(summary.exercises, one: String(localized: "workout.end.exercise", defaultValue: "Exercise", comment: "The end of a workout: under the number 1"),
                   String(localized: "Exercises"))
            number(summary.sets, one: String(localized: "workout.end.set", defaultValue: "Set", comment: "The end of a workout: one set done, under the number 1"),
                   String(localized: "Sets"))
            number(summary.minutes, one: String(localized: "workout.end.minute", defaultValue: "Minute", comment: "The end of a workout: under the number 1"),
                   String(localized: "workout.minutes", defaultValue: "Minutes", comment: "The end of a workout: under how many minutes it took"))
        }
        .frame(height: 132)
        .background(RoundedRectangle(cornerRadius: 38, style: .continuous).fill(WorkoutTone.row)
            .shadow(color: .black.opacity(0.045), radius: 10, y: 3))
    }

    private func number(_ value: Int, one: String, _ many: String) -> some View {
        VStack(spacing: -2) {
            Text(verbatim: value.formatted())
                .workoutFont(50, .semibold, digits: true)
                .foregroundStyle(DS.silver)
                .contentTransition(.numericText())
            Text(verbatim: value == 1 ? one : many)
                .workoutFont(18, .medium)
                .foregroundStyle(ProgressTone.text2)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.5)
        .padding(.horizontal, 6)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}
