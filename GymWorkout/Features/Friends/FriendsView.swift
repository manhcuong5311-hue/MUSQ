//
//  FriendsView.swift
//  GymWorkout
//
//  The Friends tab (2026-11-28, Friends v1). Signed out: what the tab is
//  and Sign in with Apple. Then a short profile, and the tab itself: my
//  code, requests, the feed and this week's board with one-tap nudges.
//  Everything goes through `FriendsService` (callables); nothing from
//  Apple Health is ever shared, and the rest of MUSQ needs no account.
//
//  2026-12-05: the member's code is copied or shared as two clear actions
//  (the header chip, the invite card; `FriendCodeActions`), and a friend's
//  invite link opened in MUSQ (musq://friends/add?code=…) opens Add a
//  friend with the code, after sign-in and the profile when those come
//  first (`offerLinkedCode`).
//
//  2026-12-05: profile photos (FriendsAvatars.swift). The header shows the
//  member's (and one on its way, with a spinner); a photo sent from the
//  first setup reports a failure here, as a toast. Requests stay emoji.
//
//  2026-12-07: black and white, the Threads way (the owner's pick "A ·
//  Threads đơn sắc"): a big "Friends" title with the code, add and my
//  avatar beside it; requests, the feed and the board as flat rows with
//  hairlines; Feed / This week as underlined tabs.
//

import AuthenticationServices
import SwiftUI
import UIKit

struct FriendsView: View {
    @Binding var tab: AppTab

    private var service: FriendsService { .shared }
    private var photos: FriendsPhotoService { .shared }
    private var avatars: FriendsAvatarService { .shared }
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var scheme

    private enum Segment: Hashable { case feed, week }

    @State private var segment: Segment = .feed
    @Namespace private var tabLine
    @State private var showAdd = false
    @State private var showEdit = false
    @State private var detail: FriendRef?
    @State private var toast: String?
    @State private var nudged: Set<String> = NudgedToday.ids()
    @State private var nudgeTick = 0
    /// Nudges on their way to the server, so a second tap doesn't send
    /// another (which the server would refuse as "already nudged").
    @State private var nudging: Set<String> = []
    @State private var signInError: String?
    @State private var isSigningIn = false
    @State private var respondingTo: String?
    @State private var reportingRequest: FriendRequest?
    @State private var photoSource: FriendsPhotoSource?
    @State private var viewer: FriendsPhotoViewerRequest?
    @State private var photoDetail: FriendsPhotoDetailRequest?

    var body: some View {
        NavigationStack {
            content
                .background(DS.ink.ignoresSafeArea())
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    VStack(spacing: 0) {
                        bottomActions
                        TabBarView(selection: $tab)
                    }
                    // My meals' toast rides above the sign-in or photo
                    // buttons too, not over them (SavedMealsPopup.swift).
                    .savedMealsChromeAnchor()
                }
                .overlay(alignment: .bottom) {
                    if let toast {
                        FriendsToast(text: toast)
                            .padding(.bottom, 150)
                            .allowsHitTesting(false)
                    }
                }
                .animation(.spring(duration: 0.3), value: toast)
                .statusBarScrim()
                .toolbar(.hidden, for: .navigationBar)
        }
        .task { await service.refresh() }
        // A friend's invite link: Add a friend opens with its code once
        // Friends is set up (the code waits through sign-in and the profile).
        .task(id: linkedCodeToOffer) { await offerLinkedCode() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                nudged = NudgedToday.ids()
                Task { await service.refresh() }
            }
            syncPhotoListening()
        }
        // Photos, reactions and comments arrive live while the tab is up.
        .onAppear {
            syncPhotoListening()
            showAvatarNotice()
        }
        // A profile photo sent from the first setup didn't make it.
        .onChange(of: avatars.notice) { _, _ in showAvatarNotice() }
        // A full-screen cover (the story viewer) also fires onDisappear
        // here while the tab is still up: keep the feed live then. Leaving
        // the tab (or the app going to the background, above) stops it.
        .onDisappear { if tab != .friends { photos.stopListening() } }
        .onChange(of: tab) { _, new in if new != .friends { photos.stopListening() } }
        .onChange(of: service.me != nil) { _, _ in syncPhotoListening() }
        .friendsPhotoCapture(source: $photoSource) {
            toast = String(localized: "Shared with your friends 📸")
        }
        .fullScreenCover(item: $viewer) { r in
            FriendsPhotoViewer(stories: r.stories, start: r.start)
        }
        .sheet(item: $photoDetail) { r in
            FriendsPhotoDetail(initial: r.post)
        }
        .task(id: toast) {
            guard toast != nil else { return }
            try? await Task.sleep(for: .seconds(2.2))
            toast = nil
        }
        .sensoryFeedback(.success, trigger: nudgeTick)
        .sheet(isPresented: $showAdd) { AddFriendSheet() }
        .sheet(isPresented: $showEdit) {
            NavigationStack {
                FriendsSetupView(editing: true)
                    .navigationTitle(String(localized: "Edit profile"))
                    .navigationBarTitleDisplayMode(.inline)
            }
            .presentationBackground(DS.ink)
        }
        .sheet(item: $detail) { ref in
            FriendDetailSheet(friendId: ref.id, nudged: nudged,
                              onNudge: { f, kind, show in sendNudge(f, kind, show: show) },
                              onToast: { toast = $0 })
        }
        .confirmationDialog(String(localized: "Report \(reportingRequest?.displayName ?? "")?"),
                            isPresented: Binding(get: { reportingRequest != nil },
                                                 set: { if !$0 { reportingRequest = nil } }),
                            titleVisibility: .visible, presenting: reportingRequest) { r in
            // No photo reason: someone not a friend yet has none to see.
            ForEach(FriendReportReason.offered(hasPhoto: false)) { reason in
                Button(reason.title) { report(r, reason) }
            }
        } message: { _ in
            Text("MUSQ reviews every report within 24 hours. Their request is declined and they're blocked.")
        }
    }

    // MARK: - State switch

    @ViewBuilder private var content: some View {
        switch service.state {
        case .signedOut:
            signedOut
        case .needsProfile:
            FriendsSetupView()
                .safeAreaInset(edge: .top, spacing: 0) {
                    if let code = DeepLinkRouter.shared.friendCode {
                        linkedCodeNote(code, "Finish your profile to add this friend.")
                            .padding(.horizontal, DS.Metric.gutter)
                            .padding(.top, 8)
                            .friendsColumn()
                            .background(DS.ink)
                    }
                }
        case .loading:
            if service.me != nil { ready } else { loading }
        case .ready:
            ready
        case .failed(let message):
            if service.me != nil { ready } else { failed(message) }
        }
    }

    @ViewBuilder private var bottomActions: some View {
        switch service.state {
        case .signedOut:
            VStack(spacing: 10) {
                SignInWithAppleButton(.signIn) { request in
                    AccountService.shared.prepare(request)
                } onCompletion: { result in
                    Task { await finishSignIn(result) }
                }
                .signInWithAppleButtonStyle(scheme == .dark ? .white : .black)
                .frame(height: 50)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .disabled(isSigningIn)
                #if DEBUG
                if AIService.usesEmulator {
                    Button("Sign in for testing (emulator)") {
                        Task {
                            try? await AccountService.shared.signInForTesting()
                            await service.refresh()
                        }
                    }
                    .font(.ui(13, .semibold))
                }
                #endif
                Text(signInError ?? String(localized: "Only Friends and the AI features need an account. The rest of MUSQ works without one."))
                    .font(.ui(12.5))
                    .foregroundStyle(FriendsInk.fg2)
                    .multilineTextAlignment(.center)
            }
            .bottomBarPadding()
        case .ready, .loading, .failed:
            if service.me != nil {
                FriendsPhotoBottomButtons(onCamera: { photoSource = .camera },
                                          onLibrary: { photoSource = .library })
                    .bottomBarPadding()
            }
        case .needsProfile:
            EmptyView()
        }
    }

    // MARK: - Signed out

    private var signedOut: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                title
                    .padding(.top, 8)

                if let code = DeepLinkRouter.shared.friendCode {
                    linkedCodeNote(code, "Sign in to add this friend.")
                }

                VStack(spacing: 12) {
                    Image(systemName: "person.2")
                        .font(.system(size: 30))
                        .foregroundStyle(FriendsInk.fg)
                        .frame(width: 76, height: 76)
                        .overlay(Circle().strokeBorder(FriendsInk.line, lineWidth: 1))
                        .accessibilityHidden(true)
                    Text("Train together")
                        .font(.ui(22, .bold))
                        .foregroundStyle(FriendsInk.fg)
                    Text("See when friends train, cheer them on and keep a streak together.")
                        .font(.ui(15))
                        .foregroundStyle(FriendsInk.fg2)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 20)

                VStack(spacing: 0) {
                    heroRow("dumbbell", "Friends' workouts, water and PRs")
                    FriendsHairline(inset: 52)
                    heroRow("camera", "Gym photos only your friends see")
                    FriendsHairline(inset: 52)
                    heroRow("hand.wave", "One-tap nudges: \"Time to train!\"")
                    FriendsHairline(inset: 52)
                    heroRow("chart.bar", "A weekly board: who trained most")
                    FriendsHairline(inset: 52)
                    heroRow("flame", "Streaks you keep alive together")
                }
            }
            .padding(.horizontal, DS.Metric.gutter)
            .padding(.bottom, 24)
            .friendsColumn()
        }
    }

    /// The screen's big title, as Threads sets it.
    private var title: some View {
        Text("Friends")
            .font(.ui(30, .bold))
            .tracking(-0.6)
            .foregroundStyle(FriendsInk.fg)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .accessibilityAddTraits(.isHeader)
    }

    private func heroRow(_ symbol: String, _ text: LocalizedStringKey) -> some View {
        HStack(spacing: 16) {
            Image(systemName: symbol)
                .font(.system(size: 19))
                .foregroundStyle(FriendsInk.fg)
                .frame(width: 36)
                .accessibilityHidden(true)
            Text(text)
                .font(.ui(15))
                .foregroundStyle(FriendsInk.fg)
            Spacer(minLength: 0)
        }
        .padding(.vertical, 14)
    }

    private func finishSignIn(_ result: Result<ASAuthorization, Error>) async {
        if case .failure(let failure) = result, (failure as? ASAuthorizationError)?.code == .canceled { return }
        isSigningIn = true
        defer { isSigningIn = false }
        do {
            try await AccountService.shared.complete(result)
            signInError = nil
            await service.refresh()
        } catch {
            signInError = String(localized: "Sign in with Apple didn't finish. Try again.")
        }
    }

    // MARK: - Loading / failed

    private var loading: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                title
                    .padding(.top, 8)
                    .padding(.horizontal, DS.Metric.gutter)
                FriendsLoadingPlaceholder()
            }
            .friendsColumn()
        }
        .scrollDisabled(true)
    }

    private func failed(_ message: String) -> some View {
        VStack(spacing: 14) {
            Spacer()
            Image(systemName: "exclamationmark.circle")
                .font(.system(size: 34, weight: .light))
                .foregroundStyle(FriendsInk.fg2)
                .accessibilityHidden(true)
            Text("Couldn't load Friends")
                .font(.ui(20, .bold))
                .foregroundStyle(FriendsInk.fg)
            Text(message)
                .font(.ui(15))
                .foregroundStyle(FriendsInk.fg2)
                .multilineTextAlignment(.center)
            Button(String(localized: "Retry")) {
                Task { await service.refresh() }
            }
            .buttonStyle(FriendsPrimaryButtonStyle())
            .frame(maxWidth: 260)
            .padding(.top, 6)
            Spacer()
        }
        .padding(.horizontal, 32)
        .frame(maxWidth: .infinity)
    }

    // MARK: - Ready

    private var ready: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header
                    .padding(.horizontal, DS.Metric.gutter)
                    .padding(.top, 8)
                    .padding(.bottom, 14)
                if let nudge = service.currentNudge {
                    let sender = service.friends.first { $0.id == nudge.fromId }
                    NudgeBanner(
                        nudge: nudge,
                        onNudgeBack: sender.map { f in {
                            sendNudge(f, nudge.kind, then: { service.markNudgedBack(nudge.id) })
                        } },
                        nudgedBack: service.nudgedBack.contains(nudge.id) || (sender.map { nudged.contains($0.id) } ?? false),
                        onDismiss: { withAnimation { service.dismissNudge(nudge.id) } })
                        .padding(.horizontal, DS.Metric.gutter)
                        .padding(.bottom, 16)
                }
                if !service.incoming.isEmpty { incomingStrip }
                if service.friends.isEmpty {
                    inviteCard
                        .padding(.horizontal, DS.Metric.gutter)
                        .padding(.top, 4)
                        .padding(.bottom, 16)
                }

                tabs

                switch segment {
                case .feed:
                    FriendsPhotoFeed(myEmoji: service.me?.emoji ?? "🙂",
                                     onPost: { photoSource = .camera },
                                     onOpenStory: { list, i in viewer = FriendsPhotoViewerRequest(stories: list, start: i) },
                                     onOpenPost: { photoDetail = FriendsPhotoDetailRequest(post: $0) },
                                     onToast: { toast = $0 })
                case .week:
                    FriendsBoard(nudged: nudged,
                                 onNudge: { f, kind in sendNudge(f, kind) },
                                 onOpen: { f in detail = FriendRef(id: f.id) },
                                 onStory: { openStory($0) })
                }
            }
            .padding(.bottom, 24)
            .friendsColumn()
            .animation(.spring(duration: 0.35), value: service.currentNudge?.id)
        }
        .refreshable { await service.refresh() }
    }

    /// "Friends" with my code, add a friend and my avatar (edits the
    /// profile) beside it.
    private var header: some View {
        HStack(spacing: 12) {
            title
            Spacer(minLength: 0)
            if let code = service.me?.code {
                FriendCodeChip(code: code, url: service.inviteURL, message: service.inviteMessage)
            }
            Button { showAdd = true } label: {
                Image(systemName: "person.badge.plus")
                    .font(.system(size: 21))
                    .foregroundStyle(FriendsInk.fg)
                    .frame(width: 34, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(String(localized: "Add friend"))
            Button { showEdit = true } label: {
                FriendMyAvatar(emoji: service.me?.emoji ?? "🙂", size: 34)
                    .frame(height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(String(localized: "Edit profile"))
            .accessibilityHint(String(localized: "Edits your friend profile"))
        }
        .frame(height: 48)
    }

    /// Feed and This week, underlined like Threads' tabs, edge to edge.
    private var tabs: some View {
        HStack(spacing: 0) {
            tab(.feed, "Feed")
            tab(.week, "This week")
        }
        .background(alignment: .bottom) { FriendsHairline() }
        .sensoryFeedback(.selection, trigger: segment)
    }

    private func tab(_ value: Segment, _ title: LocalizedStringKey) -> some View {
        let on = segment == value
        return Button {
            withAnimation(.snappy(duration: 0.25)) { segment = value }
        } label: {
            Text(title)
                .font(.ui(15, .semibold))
                .foregroundStyle(on ? FriendsInk.fg : FriendsInk.fg2)
                .lineLimit(1)
                .frame(maxWidth: .infinity)
                .frame(height: 46)
                .overlay(alignment: .bottom) {
                    if on {
                        Rectangle()
                            .fill(FriendsInk.fg)
                            .frame(height: 1)
                            .matchedGeometryEffect(id: "underline", in: tabLine)
                    }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private var incomingStrip: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                Text("Friend requests")
                    .font(.ui(15, .semibold))
                    .foregroundStyle(FriendsInk.fg)
                Text("\(service.incoming.count)")
                    .font(.ui(15))
                    .foregroundStyle(FriendsInk.fg2)
                    .monospacedDigit()
            }
            .padding(.horizontal, DS.Metric.gutter)
            .padding(.bottom, 2)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            ForEach(Array(service.incoming.enumerated()), id: \.element.id) { index, r in
                if index > 0 { FriendsHairline(inset: 72) }
                requestRow(r)
            }
        }
        .padding(.bottom, 6)
    }

    /// A request: Accept or Decline; ⋯ reports or blocks a stranger
    /// without accepting first.
    private func requestRow(_ r: FriendRequest) -> some View {
        HStack(alignment: .top, spacing: 12) {
            FriendAvatar(emoji: r.emoji, size: 40)
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top, spacing: 8) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(r.displayName)
                            .font(.ui(15, .semibold))
                            .foregroundStyle(FriendsInk.fg)
                            .lineLimit(1)
                        Text("wants to be friends · \(FriendsTime.short(r.createdDate ?? .now))",
                             comment: "Friend request subtitle: wants to be friends · 2h")
                            .font(.ui(15))
                            .foregroundStyle(FriendsInk.fg2)
                    }
                    .accessibilityElement(children: .combine)
                    Spacer(minLength: 0)
                    Menu {
                        Button { reportingRequest = r } label: {
                            Label(String(localized: "Report"), systemImage: "exclamationmark.bubble")
                        }
                        Button(role: .destructive) { blockRequest(r) } label: {
                            Label(String(localized: "Block"), systemImage: "hand.raised")
                        }
                    } label: {
                        Image(systemName: "ellipsis")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(FriendsInk.fg2)
                            .frame(width: 34, height: 28)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel(String(localized: "More options"))
                }
                HStack(spacing: 8) {
                    Button(String(localized: "Accept")) { respond(r, accept: true) }
                        .buttonStyle(FriendsButtonStyle())
                    Button(String(localized: "Decline")) { respond(r, accept: false) }
                        .buttonStyle(FriendsButtonStyle(filled: false))
                }
            }
        }
        .disabled(respondingTo == r.id)
        .padding(.horizontal, DS.Metric.gutter)
        .padding(.vertical, 12)
    }

    private var inviteCard: some View {
        VStack(spacing: 8) {
            Image(systemName: "hand.wave")
                .font(.system(size: 22))
                .foregroundStyle(FriendsInk.fg)
                .frame(width: 52, height: 52)
                .overlay(Circle().strokeBorder(FriendsInk.line, lineWidth: 1))
                .padding(.bottom, 4)
                .accessibilityHidden(true)
            Text("Training's better together")
                .font(.ui(17, .semibold))
                .foregroundStyle(FriendsInk.fg)
            Text("Send your code to a friend. Once they add you, you'll see each other's week.")
                .font(.ui(15))
                .foregroundStyle(FriendsInk.fg2)
                .multilineTextAlignment(.center)
            if let me = service.me, let url = service.inviteURL, let invite = service.inviteMessage {
                FriendCodeActions(code: me.code, url: url, message: invite, sharesFirst: true)
                    .padding(.top, 8)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity)
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .strokeBorder(FriendsInk.hair, lineWidth: 1))
    }

    // MARK: - Actions

    private func respond(_ r: FriendRequest, accept: Bool) {
        respondingTo = r.id
        Task {
            defer { respondingTo = nil }
            do {
                try await service.respond(r, accept: accept)
                if accept {
                    toast = String(localized: "You and \(r.displayName) are friends 🎉")
                    await service.loadFeed(reset: true)
                }
            } catch {
                toast = friendsMessage(error)
            }
        }
    }

    private func blockRequest(_ r: FriendRequest) {
        respondingTo = r.id
        Task {
            defer { respondingTo = nil }
            do {
                try await service.block(request: r)
                toast = String(localized: "Blocked \(r.displayName)")
            } catch {
                toast = friendsMessage(error)
            }
        }
    }

    /// Reports the sender of a request, then blocks them (which declines it).
    private func report(_ r: FriendRequest, _ reason: FriendReportReason) {
        respondingTo = r.id
        Task {
            defer { respondingTo = nil }
            do {
                try await service.report(request: r, reason: reason)
                try await service.block(request: r)
                toast = String(localized: "Thanks — we'll take a look.")
            } catch {
                toast = friendsMessage(error)
            }
        }
    }

    /// Sends a nudge. `show` puts the result on screen where the tap was
    /// (the friend sheet has its own toast); this view's toast otherwise.
    private func sendNudge(_ f: Friend, _ kind: FriendNudgeKind, show: ((String) -> Void)? = nil,
                           then: @escaping () -> Void = {}) {
        let say: (String) -> Void = show ?? { toast = $0 }
        guard !nudged.contains(f.id) else {
            say(String(localized: "Nudged \(f.displayName) today already"))
            return
        }
        guard nudging.insert(f.id).inserted else { return }
        Task {
            defer { nudging.remove(f.id) }
            do {
                try await service.nudge(f, kind: kind)
                markNudged(f)
                nudgeTick += 1
                then()
                say(String(localized: "Nudged \(f.displayName)", comment: "Toast after a nudge: Nudged Minh"))
            } catch {
                // The server allows one nudge a day per friend; say so on
                // the button too when it refuses for that.
                if (error as? FriendsError) == .alreadyNudged { markNudged(f) }
                say(friendsMessage(error))
            }
        }
    }

    /// The profile photo service's message, once, as a toast.
    private func showAvatarNotice() {
        guard let notice = avatars.notice else { return }
        avatars.notice = nil
        toast = notice
    }

    /// Listens for photos only while signed in with a profile and the app
    /// is in front; stops otherwise.
    private func syncPhotoListening() {
        if service.me != nil && scenePhase == .active {
            photos.startListening()
        } else {
            photos.stopListening()
        }
    }

    /// Opens the viewer on one person's photo, then walks the stories row.
    private func openStory(_ story: FriendPhotoStory) {
        let list = FriendsPhotoRing.ordered()
        let i = list.firstIndex { $0.authorId == story.authorId && $0.isMine == story.isMine } ?? 0
        viewer = FriendsPhotoViewerRequest(stories: list.isEmpty ? [story] : list, start: i)
    }

    private func markNudged(_ f: Friend) {
        NudgedToday.add(f.id)
        nudged = NudgedToday.ids()
    }

    // MARK: - A friend's invite link

    /// The code of a friend's invite link (`DeepLinkRouter.friendCode`, set
    /// when RootView follows musq://friends/add?code=…) once Friends is set
    /// up; nil before sign-in and the profile, which come first.
    private var linkedCodeToOffer: String? {
        service.me == nil ? nil : DeepLinkRouter.shared.friendCode
    }

    /// Opens Add a friend for an invite link's code; the sheet takes the
    /// code into its field itself (an open one takes it at once). What only
    /// shows something (a friend, a photo, a dialog) closes for it; a form,
    /// the camera or one of the root's sheets is left to finish, and the
    /// code waits until nothing covers the tab.
    private func offerLinkedCode() async {
        guard linkedCodeToOffer != nil, !showAdd else { return }
        detail = nil
        photoDetail = nil
        viewer = nil
        reportingRequest = nil
        // A moment for the tab switch, the app coming to the front or a
        // closing sheet.
        try? await Task.sleep(for: .milliseconds(400))
        while !Task.isCancelled, linkedCodeToOffer != nil, !showAdd {
            if !Self.isCoveredByModal {
                showAdd = true
                return
            }
            try? await Task.sleep(for: .milliseconds(500))
        }
    }

    /// Something is presented over the window (a sheet, a cover, a dialog,
    /// the camera, one of the root's sheets), or the app isn't in front: a
    /// sheet opened now wouldn't show.
    private static var isCoveredByModal: Bool {
        let scene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }
        guard let scene else { return true }
        return scene.windows.contains { $0.isKeyWindow && $0.rootViewController?.presentedViewController != nil }
    }

    /// The friend's code from an invite link while sign-in or the profile
    /// comes first: it's kept, and Add a friend opens with it after.
    private func linkedCodeNote(_ code: String, _ hint: LocalizedStringKey) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "person.badge.plus")
                .font(.system(size: 16))
                .foregroundStyle(FriendsInk.fg)
                .frame(width: 38, height: 38)
                .overlay(Circle().strokeBorder(FriendsInk.line, lineWidth: 1))
            VStack(alignment: .leading, spacing: 2) {
                Text("Friend code \(code)", comment: "Friends: a code from an invite link, kept until sign-in and the profile are done")
                    .font(.ui(15, .semibold))
                    .foregroundStyle(FriendsInk.fg)
                Text(hint)
                    .font(.ui(13))
                    .foregroundStyle(FriendsInk.fg2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .strokeBorder(FriendsInk.hair, lineWidth: 1))
        .accessibilityElement(children: .combine)
    }
}

/// The header's code chip (2026-12-05): a tap copies just the code, which
/// turns into "Copied" with a tick for 1.5 s, with a success tap; the arrow
/// shares the invite link. 2026-12-07: outlined, Threads style, with a
/// small copy icon before the code saying a tap copies it ("Copied" sits
/// over the code's own width, so the chip keeps its size in every language).
private struct FriendCodeChip: View {
    let code: String
    let url: URL?
    let message: String?

    @State private var copied = false
    @State private var copyTick = 0

    var body: some View {
        HStack(spacing: 0) {
            Button(action: copy) {
                HStack(spacing: 5) {
                    Image(systemName: copied ? "checkmark" : "doc.on.doc")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(copied ? FriendsInk.fg : FriendsInk.fg2)
                        .frame(width: 12)
                    Text(code)
                        .font(.system(size: 14, weight: .semibold, design: .monospaced))
                        .tracking(1.4)
                        .lineLimit(1)
                        .opacity(copied ? 0 : 1)
                        .overlay {
                            Text(FriendCodeText.copied)
                                .font(.ui(13, .semibold))
                                .lineLimit(1)
                                .minimumScaleFactor(0.5)
                                .opacity(copied ? 1 : 0)
                        }
                }
                .foregroundStyle(FriendsInk.fg)
                .padding(.leading, 10)
                .padding(.trailing, 10)
                .frame(height: 34)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(copied ? FriendCodeText.copied
                                : String(localized: "My code \(code). Copy", comment: "VoiceOver, the friend code chip"))
            if let url, let message {
                Rectangle()
                    .fill(FriendsInk.hair)
                    .frame(width: 0.5, height: 18)
                FriendInviteShareLink(url: url, message: message) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 14))
                        .foregroundStyle(FriendsInk.fg)
                        .frame(width: 36, height: 34)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel(FriendCodeText.shareLink)
            }
        }
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous)
            .strokeBorder(FriendsInk.line, lineWidth: 1))
        .fixedSize()
        .sensoryFeedback(.success, trigger: copyTick)
        // "Copied" for 1.5 s after the last tap (a new tap starts it again).
        .task(id: copyTick) {
            guard copyTick > 0 else { return }
            try? await Task.sleep(for: .seconds(1.5))
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.2)) { copied = false }
        }
    }

    private func copy() {
        UIPasteboard.general.string = code
        withAnimation(.easeOut(duration: 0.2)) { copied = true }
        copyTick += 1
        AccessibilityNotification.Announcement(String(localized: "Code copied")).post()
    }
}

private extension View {
    func bottomBarPadding() -> some View {
        clearOfLogButton(rowWidth: 640, inset: DS.Metric.gutter)
            .padding(.horizontal, DS.Metric.gutter)
            .padding(.top, 10)
            .padding(.bottom, 8)
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
            .background(DS.ink.opacity(0.96))
    }
}
