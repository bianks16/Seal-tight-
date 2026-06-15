//
//  PhotoPicker.swift
//  SealTight
//
//  PHPickerViewController wrapper (iOS 14+) for picking a single photo.
//

import SwiftUI
import PhotosUI

struct PhotoPicker: UIViewControllerRepresentable {
    var onPick: (UIImage) -> Void
    @Environment(\.presentationMode) private var presentationMode

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var config = PHPickerConfiguration()
        config.filter = .images
        config.selectionLimit = 1
        let picker = PHPickerViewController(configuration: config)
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let parent: PhotoPicker
        init(_ parent: PhotoPicker) { self.parent = parent }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            parent.presentationMode.wrappedValue.dismiss()
            guard let provider = results.first?.itemProvider,
                  provider.canLoadObject(ofClass: UIImage.self) else { return }
            provider.loadObject(ofClass: UIImage.self) { object, _ in
                if let image = object as? UIImage {
                    DispatchQueue.main.async { self.parent.onPick(image) }
                }
            }
        }
    }
}

/// Loads + caches a stored photo for display.
struct StoredImage: View {
    let filename: String?
    var cornerRadius: CGFloat = Theme.Radius.m
    @State private var image: UIImage?

    var body: some View {
        Group {
            if let image = image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                ZStack {
                    Theme.cardHi
                    Image(systemName: "photo")
                        .font(.system(size: 22))
                        .foregroundColor(Theme.textMuted)
                }
            }
        }
        .clipped()
        .cornerRadius(cornerRadius)
        .onAppear {
            if let filename = filename, image == nil {
                DispatchQueue.global(qos: .userInitiated).async {
                    let loaded = PhotoStore.shared.load(filename)
                    DispatchQueue.main.async { self.image = loaded }
                }
            }
        }
    }
}
