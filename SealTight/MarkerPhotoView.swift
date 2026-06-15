//
//  MarkerPhotoView.swift
//  SealTight
//
//  11 — Marker Photo. Photos of layers, corners and penetrations with captions
//  (turn-up height, number of coats, before/after).
//

import SwiftUI

struct MarkerPhotoView: View {
    @EnvironmentObject var store: AppStore
    let zoneID: UUID
    @State private var showPicker = false

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            if let zone = store.zone(zoneID) {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: Theme.Space.m) {
                        SecondaryButton(title: "Add Photo", systemImage: "camera.fill") { showPicker = true }

                        if zone.photos.isEmpty {
                            Card { EmptyState(icon: "photo.on.rectangle", title: "No photos yet", message: "Capture each layer, corner and penetration before it's covered.") }
                        } else {
                            ForEach(zone.photos) { photo in
                                photoCard(zone: zone, photo: photo)
                            }
                        }
                    }
                    .padding(.horizontal, Theme.Space.m)
                    .padding(.vertical, Theme.Space.m)
                    .padding(.bottom, 60)
                }
            }
        }
        .navigationBarTitle("Photos", displayMode: .inline)
        .sheet(isPresented: $showPicker) {
            PhotoPicker { image in
                if let name = PhotoStore.shared.save(image) {
                    store.addPhoto(zoneID: zoneID, PhotoRef(filename: name, caption: "", kind: .layer))
                    Haptic.success()
                }
            }
        }
    }

    private func photoCard(zone: Zone, photo: PhotoRef) -> some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                StoredImage(filename: photo.filename)
                    .frame(height: 200)
                    .frame(maxWidth: .infinity)

                HStack(spacing: 8) {
                    ForEach(PhotoKind.allCases) { kind in
                        Chip(title: kind.title, selected: photo.kind == kind) {
                            setKind(zone: zone, photo: photo, kind: kind)
                        }
                    }
                }

                TextField("Caption (e.g. turn-up 200 mm, coat 2)", text: captionBinding(zone: zone, photo: photo))
                    .font(Theme.body(14)).foregroundColor(Theme.text)
                    .padding(.vertical, 10).padding(.horizontal, Theme.Space.m)
                    .background(RoundedRectangle(cornerRadius: Theme.Radius.m).fill(Theme.bgSoft))
                    .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m).stroke(Theme.border, lineWidth: 1))

                HStack {
                    Text(Fmt.date(photo.date)).font(Theme.caption(11.5)).foregroundColor(Theme.textMuted)
                    Spacer()
                    Button(action: { store.removePhoto(zoneID: zoneID, photoID: photo.id); Haptic.warning() }) {
                        HStack(spacing: 4) {
                            Image(systemName: "trash").font(.system(size: 12, weight: .bold))
                            Text("Delete").font(Theme.caption(12))
                        }
                        .foregroundColor(Theme.fail)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
        }
    }

    private func captionBinding(zone: Zone, photo: PhotoRef) -> Binding<String> {
        Binding(get: { photo.caption }, set: { v in
            var z = zone
            if let i = z.photos.firstIndex(where: { $0.id == photo.id }) { z.photos[i].caption = v; store.updateZone(z) }
        })
    }

    private func setKind(zone: Zone, photo: PhotoRef, kind: PhotoKind) {
        var z = zone
        if let i = z.photos.firstIndex(where: { $0.id == photo.id }) { z.photos[i].kind = kind; store.updateZone(z); Haptic.select() }
    }
}
