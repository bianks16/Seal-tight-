//
//  CornersView.swift
//  SealTight
//
//  05 — Corners & Bands. Checklist of every internal/external corner and
//  floor–wall junction; each must be reinforced with waterproofing band.
//

import SwiftUI

struct CornersView: View {
    @EnvironmentObject var store: AppStore
    let zoneID: UUID
    @State private var showAdd = false

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            if let zone = store.zone(zoneID) {
                let banded = zone.corners.filter { $0.banded }.count
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: Theme.Space.m) {
                        Card {
                            VStack(alignment: .leading, spacing: 10) {
                                SectionHeader(title: "Reinforcement Progress", systemImage: "ruler.fill", accent: Theme.hydro)
                                ProgressBar(value: zone.corners.isEmpty ? 0 : Double(banded) / Double(zone.corners.count),
                                            tint: banded == zone.corners.count && !zone.corners.isEmpty ? Theme.ok : Theme.hydro)
                                Text("\(banded)/\(zone.corners.count) corners & junctions banded")
                                    .font(Theme.caption(12.5)).foregroundColor(Theme.textSecond)
                            }
                        }

                        SectionHeader(title: "Corners & Junctions", systemImage: "list.bullet")
                        if zone.corners.isEmpty {
                            Card { EmptyState(icon: "ruler", title: "No corners listed", message: "Add each internal/external corner and the floor–wall junction.") }
                        } else {
                            ForEach(zone.corners) { corner in
                                cornerRow(zone: zone, corner: corner)
                            }
                        }

                        SecondaryButton(title: "Add Corner / Junction", systemImage: "plus") { showAdd = true }
                            .padding(.top, 4)
                    }
                    .padding(.horizontal, Theme.Space.m)
                    .padding(.vertical, Theme.Space.m)
                    .padding(.bottom, 60)
                }
            }
        }
        .navigationBarTitle("Corners & Bands", displayMode: .inline)
        .actionSheet(isPresented: $showAdd) {
            ActionSheet(title: Text("Add reinforcement node"), buttons:
                CornerKind.allCases.map { kind in .default(Text(kind.title)) { add(kind) } } + [.cancel()])
        }
    }

    private func cornerRow(zone: Zone, corner: CornerItem) -> some View {
        Card(padding: 12) {
            HStack(spacing: 12) {
                Image(systemName: corner.kind.icon).font(.system(size: 16, weight: .semibold))
                    .foregroundColor(corner.banded ? Theme.ok : Theme.risk).frame(width: 26)
                VStack(alignment: .leading, spacing: 2) {
                    Text(corner.label).font(Theme.body(15)).foregroundColor(Theme.text)
                    Text(corner.kind.title).font(Theme.caption(11.5)).foregroundColor(Theme.textMuted)
                }
                Spacer()
                Button(action: { toggle(zone: zone, corner: corner) }) {
                    Image(systemName: corner.banded ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 24)).foregroundColor(corner.banded ? Theme.ok : Theme.textMuted)
                }
                .buttonStyle(PlainButtonStyle())
                Button(action: { remove(zone: zone, corner: corner) }) {
                    Image(systemName: "trash").font(.system(size: 13, weight: .bold)).foregroundColor(Theme.fail)
                        .frame(width: 30, height: 30).background(Circle().fill(Theme.fail.opacity(0.14)))
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
    }

    private func toggle(zone: Zone, corner: CornerItem) {
        var z = zone
        if let i = z.corners.firstIndex(where: { $0.id == corner.id }) {
            z.corners[i].banded.toggle()
            store.updateZone(z)
            Haptic.select()
        }
    }

    private func remove(zone: Zone, corner: CornerItem) {
        var z = zone
        z.corners.removeAll { $0.id == corner.id }
        store.updateZone(z)
        Haptic.warning()
    }

    private func add(_ kind: CornerKind) {
        guard var z = store.zone(zoneID) else { return }
        let n = z.corners.filter { $0.kind == kind }.count + 1
        z.corners.append(CornerItem(kind: kind, label: "\(kind.title) \(n)"))
        store.updateZone(z)
        Haptic.success()
    }
}

// MARK: - Progress bar

struct ProgressBar: View {
    let value: Double      // 0…1
    var tint: Color = Theme.hydro

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.bgDeep).frame(height: 10)
                Capsule().fill(tint).frame(width: max(0, min(1, value)) * geo.size.width, height: 10)
            }
        }
        .frame(height: 10)
    }
}
