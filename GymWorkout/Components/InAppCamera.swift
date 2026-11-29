//
//  InAppCamera.swift
//  GymWorkout
//
//  MUSQ's own camera (2026-11-29, the owner's layout "B · light sheet"): the
//  meal scan, a Friends photo check-in and the goal photo's selfie take
//  their photo in a sheet over the app, in MUSQ's own look, where the
//  full-screen iPhone camera (UIImagePickerController) used to take over.
//
//  - The sheet: a grabber, the title and a close button; the live camera in
//    a card with 18 pt corners; a short hint under it; then the photo
//    library on the left, the shutter in the middle (a ring and a fill in
//    the foreground colour: dark on the light sheet, light on the dark one)
//    and the flash or the front/back flip on the right. On a phone the
//    sheet is as tall as that, the card at full width (a short phone keeps
//    the controls and shrinks the card); on iPad it's a form sheet 560 pt
//    wide and as tall as its content, with no grabber.
//  - Per flow (`InAppCamera.Kind`): the meal scan's card is 4:5 with white
//    corner brackets on a dashed frame, back camera and flash; a check-in's
//    is square, back camera with the flip; the goal photo's selfie, a
//    full-body photo (owner 2026-11-29), is 2:3 with a faint dashed outline
//    of a person head to toe, on the front camera first, its picture
//    mirrored as the iPhone's own camera shows it.
//  - The selfie's self-timer, for a phone propped up across the room: a
//    chip in the header goes Off › 3 s › 10 s. With it on, the shutter
//    starts a countdown, shown big on the card with a light tap each second;
//    a tap on the card or the shutter (a stop square meanwhile) cancels it,
//    as does anything that stops the camera. It starts off each time.
//  - The photo handed back is the whole frame the camera saw (the card is a
//    viewfinder, not a crop), upright (its orientation applied to the
//    pixels) and at most 2,048 px on its longer side, which is more than
//    any of the three sends; a front-camera photo is unmirrored, as the
//    iPhone's Camera saves one by default. A photo picked from the library
//    comes back the same way (`PickedPhoto`). Each flow takes it to its next
//    step as before.
//  - The capture session lives on a private serial queue
//    (`InAppCameraPipeline`): set up and started as the sheet opens,
//    stopped when it closes, while the library is open and in the
//    background, and started again on return. An interruption (another app
//    on the camera, Split View, heat) is said on the card until it ends. The
//    camera is asked for the first time; with access off the card says so
//    with Open Settings, restricted or missing it says so plainly, and the
//    library works either way.
//  - A tap on the picture focuses and exposes there. A capture flashes the
//    card white for a moment and ends with a success haptic; with Reduce
//    Motion nothing scales or turns and the flash is a soft dim. Every
//    control has a VoiceOver label, and VoiceOver hears why the camera
//    paused and a shot or pick that failed (with an error haptic).
//  - DEBUG: with no camera (the simulator) the card shows a stand-in
//    picture and the shutter hands it back, so the flows can be tried and
//    screenshotted; `-camera.photo FILE` shows that photo instead (a file in
//    the app's Documents, or a full path), `-camera.access denied|
//    restricted|unavailable` shows that state, `-camera.demo scan|
//    friends|selfie` opens that flow's sheet at launch (RootView),
//    `-camera.timer 3|10` sets the selfie's self-timer, and
//    `-camera.autoshoot` presses the shutter once.
//

import AVFoundation
import PhotosUI
import SwiftUI
import UIKit

// MARK: - Opening

/// What each flow's camera looks like and starts with, and whether there is
/// a camera to open.
enum InAppCamera {
    enum Kind: String, Identifiable {
        /// The meal scan: a 4:5 card with brackets on a dashed frame, the
        /// back camera and the flash.
        case mealScan = "scan"
        /// A Friends photo check-in: a square card, the back camera, the flip.
        case friends
        /// The goal photo's selfie, of the whole body: a 2:3 card with a
        /// head-to-toe outline, the front camera first, the flip and the
        /// self-timer.
        case selfie
        /// A saved meal's photo (2026-11-29, My meals): a square card with a
        /// dashed frame (the cards show a square), the back camera and the
        /// flash.
        case savedMeal = "meal"

        var id: Self { self }

        var title: String {
            switch self {
            case .mealScan:
                return String(localized: "Scan a meal",
                              comment: "Today: a short chip that opens the meal scan (Pro); also the scan sheet's title")
            case .friends: return String(localized: "Share a photo")
            case .selfie: return String(localized: "Your goal photo")
            case .savedMeal:
                return String(localized: "Photo of your meal",
                              comment: "Camera sheet's title when taking the photo of a saved meal (My meals)")
            }
        }

        var hint: String {
            switch self {
            case .mealScan:
                return String(localized: "Place your meal in the frame",
                              comment: "Camera sheet of the meal scan: the short hint under the camera, which shows a dashed frame")
            case .friends:
                return String(localized: "Snap it for your friends",
                              comment: "Camera sheet of a Friends photo check-in: the short hint under the camera")
            case .selfie:
                // No-break spaces keep "head to toe" on one line when it wraps.
                return String(localized: "Stand back so your whole body is in the frame, head\u{00A0}to\u{00A0}toe",
                              comment: "Camera sheet of the goal photo's selfie, a full-body photo: the short hint under the camera, which shows a dashed outline of a standing person. No-break spaces keep head to toe together")
            case .savedMeal:
                return String(localized: "Fit your plate in the square",
                              comment: "Camera sheet of a saved meal's photo (My meals): the short hint under the camera, which shows a dashed square")
            }
        }

        /// The card's width over its height: the selfie's is tall enough for
        /// a person standing, head to toe.
        var aspect: CGFloat {
            switch self {
            case .mealScan: return 4 / 5
            case .friends, .savedMeal: return 1
            case .selfie: return 2 / 3
            }
        }

        var startPosition: AVCaptureDevice.Position { self == .selfie ? .front : .back }

        /// The control right of the shutter: the front/back flip, or (the meal
        /// scan, a saved meal's photo) the flash.
        var usesFlip: Bool { self != .mealScan && self != .savedMeal }

        /// The self-timer chip in the header: the selfie only, a full-body
        /// shot taken with the phone propped up.
        var usesTimer: Bool { self == .selfie }
    }

    /// The selfie's self-timer.
    enum SelfTimer: Int, CaseIterable {
        case off = 0
        case three = 3
        case ten = 10

        var seconds: Int { rawValue }

        /// The chip's next setting: Off › 3 s › 10 s › Off.
        var next: Self {
            switch self {
            case .off: return .three
            case .three: return .ten
            case .ten: return .off
            }
        }

        /// On the chip: Off, 3s, 10s.
        var label: String {
            self == .off ? String(localized: "Off")
                : String(localized: "\(seconds)s", comment: "Seconds, abbreviated: 45s")
        }

        /// VoiceOver's value of the chip.
        var spoken: String {
            self == .off ? String(localized: "Off")
                : String(localized: "\(seconds) seconds",
                         comment: "Camera sheet: VoiceOver value of the self-timer button, e.g. 3 seconds")
        }
    }

    /// Whether this device has a camera to open: any iPhone, and DEBUG on the
    /// simulator, where the card shows a stand-in. A camera MUSQ may not use
    /// still opens the sheet, which says so and keeps the library in reach.
    static var isAvailable: Bool {
        #if DEBUG && targetEnvironment(simulator)
        return true
        #else
        return hasDevice
        #endif
    }

    /// Read once: an iPhone's cameras don't come and go.
    fileprivate nonisolated static let hasDevice = AVCaptureDevice.default(for: .video) != nil

    /// The photo's longer side at most, as `PickedPhoto` loads the library's.
    fileprivate nonisolated static let maxPixel = 2048
}

extension View {
    /// MUSQ's camera sheet for `kind` (InAppCamera.swift). `onImage` gets the
    /// photo taken or picked from the library (upright, at most 2,048 px) just
    /// before the sheet closes; `onDismiss` runs once it has closed.
    func inAppCamera(isPresented: Binding<Bool>, _ kind: InAppCamera.Kind,
                     onDismiss: (() -> Void)? = nil, onImage: @escaping (UIImage) -> Void) -> some View {
        modifier(InAppCameraPresenter(isPresented: isPresented, kind: kind, onDismiss: onDismiss, onImage: onImage))
    }
}

/// Presents the sheet, with the width it will open at (its host's) so it
/// can size itself before it has measured itself.
private struct InAppCameraPresenter: ViewModifier {
    @Binding var isPresented: Bool
    let kind: InAppCamera.Kind
    var onDismiss: (() -> Void)?
    var onImage: (UIImage) -> Void

    @State private var width: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
            .sheet(isPresented: $isPresented, onDismiss: onDismiss) {
                InAppCameraSheet(kind: kind, widthHint: width, onImage: onImage)
            }
    }
}

// MARK: - Sheet

/// Layout B: the light sheet with the camera card, its hint and the
/// library · shutter · flash or flip row (see the header). On a phone the
/// sheet is as tall as that content with the card at full width (on iPad a
/// fitted form sheet); where the screen is shorter, the card gives way.
struct InAppCameraSheet: View {
    let kind: InAppCamera.Kind
    /// The width the sheet opens at (its host's), for its height before it
    /// has measured itself; 0 when unknown.
    var widthHint: CGFloat = 0
    var onImage: (UIImage) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The presenting window's tier: a fitted form sheet on iPad.
    @Environment(\.dsLayout) private var layout
    @State private var camera: InAppCameraModel
    @State private var showsLibrary = false
    @State private var pickerItem: PhotosPickerItem?
    @State private var loadingPick = false
    /// A pick that couldn't be loaded or a shot that failed, said where the
    /// hint is.
    @State private var problem: String?
    /// Where the last tap focused, shown for a moment.
    @State private var focusMark: FocusMark?
    /// The live card's size, for VoiceOver's focus in its middle.
    @State private var cardSize: CGSize = .zero
    /// Bumped by each flip, to turn its arrows.
    @State private var flipTurns = 0
    /// A photo went to the flow: nothing else goes after it.
    @State private var delivered = false
    /// The selfie's self-timer (`usesTimer`), off each time the sheet opens.
    @State private var selfTimer: InAppCamera.SelfTimer = .off
    /// The self-timer's seconds left while it counts down; nil otherwise.
    @State private var countdown: Int?
    /// Each countdown's own id: its task runs while it's set and is
    /// cancelled, with no shot, when it's cleared or the sheet closes.
    @State private var countdownID: UUID?
    // The parts' heights and the sheet's width as laid out, none of which
    // depends on the sheet's height, for the height that fits them
    // (`fittedHeight`). Started at what they come to.
    @State private var measuredWidth: CGFloat = 0
    @State private var headerHeight: CGFloat = 44
    @State private var hintHeight: CGFloat = 32
    @State private var controlsHeight: CGFloat = 90

    /// Above the header, under the system's grabber.
    private static let topInset: CGFloat = 22
    private static let cardGap: CGFloat = 12
    private static let controlsGap: CGFloat = 16
    /// The widest the sheet's content gets, and the iPad sheet's width.
    private static let widest: CGFloat = 560

    init(kind: InAppCamera.Kind, widthHint: CGFloat = 0, onImage: @escaping (UIImage) -> Void) {
        self.kind = kind
        self.widthHint = widthHint
        self.onImage = onImage
        // Made with each new copy of this view and kept only the first time,
        // so it does nothing until `start`.
        _camera = State(initialValue: InAppCameraModel(kind: kind))
        #if DEBUG
        if kind.usesTimer, let timer = InAppCameraDebug.selfTimer { _selfTimer = State(initialValue: timer) }
        #endif
    }

    var body: some View {
        VStack(spacing: 0) {
            header
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { headerHeight = $0 }
            card
                .padding(.top, Self.cardGap)
                // First call on the height: on a short phone the card gives
                // way, never the controls.
                .layoutPriority(1)
            VStack(spacing: 0) { hintLine }
                .padding(.top, 14)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { hintHeight = $0 }
            Spacer(minLength: Self.controlsGap)
            controls
                .padding(.bottom, 14)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { controlsHeight = $0 }
        }
        .padding(.horizontal, DS.Metric.gutter)
        .padding(.top, Self.topInset)
        .frame(maxWidth: Self.widest)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { measuredWidth = $0 }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .presentationDetents(fittedHeight.map { [.height($0)] } ?? [.large])
        // A form sheet on iPad isn't dragged down; the phone's still is.
        .presentationDragIndicator(layout.isRegular ? .hidden : .visible)
        .presentationBackground(DS.surface)
        .presentationCornerRadius(DS.Metric.sheetRadius)
        // iPad ignores the phone's height detent: a form sheet as tall as
        // the content (its ideal height is `fittedHeight`), the card at full
        // width, shrinking only where the window is shorter.
        .dsSheetSizing(.fitted(width: Self.widest))
        .interactiveDismissDisabled(camera.isCapturing)
        .photosPicker(isPresented: $showsLibrary, selection: $pickerItem, matching: .images)
        .onChange(of: showsLibrary) { _, open in libraryChanged(open: open) }
        .onChange(of: pickerItem) { _, item in load(item) }
        .onChange(of: scenePhase) { _, phase in
            camera.scenePhaseChanged(phase)
            if phase != .active { stopCountdown() }
        }
        // The camera paused, stopped, switching or shooting: a countdown
        // still running stops, with no shot.
        .onChange(of: camera.canShoot) { _, canShoot in
            if !canShoot { stopCountdown() }
        }
        .onChange(of: camera.shots) { _, _ in
            if let photo = camera.taken { deliver(photo, settling: true) }
        }
        .onChange(of: camera.captureFailures) { _, _ in
            problem = String(localized: "The photo couldn't be taken. Try again.",
                             comment: "Camera sheet: a photo failed to come out of the camera")
        }
        // VoiceOver hears why the camera paused, and what went wrong (a shot
        // or a pick; `shoot` and `load` clear it first, so a repeat is said
        // again), which also buzzes.
        .onChange(of: camera.pause) { _, pause in
            if let pause { AccessibilityNotification.Announcement(pauseText(pause)).post() }
        }
        .onChange(of: problem) { _, text in
            if let text { AccessibilityNotification.Announcement(text).post() }
        }
        .sensoryFeedback(.success, trigger: camera.shots)
        .sensoryFeedback(.error, trigger: problem) { _, text in text != nil }
        // The self-timer: a light tap as it starts and at each second left.
        .sensoryFeedback(.impact(weight: .light), trigger: countdown) { _, left in left != nil }
        .sensoryFeedback(.selection, trigger: selfTimer)
        .task { await camera.start() }
        // The countdown, a second at a time, then the shot. One stopped
        // while this slept is left alone (its id is gone).
        .task(id: countdownID) {
            guard let id = countdownID else { return }
            while let left = countdown {
                try? await Task.sleep(for: .seconds(1))
                guard !Task.isCancelled, countdownID == id else { return }
                if left > 1 {
                    countdown = left - 1
                } else {
                    stopCountdown(shooting: true)
                }
            }
        }
        .onDisappear { camera.stop() }
        #if DEBUG
        // `-camera.autoshoot`: the shutter presses itself once, for a check
        // of the capture and hand-off on a simulator nobody taps (with
        // `-camera.timer`, through the countdown).
        .task {
            guard InAppCameraDebug.autoShoot else { return }
            try? await Task.sleep(for: .milliseconds(1_500))
            shutterPressed()
        }
        #endif
    }

    /// The sheet's height with the card at full width: the parts as measured
    /// (or as they come to, before), the card from the width. Beyond the
    /// screen the system stops it at full height and the card shrinks.
    private var fittedHeight: CGFloat? {
        let width = measuredWidth > 0 ? measuredWidth : min(widthHint, Self.widest)
        guard width > 0 else { return nil }
        let card = max(0, width - 2 * DS.Metric.gutter) / kind.aspect
        return (Self.topInset + headerHeight + Self.cardGap + card + hintHeight + Self.controlsGap + controlsHeight).rounded(.up)
    }

    // MARK: Header

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            Text(kind.title)
                .font(.ui(20, .bold))
                .tracking(-0.3)
                .foregroundStyle(DS.silver)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 8)
            HStack(spacing: 4) {
                // No camera to time on the access message's card.
                if kind.usesTimer, camera.status == .starting || camera.status == .live {
                    timerButton
                }
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(DS.silver.opacity(0.75))
                        .frame(width: 34, height: 34)
                        .background(Circle().fill(DS.silver.opacity(0.07)))
                        .frame(width: 44, height: 44)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .dsHover(.highlight)
                .accessibilityLabel(String(localized: "Close"))
            }
        }
    }

    /// The selfie's self-timer: each tap goes Off › 3 s › 10 s › Off, lit
    /// (filled like the flash when on) while it's set. Resting while it
    /// counts down.
    private var timerButton: some View {
        let isOn = selfTimer != .off
        return Button { selfTimer = selfTimer.next } label: {
            // As wide as the widest setting (the others hidden under it), so
            // the title never moves; the setting shown sits in the middle.
            ZStack {
                ForEach(InAppCamera.SelfTimer.allCases, id: \.self) { option in
                    timerChipContent(option).hidden()
                }
                timerChipContent(selfTimer)
            }
            .foregroundStyle(isOn ? DS.ink : DS.silver.opacity(0.75))
            .padding(.horizontal, 12)
            .frame(height: 34)
            .background(Capsule().fill(isOn ? DS.silver : DS.silver.opacity(0.07)))
            .frame(height: 44)
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .dsHover(.highlight, radius: 17)
        // Dimmed by the plain style, like the library and the flip.
        .disabled(countdown != nil)
        .accessibilityLabel(String(localized: "Self-timer", comment: "Camera sheet of the goal photo's selfie: VoiceOver label of the timer button (off, 3 or 10 seconds)"))
        .accessibilityValue(selfTimer.spoken)
        .accessibilityHint(String(localized: "Switches between off, 3 and 10 seconds.",
                                  comment: "Camera sheet: VoiceOver hint of the self-timer button"))
    }

    private func timerChipContent(_ option: InAppCamera.SelfTimer) -> some View {
        HStack(spacing: 5) {
            Image(systemName: "timer")
                .font(.system(size: 14, weight: .semibold))
            Text(option.label)
                .font(.ui(14, .semibold))
                .monospacedDigit()
                .lineLimit(1)
        }
    }

    // MARK: Card

    @ViewBuilder
    private var card: some View {
        switch camera.status {
        case .denied, .restricted, .unavailable:
            DS.silver.opacity(0.05)
                .aspectRatio(kind.aspect, contentMode: .fit)
                .overlay { accessMessage }
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .frame(maxWidth: .infinity)
        case .starting, .live:
            liveCard
        }
    }

    /// The picture (black until it comes), the flow's guide, the focus
    /// square, the self-timer's countdown, the capture flash and a pause, in
    /// the card. A tap focuses there, or stops a countdown.
    private var liveCard: some View {
        Color.black
            .aspectRatio(kind.aspect, contentMode: .fit)
            .overlay {
                feed
                    .opacity(camera.isLive ? 1 : 0)
                    .animation(.easeOut(duration: 0.25), value: camera.isLive)
            }
            .overlay {
                // The picture dims while the other camera comes on.
                Color.black
                    .opacity(camera.isSwitching ? 0.5 : 0)
                    .animation(.easeOut(duration: 0.2), value: camera.isSwitching)
                    .allowsHitTesting(false)
            }
            .overlay { InAppCameraGuide(kind: kind).allowsHitTesting(false) }
            .overlay {
                if let focusMark {
                    InAppCameraFocusSquare()
                        .position(focusMark.point)
                        .id(focusMark.id)
                        .transition(.opacity)
                        .allowsHitTesting(false)
                }
            }
            .overlay { countdownOverlay }
            .overlay { flashOverlay }
            .overlay {
                if let pause = camera.pause { pauseOverlay(pause) }
            }
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .onTapGesture(coordinateSpace: .local) { point in cardTapped(at: point) }
            .task(id: focusMark?.id) {
                guard focusMark != nil else { return }
                try? await Task.sleep(for: .milliseconds(1_100))
                withAnimation(.easeOut(duration: 0.25)) { focusMark = nil }
            }
            .onGeometryChange(for: CGSize.self) { $0.size } action: { cardSize = $0 }
            .frame(maxWidth: .infinity)
            // One VoiceOver element: the picture, why it's paused while it
            // is (the overlay's words) or the countdown, and the double-tap:
            // focus in the middle, offered only while it can focus, or stop
            // the countdown.
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(String(localized: "Camera", comment: "VoiceOver: the live camera picture in MUSQ's camera sheet"))
            .accessibilityValue(cardValue)
            .accessibilityHint(cardHint, isEnabled: countdown != nil || camera.canShoot)
            .accessibilityAction { cardTapped(at: CGPoint(x: cardSize.width / 2, y: cardSize.height / 2)) }
    }

    /// A tap on the card: it stops a countdown, else focuses there.
    private func cardTapped(at point: CGPoint) {
        if countdown != nil {
            stopCountdown()
        } else {
            focus(at: point)
        }
    }

    /// VoiceOver's value of the card: the countdown, or why it's paused.
    private var cardValue: String {
        if let countdown { return countdownText(countdown) }
        return camera.pause.map { pauseText($0) } ?? ""
    }

    private var cardHint: String {
        countdown != nil
            ? String(localized: "Double-tap to cancel the timer.",
                     comment: "VoiceOver hint on the camera picture while the self-timer counts down")
            : String(localized: "Double-tap to focus in the middle.",
                     comment: "VoiceOver hint on the live camera picture in MUSQ's camera sheet")
    }

    private func countdownText(_ seconds: Int) -> String {
        String(localized: "Taking the photo in \(seconds) seconds",
               comment: "VoiceOver on MUSQ's camera sheet: the self-timer is counting down to the shot")
    }

    @ViewBuilder
    private var feed: some View {
        #if DEBUG
        if camera.usesStandIn {
            Color.clear.overlay {
                Image(uiImage: InAppCameraDebug.picture(kind: kind, position: camera.position))
                    .resizable()
                    .scaledToFill()
            }
            .clipped()
        } else {
            preview
        }
        #else
        preview
        #endif
    }

    @ViewBuilder
    private var preview: some View {
        if let pipeline = camera.pipeline {
            InAppCameraPreview(session: pipeline.session) { camera.attach($0) }
        }
    }

    /// The self-timer's countdown, while it runs; the card takes the tap
    /// that stops it.
    @ViewBuilder
    private var countdownOverlay: some View {
        if let countdown {
            InAppCameraCountdown(seconds: countdown)
                .transition(.opacity)
                .allowsHitTesting(false)
        }
    }

    /// White for a moment as the shutter fires (`InAppCameraModel.flashes`);
    /// a soft, short dim with Reduce Motion.
    private var flashOverlay: some View {
        // The animator's closures run off the main actor: they take copies.
        let soft = reduceMotion
        return Color.white
            .keyframeAnimator(initialValue: 0.0, trigger: camera.flashes) { view, value in
                view.opacity(value)
            } keyframes: { _ in
                MoveKeyframe(soft ? 0.35 : 0.9)
                LinearKeyframe(soft ? 0.35 : 0.9, duration: 0.04)
                CubicKeyframe(0, duration: soft ? 0.2 : 0.32)
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private func pauseOverlay(_ pause: InAppCameraPause) -> some View {
        ZStack {
            Color.black.opacity(0.6)
            VStack(spacing: 10) {
                Image(systemName: "pause.circle")
                    .font(.system(size: 30, weight: .regular))
                    .accessibilityHidden(true)
                Text(pauseText(pause))
                    .font(.ui(14.5, .medium))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .foregroundStyle(.white.opacity(0.9))
            .padding(24)
        }
        .transition(.opacity)
    }

    private func pauseText(_ pause: InAppCameraPause) -> String {
        switch pause {
        case .otherApp:
            return String(localized: "Another app is using the camera.",
                          comment: "Camera sheet: the camera paused because another app took it")
        case .sharedScreen:
            return String(localized: "The camera can't run while MUSQ shares the screen with another app.",
                          comment: "Camera sheet on iPad: the camera paused in Split View or Slide Over")
        case .heat:
            return String(localized: "The camera is paused while your \(DS.deviceNoun) cools down.",
                          comment: "Camera sheet: the camera paused by the system because the device is hot; iPhone or iPad")
        case .other:
            return String(localized: "The camera is paused.", comment: "Camera sheet: the camera paused for another reason")
        }
    }

    /// No camera to show: why, Open Settings when access is off, and the
    /// library still under it.
    private var accessMessage: some View {
        VStack(spacing: 12) {
            Image(systemName: "video.slash")
                .font(.system(size: 30, weight: .regular))
                .foregroundStyle(DS.silver.opacity(0.45))
                .accessibilityHidden(true)
            Text(accessText)
                .font(.ui(15, .medium))
                .foregroundStyle(DS.silver.opacity(0.75))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            if camera.status == .denied {
                Button {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                } label: {
                    Text("Open Settings")
                        .font(.ui(15, .semibold))
                        .foregroundStyle(DS.ink)
                        .padding(.horizontal, 22)
                        .frame(minHeight: 44)
                        .background(Capsule().fill(DS.silver))
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .dsHover(.highlight, radius: 22)
                .padding(.top, 4)
            }
        }
        .padding(24)
    }

    private var accessText: String {
        switch camera.status {
        case .denied:
            return String(localized: "Camera access is off for MUSQ. Turn it on in Settings › MUSQ, or choose a photo from your library.",
                          comment: "Camera sheet: MUSQ isn't allowed to use the camera. Settings › MUSQ is the path in the iOS Settings app")
        case .restricted:
            return String(localized: "The camera can't be used on this \(DS.deviceNoun). You can still choose a photo from your library.",
                          comment: "Camera sheet: the camera is restricted (Screen Time or a device profile); iPhone or iPad")
        default:
            return String(localized: "The camera isn't available right now. You can still choose a photo from your library.",
                          comment: "Camera sheet: the camera couldn't start")
        }
    }

    // MARK: Hint

    @ViewBuilder
    private var hintLine: some View {
        if let problem {
            Text(problem)
                .font(.ui(14.5, .semibold))
                .foregroundStyle(DS.silver.opacity(0.85))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity)
        } else if camera.status == .starting || camera.status == .live {
            Text(kind.hint)
                .font(.ui(14.5, .medium))
                .foregroundStyle(DS.silver.opacity(0.6))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity)
        }
    }

    // MARK: Controls

    /// The library, the shutter, and the flash or the flip, the shutter
    /// centred whatever shows beside it. While the self-timer counts down
    /// the shutter is its stop and the others rest.
    private var controls: some View {
        HStack(spacing: 0) {
            libraryButton
                .frame(maxWidth: .infinity)
            Button(action: shutterPressed) { Color.clear }
                .buttonStyle(InAppCameraShutterStyle(stops: countdown != nil))
                // The capsule hover is a circle on the round shutter.
                .dsHover(.highlight)
                .disabled(!camera.canShoot || loadingPick)
                .accessibilityLabel(countdown != nil
                    ? String(localized: "Cancel timer",
                             comment: "Camera sheet: VoiceOver label of the shutter while the self-timer counts down; it stops the countdown")
                    : String(localized: "Take photo",
                             comment: "Button that opens the camera; half the screen's width, beside Choose photo"))
            rightControl
                .frame(maxWidth: .infinity)
        }
    }

    private var libraryButton: some View {
        Button { showsLibrary = true } label: {
            ZStack {
                if loadingPick {
                    ProgressView()
                        .tint(DS.silver)
                } else {
                    Image(systemName: "photo.on.rectangle")
                        .font(.system(size: 19, weight: .semibold))
                }
            }
            .foregroundStyle(DS.silver)
            .frame(width: 52, height: 52)
            .background(Circle().fill(DS.silver.opacity(0.07)))
            .overlay(Circle().strokeBorder(DS.silver.opacity(0.1), lineWidth: 1))
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .dsHover(.highlight)
        .disabled(loadingPick || camera.isCapturing || countdown != nil)
        .accessibilityLabel(String(localized: "Choose from library"))
    }

    @ViewBuilder
    private var rightControl: some View {
        if kind.usesFlip, camera.canFlip {
            roundButton(symbol: "arrow.triangle.2.circlepath", isOn: false,
                        label: String(localized: "Switch camera", comment: "Camera sheet: VoiceOver label of the front/back camera button"),
                        value: camera.position == .front
                            ? String(localized: "Front camera", comment: "Camera sheet: VoiceOver value of the switch camera button")
                            : String(localized: "Back camera", comment: "Camera sheet: VoiceOver value of the switch camera button")) {
                flipTurns += 1
                camera.flip()
            }
            .rotationEffect(.degrees(reduceMotion ? 0 : Double(flipTurns) * 180))
            .animation(.snappy(duration: 0.35), value: flipTurns)
            .disabled(!camera.canShoot || countdown != nil)
        } else if !kind.usesFlip, camera.hasLight {
            roundButton(symbol: camera.lightOn ? "bolt.fill" : "bolt.slash.fill", isOn: camera.lightOn,
                        label: String(localized: "Flash", comment: "Camera sheet: VoiceOver label of the flash button"),
                        value: camera.lightOn
                            ? String(localized: "On", comment: "Camera sheet: VoiceOver value of the flash button, the light is on")
                            : String(localized: "Off")) {
                camera.toggleLight()
            }
            .disabled(!camera.canShoot)
        } else {
            // Keeps the shutter centred.
            Color.clear
                .frame(width: 52, height: 52)
                .accessibilityHidden(true)
        }
    }

    private func roundButton(symbol: String, isOn: Bool, label: String, value: String,
                             action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 19, weight: .semibold))
                .foregroundStyle(isOn ? DS.ink : DS.silver)
                .frame(width: 52, height: 52)
                .background(Circle().fill(isOn ? DS.silver : DS.silver.opacity(0.07)))
                .overlay(Circle().strokeBorder(DS.silver.opacity(isOn ? 0 : 0.1), lineWidth: 1))
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .dsHover(.highlight)
        .accessibilityLabel(label)
        .accessibilityValue(value)
    }

    // MARK: Actions

    /// The shutter: the photo now, the self-timer's countdown when it's set,
    /// or, while that counts down, its stop.
    private func shutterPressed() {
        if countdown != nil {
            stopCountdown()
        } else if kind.usesTimer, selfTimer != .off {
            startCountdown()
        } else {
            shoot()
        }
    }

    private func shoot() {
        problem = nil
        camera.capture()
    }

    private func startCountdown() {
        guard camera.canShoot else { return }
        problem = nil
        withAnimation(.easeOut(duration: 0.2)) { countdown = selfTimer.seconds }
        countdownID = UUID()
        AccessibilityNotification.Announcement(countdownText(selfTimer.seconds)).post()
    }

    /// Ends a countdown: cancelled (a tap, the camera stopping), or run out
    /// (`shooting`), when the photo is taken.
    private func stopCountdown(shooting: Bool = false) {
        guard countdownID != nil || countdown != nil else { return }
        countdownID = nil
        withAnimation(.easeOut(duration: 0.2)) { countdown = nil }
        if shooting { shoot() }
    }

    private func focus(at point: CGPoint) {
        guard camera.canShoot else { return }
        camera.focus(at: point)
        focusMark = FocusMark(point: point)
    }

    /// The library sheet: the camera rests while it's open, and comes back
    /// when it closes without a photo (a pick keeps it resting while it
    /// loads, `load`).
    private func libraryChanged(open: Bool) {
        if open {
            camera.setLibraryOpen(true)
            return
        }
        Task {
            // The pick, when there is one, arrives about as the sheet goes.
            try? await Task.sleep(for: .milliseconds(300))
            if !showsLibrary && !loadingPick && !delivered { camera.setLibraryOpen(false) }
        }
    }

    /// A photo from the library, upright and at most 2,048 px like the
    /// camera's (`PickedPhoto`).
    private func load(_ item: PhotosPickerItem?) {
        guard let item else { return }
        pickerItem = nil
        problem = nil
        loadingPick = true
        camera.setLibraryOpen(true)
        Task {
            let image = await PickedPhoto.load(item)
            loadingPick = false
            // Closed while it loaded: it goes nowhere.
            guard camera.isOpen else { return }
            if let image {
                deliver(image, settling: false)
            } else {
                problem = String(localized: "That photo couldn't be loaded. Try another one.")
                camera.setLibraryOpen(false)
            }
        }
    }

    /// Hands the photo to the flow and closes; a shot first lets its flash
    /// and haptic land.
    private func deliver(_ image: UIImage, settling: Bool) {
        guard !delivered else { return }
        delivered = true
        onImage(image)
        Task {
            if settling { try? await Task.sleep(for: .milliseconds(reduceMotion ? 60 : 180)) }
            dismiss()
        }
    }
}

/// Where a tap focused.
private struct FocusMark: Equatable {
    let id = UUID()
    var point: CGPoint
}

// MARK: - Model

/// Why the camera paused while the sheet is up (an AVCaptureSession
/// interruption), said on the card until it ends.
nonisolated enum InAppCameraPause: Sendable {
    /// Another app took the camera.
    case otherApp
    /// iPad Split View or Slide Over.
    case sharedScreen
    /// The system's pressure (heat) paused it.
    case heat
    case other
}

/// The sheet's camera, on the main actor: what can be shown and done now.
/// The capture session itself is `InAppCameraPipeline`'s, on its own queue.
@Observable
final class InAppCameraModel {
    enum Status: Equatable {
        /// Asking for the camera, or setting it up: a black card.
        case starting
        /// MUSQ may use the camera and it's set up (`isLive` once its picture
        /// runs).
        case live
        /// Access turned off for MUSQ: Open Settings.
        case denied
        /// Screen Time or a device profile allows no camera.
        case restricted
        /// No camera, or it couldn't start.
        case unavailable
    }

    let kind: InAppCamera.Kind
    private(set) var status: Status = .starting
    /// The picture is running (or the DEBUG stand-in shows).
    private(set) var isLive = false
    private(set) var pause: InAppCameraPause?
    private(set) var position: AVCaptureDevice.Position
    private(set) var canFlip = false
    /// A torch, or a flash that fires with the shot.
    private(set) var hasLight = false
    private(set) var lightOn = false
    private(set) var isSwitching = false
    private(set) var isCapturing = false
    /// Bumped as the shutter fires: the card's white flash.
    private(set) var flashes = 0
    /// Bumped when a photo is in (`taken`): the haptic, and the hand-off.
    private(set) var shots = 0
    private(set) var captureFailures = 0
    private(set) var taken: UIImage?
    private(set) var pipeline: InAppCameraPipeline?
    /// DEBUG with no camera here (the simulator): the card shows a stand-in.
    /// Always false in Release.
    private(set) var usesStandIn = false

    /// Between `start` and `stop`: the sheet is up.
    @ObservationIgnored private(set) var isOpen = false
    @ObservationIgnored private var libraryOpen = false
    @ObservationIgnored private weak var previewLayer: AVCaptureVideoPreviewLayer?
    @ObservationIgnored private var deviceID: String?
    /// Keeps the picture level and says how to turn the photo
    /// (`videoRotationAngleForHorizonLevelCapture`): portrait on a phone held
    /// upright, landscape when it's turned, as the iPhone's Camera does.
    @ObservationIgnored private var rotation: AVCaptureDevice.RotationCoordinator?
    @ObservationIgnored private var rotationObservation: NSKeyValueObservation?

    init(kind: InAppCamera.Kind) {
        self.kind = kind
        position = kind.startPosition
    }

    /// Ready to shoot: allowed, running, not paused, switching or busy.
    var canShoot: Bool {
        status == .live && isLive && pause == nil && !isSwitching && !isCapturing
    }

    /// The sheet opened: asks for the camera the first time, then sets the
    /// session up and starts it.
    func start() async {
        guard !isOpen else { return }
        isOpen = true
        #if DEBUG
        if let forced = InAppCameraDebug.access {
            status = forced
            return
        }
        if !InAppCamera.hasDevice {
            usesStandIn = true
            hasLight = !kind.usesFlip
            canFlip = kind.usesFlip
            status = .live
            isLive = true
            return
        }
        #endif
        guard InAppCamera.hasDevice else {
            status = .unavailable
            return
        }
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            break
        case .notDetermined:
            let granted = await AVCaptureDevice.requestAccess(for: .video)
            // Closed while the question was up.
            guard isOpen else { return }
            guard granted else {
                status = .denied
                return
            }
        case .restricted:
            status = .restricted
            return
        default:
            status = .denied
            return
        }
        let pipeline = self.pipeline ?? makePipeline()
        status = .live
        if !libraryOpen { pipeline.run(position: position) }
    }

    /// The sheet closed: the camera stops, its light with it, and a photo
    /// still on its way goes nowhere.
    func stop() {
        isOpen = false
        lightOn = false
        pipeline?.stop()
    }

    /// Stopped in the background (the system pauses it anyway), started
    /// again on return.
    func scenePhaseChanged(_ phase: ScenePhase) {
        switch phase {
        case .background:
            lightOn = false
            pipeline?.stop()
        case .active:
            if isOpen, !libraryOpen, status == .live { pipeline?.run(position: position) }
        default:
            break
        }
    }

    /// The library sheet is open, or its pick is loading: the camera rests.
    func setLibraryOpen(_ open: Bool) {
        guard libraryOpen != open else { return }
        libraryOpen = open
        if open {
            lightOn = false
            pipeline?.stop()
        } else if isOpen, status == .live {
            pipeline?.run(position: position)
        }
    }

    func flip() {
        guard canFlip, canShoot else { return }
        let next: AVCaptureDevice.Position = position == .front ? .back : .front
        lightOn = false
        #if DEBUG
        if usesStandIn {
            position = next
            return
        }
        #endif
        isSwitching = true
        pipeline?.switchCamera(to: next)
    }

    /// The meal scan's light: the torch where the camera has one (what's
    /// seen is what's shot), else the flash with the shot.
    func toggleLight() {
        guard hasLight else { return }
        lightOn.toggle()
        #if DEBUG
        if usesStandIn { return }
        #endif
        pipeline?.setTorch(lightOn)
    }

    /// Focuses and exposes at a point of the card (the preview layer's
    /// coordinates).
    func focus(at point: CGPoint) {
        #if DEBUG
        if usesStandIn { return }
        #endif
        guard let layer = previewLayer else { return }
        pipeline?.focus(at: layer.captureDevicePointConverted(fromLayerPoint: point))
    }

    func capture() {
        guard canShoot else { return }
        isCapturing = true
        #if DEBUG
        if usesStandIn {
            flashes += 1
            let picture = InAppCameraDebug.picture(kind: kind, position: position)
            Task {
                try? await Task.sleep(for: .milliseconds(150))
                finish(with: picture)
            }
            return
        }
        #endif
        // Portrait when the coordinator isn't there yet.
        let angle = rotation?.videoRotationAngleForHorizonLevelCapture ?? 90
        pipeline?.capture(rotationAngle: angle, flash: lightOn)
    }

    /// The preview's layer, once made: for focus points and the rotation.
    func attach(_ layer: AVCaptureVideoPreviewLayer) {
        previewLayer = layer
        makeRotationCoordinator()
    }

    // MARK: Pipeline

    private func makePipeline() -> InAppCameraPipeline {
        let pipeline = InAppCameraPipeline()
        // In order, on the main queue; held only until it's handled.
        pipeline.onEvent = { [weak self] event in
            let model = self
            DispatchQueue.main.async {
                MainActor.assumeIsolated { model?.handle(event) }
            }
        }
        self.pipeline = pipeline
        return pipeline
    }

    private func handle(_ event: InAppCameraPipeline.Event) {
        switch event {
        case let .configured(deviceID, position, hasLight, canFlip):
            self.deviceID = deviceID
            self.position = position
            self.hasLight = hasLight
            self.canFlip = canFlip
            isSwitching = false
            makeRotationCoordinator()
        case .failed:
            isSwitching = false
            isCapturing = false
            status = .unavailable
        case .running(let running):
            isLive = running
            if running { pause = nil }
        case .interrupted(let reason):
            pause = reason
        case .interruptionEnded:
            pause = nil
        case .shutter:
            flashes += 1
        case .photo(let image):
            finish(with: image)
        case .lightOff:
            lightOn = false
        }
    }

    private func finish(with image: UIImage?) {
        isCapturing = false
        guard isOpen else { return }
        if let image {
            taken = image
            shots += 1
        } else {
            captureFailures += 1
        }
    }

    /// A coordinator for the camera in use and the preview showing it (each
    /// flip makes a new one), keeping the picture level from now on.
    private func makeRotationCoordinator() {
        guard let layer = previewLayer, let deviceID, let device = AVCaptureDevice(uniqueID: deviceID) else { return }
        let coordinator = AVCaptureDevice.RotationCoordinator(device: device, previewLayer: layer)
        rotation = coordinator
        applyPreviewAngle(coordinator.videoRotationAngleForHorizonLevelPreview)
        rotationObservation = InAppCameraPipeline.observePreviewAngle(of: coordinator) { [weak self] angle in
            let model = self
            DispatchQueue.main.async {
                MainActor.assumeIsolated { model?.applyPreviewAngle(angle) }
            }
        }
    }

    private func applyPreviewAngle(_ angle: CGFloat) {
        guard let connection = previewLayer?.connection, connection.isVideoRotationAngleSupported(angle) else { return }
        connection.videoRotationAngle = angle
    }
}

// MARK: - Capture session

/// The capture session, its camera and its photo output, touched only on
/// a private serial queue; what happens is sent back through `onEvent`, in
/// order, from any thread (the model hops to the main queue).
nonisolated final class InAppCameraPipeline: NSObject, AVCapturePhotoCaptureDelegate, @unchecked Sendable {
    enum Event: Sendable {
        /// The camera in use: its id (for the rotation coordinator), which
        /// side it's on, whether it has a light, and whether there's another
        /// side to flip to.
        case configured(deviceID: String, position: AVCaptureDevice.Position, hasLight: Bool, canFlip: Bool)
        /// No camera could be set up, or it stopped with an error.
        case failed
        case running(Bool)
        case interrupted(InAppCameraPause)
        case interruptionEnded
        /// The shutter is firing now.
        case shutter
        /// The photo, upright and at most `InAppCamera.maxPixel`; nil when it
        /// failed.
        case photo(UIImage?)
        /// The light can't stay on: the torch went out by itself while the
        /// camera ran (it's hot, `isTorchAvailable` off) or couldn't come on.
        /// The button shows it off.
        case lightOff
    }

    let session = AVCaptureSession()
    /// Set once, before the session first runs.
    var onEvent: (@Sendable (Event) -> Void)?

    private let queue = DispatchQueue(label: "app.musq.camera.session", qos: .userInitiated)
    private let photoOutput = AVCapturePhotoOutput()
    // On `queue` only from here.
    private var input: AVCaptureDeviceInput?
    private var isConfigured = false
    /// Running is wanted (the sheet is up, the app in front): a session the
    /// media services reset comes back only then.
    private var wantsRunning = false
    /// The meal scan's light is wanted (`setTorch`). Kept through an
    /// interruption, which puts the torch out with the session, so it comes
    /// back on with it (`runningChanged`); ended when it can't be kept
    /// (`applyTorch`).
    private var wantsTorch = false
    private var observers: [NSObjectProtocol] = []
    private var runningObservation: NSKeyValueObservation?
    /// The camera in use's `isTorchAvailable` (`watchTorch`).
    private var torchObservation: NSKeyValueObservation?

    override init() {
        super.init()
        let center = NotificationCenter.default
        observers = [
            center.addObserver(forName: AVCaptureSession.wasInterruptedNotification, object: session, queue: nil) { [weak self] note in
                let raw = (note.userInfo?[AVCaptureSessionInterruptionReasonKey] as? NSNumber)?.intValue
                self?.interrupted(raw.flatMap(AVCaptureSession.InterruptionReason.init(rawValue:)))
            },
            center.addObserver(forName: AVCaptureSession.interruptionEndedNotification, object: session, queue: nil) { [weak self] _ in
                self?.emit(.interruptionEnded)
            },
            center.addObserver(forName: AVCaptureSession.runtimeErrorNotification, object: session, queue: nil) { [weak self] note in
                let reset = (note.userInfo?[AVCaptureSessionErrorKey] as? AVError)?.code == .mediaServicesWereReset
                self?.runtimeError(mediaServicesWereReset: reset)
            },
            center.addObserver(forName: AVCaptureDevice.subjectAreaDidChangeNotification, object: nil, queue: nil) { [weak self] note in
                let device = note.object.map { ObjectIdentifier($0 as AnyObject) }
                self?.subjectAreaChanged(device: device)
            },
        ]
        runningObservation = session.observe(\.isRunning, options: [.new]) { [weak self] _, change in
            self?.runningChanged(change.newValue ?? false)
        }
    }

    deinit {
        observers.forEach { NotificationCenter.default.removeObserver($0) }
    }

    /// Sets the session up the first time (`position`'s camera, the photo
    /// output), then starts it.
    func run(position: AVCaptureDevice.Position) {
        queue.async { [self] in
            wantsRunning = true
            if !isConfigured { configure(position: position) }
            guard isConfigured, !session.isRunning else { return }
            session.startRunning()
            applyTorch()
        }
    }

    /// Stops the session, its torch first.
    func stop() {
        queue.async { [self] in
            wantsRunning = false
            wantsTorch = false
            applyTorch()
            // An interrupted session isn't running, but it starts again by
            // itself when the interruption ends (the library open over it,
            // say): stopping it now keeps it stopped.
            if session.isRunning || session.isInterrupted { session.stopRunning() }
        }
    }

    func switchCamera(to position: AVCaptureDevice.Position) {
        queue.async { [self] in
            guard isConfigured, let current = input, let device = Self.device(at: position),
                  let next = try? AVCaptureDeviceInput(device: device) else {
                reportConfiguration()
                return
            }
            wantsTorch = false
            applyTorch()
            session.beginConfiguration()
            session.removeInput(current)
            if session.canAddInput(next) {
                session.addInput(next)
                input = next
            } else {
                session.addInput(current)
            }
            session.commitConfiguration()
            if let device = input?.device {
                Self.showWideLens(device)
                watchTorch(of: device)
            }
            reportConfiguration()
        }
    }

    func setTorch(_ on: Bool) {
        queue.async { [self] in
            wantsTorch = on
            applyTorch()
        }
    }

    /// Focuses and exposes once at a point of the camera's frame (0-1, from
    /// the preview layer); back to continuous in the middle when the scene
    /// changes.
    func focus(at point: CGPoint) {
        queue.async { [self] in
            guard let device = input?.device else { return }
            Self.setFocus(point, continuous: false, on: device)
        }
    }

    /// Takes the photo, turned by `rotationAngle` (the rotation
    /// coordinator's capture angle) and never mirrored, as the iPhone's
    /// Camera saves a selfie by default.
    func capture(rotationAngle: CGFloat, flash: Bool) {
        queue.async { [self] in
            guard session.isRunning, let device = input?.device else {
                emit(.photo(nil))
                return
            }
            if let connection = photoOutput.connection(with: .video) {
                if connection.isVideoRotationAngleSupported(rotationAngle) { connection.videoRotationAngle = rotationAngle }
                if connection.isVideoMirroringSupported {
                    connection.automaticallyAdjustsVideoMirroring = false
                    connection.isVideoMirrored = false
                }
            }
            let settings = AVCapturePhotoSettings()
            // With a torch, its light is already on the scene.
            if flash, !Self.hasTorch(device), photoOutput.supportedFlashModes.contains(.on) {
                settings.flashMode = .on
            }
            photoOutput.capturePhoto(with: settings, delegate: self)
        }
    }

    // MARK: Photo delegate

    func photoOutput(_ output: AVCapturePhotoOutput, willCapturePhotoFor resolvedSettings: AVCaptureResolvedPhotoSettings) {
        emit(.shutter)
    }

    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: (any Error)?) {
        // Decoded here, off the main thread, never at full size; the photo's
        // orientation is applied to the pixels.
        let image = error == nil
            ? photo.fileDataRepresentation().flatMap { PickedPhoto.downsample($0, maxPixel: InAppCamera.maxPixel) }
            : nil
        emit(.photo(image))
    }

    // MARK: Set-up

    private func configure(position: AVCaptureDevice.Position) {
        let other: AVCaptureDevice.Position = position == .front ? .back : .front
        guard let device = Self.device(at: position) ?? Self.device(at: other),
              let input = try? AVCaptureDeviceInput(device: device) else {
            emit(.failed)
            return
        }
        session.beginConfiguration()
        session.sessionPreset = .photo
        guard session.canAddInput(input), session.canAddOutput(photoOutput) else {
            session.commitConfiguration()
            emit(.failed)
            return
        }
        session.addInput(input)
        session.addOutput(photoOutput)
        // iPad: keep the camera in Split View and Stage Manager where it can.
        if session.isMultitaskingCameraAccessSupported { session.isMultitaskingCameraAccessEnabled = true }
        session.commitConfiguration()
        self.input = input
        isConfigured = true
        Self.showWideLens(device)
        watchTorch(of: device)
        reportConfiguration()
    }

    private func reportConfiguration() {
        guard let device = input?.device else { return }
        let light = Self.hasTorch(device) || photoOutput.supportedFlashModes.contains(.on)
        let canFlip = Self.device(at: .front) != nil && Self.device(at: .back) != nil
        emit(.configured(deviceID: device.uniqueID, position: device.position, hasLight: light, canFlip: canFlip))
    }

    /// The torch as wanted, where it can be: on only while the session runs
    /// and the torch is available. A wish it can't keep ends (`lightOff`).
    private func applyTorch() {
        guard let device = input?.device, Self.hasTorch(device) else { return }
        let on = wantsTorch && session.isRunning && device.isTorchAvailable
        let mode: AVCaptureDevice.TorchMode = on ? .on : .off
        // Set again when it's out though still set on (back after an
        // interruption).
        if device.torchMode != mode || (on && !device.isTorchActive), (try? device.lockForConfiguration()) != nil {
            device.torchMode = mode
            device.unlockForConfiguration()
        }
        if wantsTorch && !on {
            wantsTorch = false
            emit(.lightOff)
        }
    }

    /// Watches the camera in use's torch: iOS puts it out when the phone is
    /// hot (`isTorchAvailable` off) with the session still running, and the
    /// button has to say so. On `queue`.
    private func watchTorch(of device: AVCaptureDevice) {
        guard Self.hasTorch(device) else {
            torchObservation = nil
            return
        }
        torchObservation = device.observe(\.isTorchAvailable, options: [.new]) { [weak self] _, _ in
            self?.torchAvailabilityChanged()
        }
    }

    /// The torch came or went (KVO, from any thread). Only a running
    /// session's counts: an interruption stops the light with the camera,
    /// and `runningChanged` brings it back.
    private func torchAvailabilityChanged() {
        queue.async { [self] in
            guard wantsTorch, session.isRunning else { return }
            applyTorch()
        }
    }

    /// The session started or stopped (KVO, from any thread). Running again
    /// after an interruption, which restarts it by itself, a light still
    /// wanted comes back on (or, when it can't, the button turns off).
    private func runningChanged(_ running: Bool) {
        emit(.running(running))
        guard running else { return }
        queue.async { [self] in applyTorch() }
    }

    private func interrupted(_ reason: AVCaptureSession.InterruptionReason?) {
        switch reason {
        case .videoDeviceNotAvailableInBackground?:
            // The app is away: nothing shows, and it ends on return.
            return
        case .videoDeviceInUseByAnotherClient?:
            emit(.interrupted(.otherApp))
        case .videoDeviceNotAvailableWithMultipleForegroundApps?:
            emit(.interrupted(.sharedScreen))
        case .videoDeviceNotAvailableDueToSystemPressure?:
            emit(.interrupted(.heat))
        default:
            emit(.interrupted(.other))
        }
    }

    private func runtimeError(mediaServicesWereReset: Bool) {
        queue.async { [self] in
            if mediaServicesWereReset, isConfigured, wantsRunning {
                session.startRunning()
                applyTorch()
            } else if !session.isRunning, wantsRunning {
                emit(.failed)
            }
        }
    }

    private func subjectAreaChanged(device changed: ObjectIdentifier?) {
        queue.async { [self] in
            guard let device = input?.device, changed == ObjectIdentifier(device) else { return }
            Self.setFocus(CGPoint(x: 0.5, y: 0.5), continuous: true, on: device)
        }
    }

    private func emit(_ event: Event) {
        onEvent?(event)
    }

    // MARK: Devices

    /// The back camera that focuses closest: a multi-lens camera switches to
    /// its ultra wide for a close plate (macro) on its own. The front's
    /// wide camera.
    private static func device(at position: AVCaptureDevice.Position) -> AVCaptureDevice? {
        let types: [AVCaptureDevice.DeviceType] = position == .back
            ? [.builtInTripleCamera, .builtInDualWideCamera, .builtInDualCamera, .builtInWideAngleCamera]
            : [.builtInWideAngleCamera]
        let found = AVCaptureDevice.DiscoverySession(deviceTypes: types, mediaType: .video, position: position).devices
        for type in types {
            if let device = found.first(where: { $0.deviceType == type }) { return device }
        }
        return nil
    }

    /// A camera with an ultra wide starts at its ultra wide's zoom; this
    /// shows the main lens, the iPhone Camera's 1×.
    private static func showWideLens(_ device: AVCaptureDevice) {
        guard device.isVirtualDevice,
              device.constituentDevices.contains(where: { $0.deviceType == .builtInUltraWideCamera }),
              let wide = device.virtualDeviceSwitchOverVideoZoomFactors.first?.doubleValue,
              (try? device.lockForConfiguration()) != nil else { return }
        device.videoZoomFactor = min(max(CGFloat(wide), device.minAvailableVideoZoomFactor), device.maxAvailableVideoZoomFactor)
        device.unlockForConfiguration()
    }

    private static func hasTorch(_ device: AVCaptureDevice) -> Bool {
        device.hasTorch && device.isTorchModeSupported(.on)
    }

    private static func setFocus(_ point: CGPoint, continuous: Bool, on device: AVCaptureDevice) {
        guard (try? device.lockForConfiguration()) != nil else { return }
        let focusMode: AVCaptureDevice.FocusMode = continuous ? .continuousAutoFocus : .autoFocus
        if device.isFocusPointOfInterestSupported, device.isFocusModeSupported(focusMode) {
            device.focusPointOfInterest = point
            device.focusMode = focusMode
        }
        let exposureMode: AVCaptureDevice.ExposureMode = continuous ? .continuousAutoExposure : .autoExpose
        if device.isExposurePointOfInterestSupported, device.isExposureModeSupported(exposureMode) {
            device.exposurePointOfInterest = point
            device.exposureMode = exposureMode
        }
        // A tapped point holds until the scene changes.
        device.isSubjectAreaChangeMonitoringEnabled = !continuous
        device.unlockForConfiguration()
    }

    /// The coordinator's preview angle as it changes (the iPad turning).
    static func observePreviewAngle(of coordinator: AVCaptureDevice.RotationCoordinator,
                                    _ handler: @escaping @Sendable (CGFloat) -> Void) -> NSKeyValueObservation {
        coordinator.observe(\.videoRotationAngleForHorizonLevelPreview, options: [.new]) { _, change in
            if let angle = change.newValue { handler(angle) }
        }
    }
}

// MARK: - Preview

/// The session's live picture, filling the card.
private struct InAppCameraPreview: UIViewRepresentable {
    let session: AVCaptureSession
    var onLayer: (AVCaptureVideoPreviewLayer) -> Void

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.previewLayer.videoGravity = .resizeAspectFill
        view.previewLayer.session = session
        // Taps go to the card's own gesture.
        view.isUserInteractionEnabled = false
        onLayer(view.previewLayer)
        return view
    }

    func updateUIView(_ view: PreviewView, context: Context) {}

    final class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        // The layer class above makes this cast always succeed.
        var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
    }
}

// MARK: - Guides and marks

/// What each flow draws over the picture: the meal scan's white corner
/// brackets on a dashed frame, the selfie's faint dashed outline of a person
/// standing head to toe, nothing on a check-in.
private struct InAppCameraGuide: View {
    var kind: InAppCamera.Kind

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let height = proxy.size.height
            switch kind {
            case .mealScan:
                let inset = width * 0.07
                let radius: CGFloat = 16
                ZStack {
                    RoundedRectangle(cornerRadius: radius, style: .circular)
                        .stroke(.white.opacity(0.6), style: StrokeStyle(lineWidth: 1.5, dash: [6, 7]))
                    InAppCameraBrackets(radius: radius, arm: min(34, width * 0.11))
                        .stroke(.white, style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
                }
                .padding(inset)
                .shadow(color: .black.opacity(0.3), radius: 3, y: 1)
            case .selfie:
                // Head at 6% of the card, feet at 94%: the whole body in, a
                // little room above and below. The card shows the photo's
                // full height (only its sides are cropped), so what fits here
                // fits in the photo.
                let figure = height * 0.88
                InAppCameraPersonOutline()
                    .stroke(.white.opacity(0.62),
                            style: StrokeStyle(lineWidth: 1.75, lineCap: .round, lineJoin: .round, dash: [5, 6]))
                    .frame(width: width, height: figure)
                    .position(x: width / 2, y: height * 0.06 + figure / 2)
                    .shadow(color: .black.opacity(0.25), radius: 2, y: 1)
            case .savedMeal:
                // A saved meal's photo: a dashed frame, as its card shows it.
                RoundedRectangle(cornerRadius: 16, style: .circular)
                    .stroke(.white.opacity(0.6), style: StrokeStyle(lineWidth: 1.5, dash: [6, 7]))
                    .padding(width * 0.07)
                    .shadow(color: .black.opacity(0.3), radius: 3, y: 1)
            case .friends:
                EmptyView()
            }
        }
        .accessibilityHidden(true)
    }
}

/// Four rounded L corners on a frame's corners.
private struct InAppCameraBrackets: Shape {
    var radius: CGFloat
    /// How far each arm runs from its corner, along each side.
    var arm: CGFloat

    func path(in rect: CGRect) -> Path {
        let r = min(radius, rect.width / 2, rect.height / 2)
        let a = max(arm, r)
        var path = Path()
        // Each corner: from one side, round the corner, along the other.
        let corners: [(start: CGPoint, corner: CGPoint, end: CGPoint)] = [
            (CGPoint(x: rect.minX, y: rect.minY + a), CGPoint(x: rect.minX, y: rect.minY), CGPoint(x: rect.minX + a, y: rect.minY)),
            (CGPoint(x: rect.maxX - a, y: rect.minY), CGPoint(x: rect.maxX, y: rect.minY), CGPoint(x: rect.maxX, y: rect.minY + a)),
            (CGPoint(x: rect.maxX, y: rect.maxY - a), CGPoint(x: rect.maxX, y: rect.maxY), CGPoint(x: rect.maxX - a, y: rect.maxY)),
            (CGPoint(x: rect.minX + a, y: rect.maxY), CGPoint(x: rect.minX, y: rect.maxY), CGPoint(x: rect.minX, y: rect.maxY - a)),
        ]
        for corner in corners {
            path.move(to: corner.start)
            path.addArc(tangent1End: corner.corner, tangent2End: corner.end, radius: r)
            path.addLine(to: corner.end)
        }
        return path
    }
}

/// A person standing face on, arms a little out from the sides, as tall as
/// the rect and centred in it (about 0.42 of its height wide): the head, and
/// the body from under the chin down the right side, round the hand, foot
/// and crotch, and up the left. A smooth curve through the points below
/// (Catmull-Rom), sharp at the armpits, soles and crotch.
private struct InAppCameraPersonOutline: Shape {
    /// The right half, top to bottom and back up the inside of the leg, in
    /// heights of the figure from its middle (x) and its top (y); `true`
    /// marks a sharp corner. The left half mirrors it.
    private static let side: [(x: CGFloat, y: CGFloat, corner: Bool)] = [
        // Neck and shoulder.
        (0.030, 0.138, false), (0.036, 0.165, false), (0.078, 0.181, false), (0.118, 0.193, false),
        (0.141, 0.217, false),
        // Down the outside of the arm, round the hand, up the inside.
        (0.151, 0.268, false), (0.161, 0.330, false), (0.171, 0.388, false), (0.183, 0.447, false),
        (0.193, 0.500, false), (0.204, 0.540, false), (0.201, 0.576, false), (0.186, 0.594, false),
        (0.170, 0.581, false), (0.165, 0.545, false), (0.162, 0.506, false), (0.150, 0.447, false),
        (0.137, 0.388, false), (0.123, 0.322, false),
        // Armpit, waist, hip.
        (0.108, 0.262, true), (0.104, 0.300, false), (0.087, 0.400, false), (0.098, 0.480, false),
        (0.100, 0.525, false),
        // Down the outside of the leg, the foot, up the inside.
        (0.094, 0.612, false), (0.082, 0.720, false), (0.084, 0.800, false), (0.064, 0.935, false),
        (0.072, 0.982, false), (0.066, 1.000, true), (0.030, 1.000, true), (0.034, 0.940, false),
        (0.032, 0.830, false), (0.030, 0.720, false), (0.020, 0.612, false),
        // Crotch.
        (0, 0.545, true),
    ]

    func path(in rect: CGRect) -> Path {
        let h = rect.height
        var path = Path()
        path.addEllipse(in: CGRect(x: rect.midX - 0.047 * h, y: rect.minY + 0.004 * h,
                                   width: 0.094 * h, height: 0.125 * h))
        let left = Self.side.dropLast().reversed().map { (x: -$0.x, y: $0.y, corner: $0.corner) }
        let body = (Self.side + left).map {
            (point: CGPoint(x: rect.midX + $0.x * h, y: rect.minY + $0.y * h), corner: $0.corner)
        }
        guard let first = body.first else { return path }
        path.move(to: first.point)
        for i in 0..<(body.count - 1) {
            let p1 = body[i].point, p2 = body[i + 1].point
            // A corner, or an end, takes its tangent from its own side only.
            let p0 = i == 0 || body[i].corner ? p1 : body[i - 1].point
            let p3 = i + 2 >= body.count || body[i + 1].corner ? p2 : body[i + 2].point
            path.addCurve(to: p2,
                          control1: CGPoint(x: p1.x + (p2.x - p0.x) / 6, y: p1.y + (p2.y - p0.y) / 6),
                          control2: CGPoint(x: p2.x - (p3.x - p1.x) / 6, y: p2.y - (p3.y - p1.y) / 6))
        }
        return path
    }
}

/// The self-timer's seconds left, big in the middle of the card over a
/// dim, with how to stop it; the card takes that tap.
private struct InAppCameraCountdown: View {
    var seconds: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Color.black.opacity(0.3)
            VStack(spacing: 2) {
                Text(seconds, format: .number)
                    .font(.system(size: 132, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(reduceMotion ? .opacity : .numericText(countsDown: true))
                Text("Tap to cancel", comment: "Camera sheet: under the self-timer's big countdown on the camera picture; a tap stops it")
                    .font(.ui(15, .semibold))
                    .opacity(0.85)
            }
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.3), radius: 6, y: 2)
            .padding(16)
        }
        .animation(.snappy(duration: 0.3), value: seconds)
        // The card says it (its value) and takes the double-tap.
        .accessibilityHidden(true)
    }
}

/// The square where a tap focused: it settles in from a little larger,
/// still with Reduce Motion.
private struct InAppCameraFocusSquare: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var settled = false

    var body: some View {
        RoundedRectangle(cornerRadius: 8, style: .continuous)
            .stroke(.white, lineWidth: 1.5)
            .frame(width: 72, height: 72)
            .shadow(color: .black.opacity(0.35), radius: 2)
            .scaleEffect(settled || reduceMotion ? 1 : 1.3)
            .onAppear {
                withAnimation(.spring(duration: 0.3)) { settled = true }
            }
    }
}

/// The shutter: a ring and a fill in the foreground colour, the fill
/// pressing in (dimming, with Reduce Motion) under the finger. While the
/// self-timer counts down (`stops`) the fill is a stop square.
private struct InAppCameraShutterStyle: ButtonStyle {
    var stops = false
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        let side: CGFloat = stops ? 28 : 60
        ZStack {
            Circle()
                .strokeBorder(DS.silver, lineWidth: 4)
                .frame(width: 76, height: 76)
            RoundedRectangle(cornerRadius: stops ? 7 : side / 2, style: .circular)
                .fill(DS.silver)
                .frame(width: side, height: side)
                .scaleEffect(pressed && !reduceMotion ? 0.9 : 1)
                .opacity(pressed && reduceMotion ? 0.7 : 1)
        }
        .opacity(isEnabled ? 1 : 0.3)
        .animation(.easeOut(duration: 0.12), value: pressed)
        .animation(reduceMotion ? nil : .snappy(duration: 0.3), value: stops)
        .contentShape(Circle())
    }
}

// MARK: - DEBUG

#if DEBUG
/// The DEBUG knobs (see the header): a stand-in picture where there is no
/// camera, a photo in its place, a forced access state, and the sheet
/// opened at launch.
enum InAppCameraDebug {
    /// `-camera.demo scan|friends|selfie|meal` (meal: a saved meal's photo).
    static let demo: InAppCamera.Kind? = value(after: "-camera.demo").flatMap(InAppCamera.Kind.init(rawValue:))

    /// `-camera.autoshoot`.
    static let autoShoot = ProcessInfo.processInfo.arguments.contains("-camera.autoshoot")

    /// `-camera.timer 3|10`: the selfie's self-timer set as the sheet opens.
    static let selfTimer: InAppCamera.SelfTimer? = value(after: "-camera.timer")
        .flatMap(Int.init).flatMap(InAppCamera.SelfTimer.init(rawValue:))

    /// `-camera.access denied|restricted|unavailable`.
    static let access: InAppCameraModel.Status? = {
        switch value(after: "-camera.access") {
        case "denied": return .denied
        case "restricted": return .restricted
        case "unavailable": return .unavailable
        default: return nil
        }
    }()

    /// `-camera.photo FILE`: a file in the app's Documents, or a full path,
    /// upright and at most 2,048 px as a real shot is.
    private static let photo: UIImage? = {
        guard let name = value(after: "-camera.photo") else { return nil }
        let url = name.hasPrefix("/") ? URL(fileURLWithPath: name)
            : FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent(name)
        return (try? Data(contentsOf: url)).flatMap { PickedPhoto.downsample($0, maxPixel: InAppCamera.maxPixel) }
    }()

    private static var pictures: [String: UIImage] = [:]

    /// What the camera "sees" with no camera: the `-camera.photo`, else a
    /// soft studio gradient (warm behind, cool in front), with a faint glyph
    /// for the meal and the check-in (none behind the selfie's outline),
    /// portrait 3:4 like a phone's photo.
    static func picture(kind: InAppCamera.Kind, position: AVCaptureDevice.Position) -> UIImage {
        if let photo { return photo }
        let key = "\(kind.rawValue)-\(position.rawValue)"
        if let picture = pictures[key] { return picture }
        let size = CGSize(width: 1536, height: 2048)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let front = position == .front
        let picture = UIGraphicsImageRenderer(size: size, format: format).image { context in
            let colors = front
                ? [UIColor(red: 0.62, green: 0.66, blue: 0.71, alpha: 1), UIColor(red: 0.20, green: 0.22, blue: 0.26, alpha: 1)]
                : [UIColor(red: 0.71, green: 0.66, blue: 0.60, alpha: 1), UIColor(red: 0.26, green: 0.23, blue: 0.20, alpha: 1)]
            if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors.map(\.cgColor) as CFArray,
                                         locations: [0, 1]) {
                // The corners beyond the slanted ends take the end colours.
                context.cgContext.drawLinearGradient(gradient, start: CGPoint(x: size.width * 0.3, y: 0),
                                                     end: CGPoint(x: size.width * 0.7, y: size.height),
                                                     options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
            }
            let glyph: String?
            switch kind {
            case .mealScan, .savedMeal: glyph = "fork.knife"
            case .friends: glyph = "dumbbell.fill"
            case .selfie: glyph = nil
            }
            if let glyph,
               let symbol = UIImage(systemName: glyph, withConfiguration: UIImage.SymbolConfiguration(pointSize: 380, weight: .light))?
                .withTintColor(UIColor.white.withAlphaComponent(0.2), renderingMode: .alwaysOriginal) {
                symbol.draw(at: CGPoint(x: (size.width - symbol.size.width) / 2, y: (size.height - symbol.size.height) / 2))
            }
        }
        pictures[key] = picture
        return picture
    }

    private static func value(after flag: String) -> String? {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: flag), index + 1 < arguments.count else { return nil }
        return arguments[index + 1]
    }
}

private struct InAppCameraDemoModifier: ViewModifier {
    @State private var showsDemo = false

    func body(content: Content) -> some View {
        if let demo = InAppCameraDebug.demo {
            content
                .inAppCamera(isPresented: $showsDemo, demo) { image in
                    print("[InAppCamera] \(demo.rawValue) photo \(Int(image.size.width))×\(Int(image.size.height))")
                }
                .task {
                    // Once the app has laid out.
                    try? await Task.sleep(for: .milliseconds(800))
                    showsDemo = true
                }
        } else {
            content
        }
    }
}

extension View {
    /// `-camera.demo scan|friends|selfie`: that flow's camera sheet opens at
    /// launch, for screenshots, and its photo goes to the console.
    func inAppCameraDemo() -> some View {
        modifier(InAppCameraDemoModifier())
    }
}
#endif
