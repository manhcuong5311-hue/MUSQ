//
//  FriendsAvatarPicker.swift
//  GymWorkout
//
//  Picking a Friends profile photo (2026-12-05): MUSQ's own camera sheet
//  (InAppCamera, its square card) or the photo library (PhotosPicker: no
//  library permission needed, images only). The picture comes back upright
//  and at most 2,048 px; FriendsAvatarService.prepare crops and shrinks it.
//

import PhotosUI
import SwiftUI
import UIKit

extension View {
    /// Takes or picks a profile photo when `source` is set (the camera on a
    /// device that has one, else the library). `onPicked` gets the picture,
    /// or nil when the library's photo couldn't be read; nothing when the
    /// sheet is closed without one.
    func friendsAvatarPicker(source: Binding<FriendsPhotoSource?>,
                             onPicked: @escaping (UIImage?) -> Void) -> some View {
        modifier(FriendsAvatarPickerModifier(source: source, onPicked: onPicked))
    }
}

private struct FriendsAvatarPickerModifier: ViewModifier {
    @Binding var source: FriendsPhotoSource?
    var onPicked: (UIImage?) -> Void

    @State private var showsCamera = false
    @State private var showsLibrary = false
    @State private var pickerItem: PhotosPickerItem?
    /// The camera's photo, handed over once its sheet has gone.
    @State private var shot: UIImage?

    func body(content: Content) -> some View {
        content
            .onChange(of: source) { _, new in
                guard let new else { return }
                source = nil
                if new == .camera && InAppCamera.isAvailable {
                    showsCamera = true
                } else {
                    showsLibrary = true
                }
            }
            // The Friends camera: a square card, like the photo itself.
            .inAppCamera(isPresented: $showsCamera, .friends, onDismiss: {
                guard let taken = shot else { return }
                shot = nil
                onPicked(taken)
            }) { image in shot = image }
            .photosPicker(isPresented: $showsLibrary, selection: $pickerItem, matching: .images)
            .onChange(of: pickerItem) { _, item in
                guard let item else { return }
                pickerItem = nil
                Task { onPicked(await PickedPhoto.load(item)) }
            }
    }
}
