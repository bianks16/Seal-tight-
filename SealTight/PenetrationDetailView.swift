//
//  PenetrationDetailView.swift
//  SealTight
//
//  06 — Penetration Detail. Drains, pipes and outlets are the #1 leak spots.
//  Each gets its own card: collar / cuff, final seal, a photo and a note.
//

import SwiftUI

struct PenetrationDetailView: View {
    @EnvironmentObject var store: AppStore
    let zoneID: UUID
    @State private var showAdd = false
    @State private var pickingID: UUID?

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            if let zone = store.zone(zoneID) {
                let collared = zone.penetrations.filter { $0.collarInstalled }.count
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: Theme.Space.m) {
                        Card {
                            HStack(spacing: 12) {
                                Image(systemName: "exclamationmark.triangle.fill").font(.system(size: 22))
                                    .foregroundColor(Theme.risk)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Leak hotspots").font(Theme.heading(15)).foregroundColor(Theme.text)
                                    Text("\(collared)/\(zone.penetrations.count) collared. Every penetration must have a cuff.")
                                        .font(Theme.caption(12)).foregroundColor(Theme.textSecond)
                                }
                                Spacer()
                            }
                        }

                        if zone.penetrations.isEmpty {
                            Card { EmptyState(icon: "circle.grid.cross", title: "No penetrations", message: "Add each drain, pipe and outlet that pierces the membrane.") }
                        } else {
                            ForEach(zone.penetrations) { pen in
                                penCard(zone: zone, pen: pen)
                            }
                        }

                        SecondaryButton(title: "Add Penetration", systemImage: "plus") { showAdd = true }
                            .padding(.top, 4)
                    }
                    .padding(.horizontal, Theme.Space.m)
                    .padding(.vertical, Theme.Space.m)
                    .padding(.bottom, 60)
                }
            }
        }
        .navigationBarTitle("Penetrations", displayMode: .inline)
        .actionSheet(isPresented: $showAdd) {
            ActionSheet(title: Text("Add penetration"), buttons:
                PenetrationType.allCases.map { t in .default(Text(t.title)) { add(t) } } + [.cancel()])
        }
        .sheet(item: pickingBinding) { _ in
            PhotoPicker { image in
                if let id = pickingID, let name = PhotoStore.shared.save(image) {
                    setPhoto(penID: id, filename: name)
                }
            }
        }
    }

    private var pickingBinding: Binding<IDWrap?> {
        Binding(
            get: { pickingID.map(IDWrap.init) },
            set: { pickingID = $0?.id }
        )
    }

    private func penCard(zone: Zone, pen: Penetration) -> some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    Image(systemName: pen.type.icon).font(.system(size: 18, weight: .semibold))
                        .foregroundColor(Theme.risk).frame(width: 26)
                    VStack(alignment: .leading, spacing: 2) {
                        TextField("Label", text: labelBinding(zone: zone, pen: pen))
                            .font(Theme.heading(15)).foregroundColor(Theme.text)
                        Text(pen.type.title).font(Theme.caption(11.5)).foregroundColor(Theme.textMuted)
                    }
                    Spacer()
                    Button(action: { remove(zone: zone, pen: pen) }) {
                        Image(systemName: "trash").font(.system(size: 13, weight: .bold)).foregroundColor(Theme.fail)
                            .frame(width: 32, height: 32).background(Circle().fill(Theme.fail.opacity(0.14)))
                    }
                    .buttonStyle(PlainButtonStyle())
                }

                CheckRow(title: "Collar / cuff installed", systemImage: "circle.circle.fill",
                         on: collarBinding(zone: zone, pen: pen), onColor: Theme.ok)
                CheckRow(title: "Final seal / apron done", systemImage: "checkmark.shield.fill",
                         on: sealedBinding(zone: zone, pen: pen), onColor: Theme.ok)

                // photo
                Button(action: { pickingID = pen.id }) {
                    HStack(spacing: 12) {
                        StoredImage(filename: pen.photo, cornerRadius: 10).frame(width: 60, height: 60)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(pen.photo == nil ? "Add photo" : "Replace photo")
                                .font(Theme.body(14)).foregroundColor(Theme.hydro)
                            Text("Document the cuff before it's covered").font(Theme.caption(11)).foregroundColor(Theme.textMuted)
                        }
                        Spacer()
                        Image(systemName: "camera.fill").foregroundColor(Theme.textMuted)
                    }
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
    }

    // bindings
    private func labelBinding(zone: Zone, pen: Penetration) -> Binding<String> {
        Binding(get: { pen.label }, set: { newVal in mutate(zone) { z in
            if let i = z.penetrations.firstIndex(where: { $0.id == pen.id }) { z.penetrations[i].label = newVal } } })
    }
    private func collarBinding(zone: Zone, pen: Penetration) -> Binding<Bool> {
        Binding(get: { pen.collarInstalled }, set: { newVal in mutate(zone) { z in
            if let i = z.penetrations.firstIndex(where: { $0.id == pen.id }) { z.penetrations[i].collarInstalled = newVal } } })
    }
    private func sealedBinding(zone: Zone, pen: Penetration) -> Binding<Bool> {
        Binding(get: { pen.sealed }, set: { newVal in mutate(zone) { z in
            if let i = z.penetrations.firstIndex(where: { $0.id == pen.id }) { z.penetrations[i].sealed = newVal } } })
    }

    private func mutate(_ zone: Zone, _ change: (inout Zone) -> Void) {
        var z = zone; change(&z); store.updateZone(z)
    }

    private func setPhoto(penID: UUID, filename: String) {
        guard var z = store.zone(zoneID) else { return }
        if let i = z.penetrations.firstIndex(where: { $0.id == penID }) {
            if let old = z.penetrations[i].photo { PhotoStore.shared.delete(old) }
            z.penetrations[i].photo = filename
            store.updateZone(z)
        }
    }

    private func add(_ type: PenetrationType) {
        guard var z = store.zone(zoneID) else { return }
        let n = z.penetrations.filter { $0.type == type }.count + 1
        z.penetrations.append(Penetration(type: type, label: "\(type.title) \(n)"))
        store.updateZone(z)
        Haptic.success()
    }

    private func remove(zone: Zone, pen: Penetration) {
        var z = zone
        if let p = z.penetrations.first(where: { $0.id == pen.id }), let f = p.photo { PhotoStore.shared.delete(f) }
        z.penetrations.removeAll { $0.id == pen.id }
        store.updateZone(z)
        Haptic.warning()
    }
}

/// Wrapper so a bare UUID can drive `.sheet(item:)`.
struct IDWrap: Identifiable { let id: UUID }
