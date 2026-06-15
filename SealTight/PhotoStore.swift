//
//  PhotoStore.swift
//  SealTight
//
//  Saves photos as JPEGs in Documents/Photos and loads them by filename.
//  The model stores only the filename, keeping AppData JSON small.
//

import UIKit

final class PhotoStore {
    static let shared = PhotoStore()
    private init() { createDirIfNeeded() }

    private var dir: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return docs.appendingPathComponent("Photos", isDirectory: true)
    }

    private func createDirIfNeeded() {
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
    }

    /// Saves a downscaled JPEG and returns its filename.
    @discardableResult
    func save(_ image: UIImage) -> String? {
        let resized = image.downscaled(maxDimension: 1280)
        guard let data = resized.jpegData(compressionQuality: 0.8) else { return nil }
        let name = UUID().uuidString + ".jpg"
        let url = dir.appendingPathComponent(name)
        do {
            try data.write(to: url, options: .atomic)
            return name
        } catch { return nil }
    }

    func load(_ filename: String) -> UIImage? {
        let url = dir.appendingPathComponent(filename)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }

    func delete(_ filename: String) {
        let url = dir.appendingPathComponent(filename)
        try? FileManager.default.removeItem(at: url)
    }
}

extension UIImage {
    func downscaled(maxDimension: CGFloat) -> UIImage {
        let maxSide = max(size.width, size.height)
        guard maxSide > maxDimension else { return self }
        let scale = maxDimension / maxSide
        let newSize = CGSize(width: size.width * scale, height: size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: newSize)
        return renderer.image { _ in draw(in: CGRect(origin: .zero, size: newSize)) }
    }
}
