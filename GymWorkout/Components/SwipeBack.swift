//
//  SwipeBack.swift
//  GymWorkout
//
//  The edge swipe back on a pushed page that draws its own back button
//  (2026-11-29, the pillar pages). SwiftUI turns the navigation
//  controller's interactive pop off as soon as a page uses
//  `navigationBarBackButtonHidden()`, so a page with custom glass back
//  circles could only be left by its button. While such a page is on
//  screen this hands the pop gesture a delegate that lets it begin
//  whenever there is a page to go back to, and gives the old delegate back
//  as the page leaves (a cancelled swipe brings the page back and with it
//  the swipe). Other pages keep whatever they had.
//

import SwiftUI
import UIKit

extension View {
    /// Keeps the left-edge swipe back on a page that hides the system back
    /// button.
    func keepsSwipeBack() -> some View {
        background(SwipeBackEnabler().frame(width: 0, height: 0))
    }
}

private struct SwipeBackEnabler: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> Controller { Controller() }
    func updateUIViewController(_ controller: Controller, context: Context) {}

    final class Controller: UIViewController, UIGestureRecognizerDelegate {
        /// The pop gesture's own delegate and state while ours stands in.
        private weak var savedDelegate: UIGestureRecognizerDelegate?
        private var savedEnabled = true
        private var standingIn = false

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            guard !standingIn, let pop = navigationController?.interactivePopGestureRecognizer else { return }
            savedDelegate = pop.delegate
            savedEnabled = pop.isEnabled
            pop.delegate = self
            pop.isEnabled = true
            standingIn = true
        }

        override func viewWillDisappear(_ animated: Bool) {
            super.viewWillDisappear(animated)
            guard standingIn, let pop = navigationController?.interactivePopGestureRecognizer else { return }
            pop.delegate = savedDelegate
            pop.isEnabled = savedEnabled
            standingIn = false
        }

        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            (navigationController?.viewControllers.count ?? 0) > 1
        }
    }
}
