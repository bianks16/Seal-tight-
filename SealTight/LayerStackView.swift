//
//  LayerStackView.swift
//  SealTight
//
//  03 — Layer Stack. Cross-section cake builder: primer → corner band →
//  membrane coats → mesh → protective screed. Reorder, set thickness, add/remove.
//

import SwiftUI

struct LayerStackView: View {
    @EnvironmentObject var store: AppStore
    let zoneID: UUID
    @State private var showAddSheet = false

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            if let zone = store.zone(zoneID) {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: Theme.Space.m) {
                        Card {
                            VStack(alignment: .leading, spacing: 8) {
                                SectionHeader(title: "Cross-Section", systemImage: "square.stack.3d.up.fill")
                                LayerCrossSection(layers: zone.layers, turnUp: zone.wallTurnUp)
                                    .frame(height: 150)
                                    .background(RoundedRectangle(cornerRadius: Theme.Radius.m).fill(Theme.bgDeep))
                                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.m))
                                Text("Build from substrate up. Tap a layer to set thickness; reorder with the arrows.")
                                    .font(Theme.caption(12)).foregroundColor(Theme.textMuted)
                            }
                        }

                        SectionHeader(title: "Layers (\(zone.layers.count))", systemImage: "list.bullet.indent")
                        let ordered = zone.layers.sorted { $0.order < $1.order }
                        ForEach(Array(ordered.enumerated()), id: \.element.id) { idx, layer in
                            layerRow(zone: zone, layer: layer, index: idx, total: ordered.count)
                        }

                        SecondaryButton(title: "Add Layer", systemImage: "plus") { showAddSheet = true }
                            .padding(.top, 4)
                    }
                    .padding(.horizontal, Theme.Space.m)
                    .padding(.vertical, Theme.Space.m)
                    .padding(.bottom, 60)
                }
            }
        }
        .navigationBarTitle("Layer Stack", displayMode: .inline)
        .actionSheet(isPresented: $showAddSheet) {
            ActionSheet(title: Text("Add layer"), buttons:
                LayerKind.allCases.map { kind in
                    .default(Text(kind.title)) { addLayer(kind) }
                } + [.cancel()])
        }
    }

    private func layerRow(zone: Zone, layer: Layer, index: Int, total: Int) -> some View {
        Card(padding: 12) {
            VStack(spacing: 10) {
                HStack(spacing: 10) {
                    RoundedRectangle(cornerRadius: 6).fill(layer.kind.color).frame(width: 14, height: 36)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(layer.kind.title).font(Theme.heading(15)).foregroundColor(Theme.text)
                        Text("\(Fmt.number(layer.thicknessMM, layer.thicknessMM < 5 ? 2 : 0)) mm · dry \(Fmt.hours(layer.dryHours))")
                            .font(Theme.caption(11.5)).foregroundColor(Theme.textSecond)
                    }
                    Spacer()
                    VStack(spacing: 6) {
                        moveButton("chevron.up", enabled: index > 0) { move(zone: zone, layer: layer, up: true) }
                        moveButton("chevron.down", enabled: index < total - 1) { move(zone: zone, layer: layer, up: false) }
                    }
                    Button(action: { removeLayer(zone: zone, layer: layer) }) {
                        Image(systemName: "trash").font(.system(size: 14, weight: .bold)).foregroundColor(Theme.fail)
                            .frame(width: 34, height: 34).background(Circle().fill(Theme.fail.opacity(0.14)))
                    }
                    .buttonStyle(PlainButtonStyle())
                }

                // thickness slider
                HStack(spacing: 10) {
                    Image(systemName: "ruler").font(.system(size: 12)).foregroundColor(Theme.textMuted)
                    Slider(value: thicknessBinding(zone: zone, layer: layer),
                           in: thicknessRange(layer.kind), step: stepFor(layer.kind))
                        .accentColor(Theme.hydro)
                    Text("\(Fmt.number(layer.thicknessMM, layer.thicknessMM < 5 ? 2 : 0)) mm")
                        .font(Theme.numeric(13)).foregroundColor(Theme.text).frame(width: 64, alignment: .trailing)
                }
            }
        }
    }

    private func moveButton(_ icon: String, enabled: Bool, _ action: @escaping () -> Void) -> some View {
        Button(action: { if enabled { action() } }) {
            Image(systemName: icon).font(.system(size: 11, weight: .bold))
                .foregroundColor(enabled ? Theme.primary : Theme.textMuted)
                .frame(width: 30, height: 20)
                .background(RoundedRectangle(cornerRadius: 6).fill(Theme.bgSoft))
        }
        .buttonStyle(PlainButtonStyle())
    }

    private func thicknessRange(_ kind: LayerKind) -> ClosedRange<Double> {
        switch kind {
        case .primer:            return 0.1...1.0
        case .cornerBand:        return 0.5...3.0
        case .membraneCoat:      return 0.5...3.0
        case .reinforcementMesh: return 0.2...2.0
        case .protectiveScreed:  return 20...80
        }
    }
    private func stepFor(_ kind: LayerKind) -> Double { kind == .protectiveScreed ? 5 : 0.1 }

    private func thicknessBinding(zone: Zone, layer: Layer) -> Binding<Double> {
        Binding(
            get: { layer.thicknessMM },
            set: { newVal in
                var z = zone
                if let i = z.layers.firstIndex(where: { $0.id == layer.id }) {
                    z.layers[i].thicknessMM = newVal
                    store.updateZone(z)
                }
            }
        )
    }

    private func move(zone: Zone, layer: Layer, up: Bool) {
        var z = zone
        let ordered = z.layers.sorted { $0.order < $1.order }
        guard let pos = ordered.firstIndex(where: { $0.id == layer.id }) else { return }
        let swap = up ? pos - 1 : pos + 1
        guard swap >= 0, swap < ordered.count else { return }
        let a = ordered[pos].id, b = ordered[swap].id
        if let ia = z.layers.firstIndex(where: { $0.id == a }),
           let ib = z.layers.firstIndex(where: { $0.id == b }) {
            let tmp = z.layers[ia].order
            z.layers[ia].order = z.layers[ib].order
            z.layers[ib].order = tmp
            store.updateZone(z)
            Haptic.light()
        }
    }

    private func addLayer(_ kind: LayerKind) {
        guard var z = store.zone(zoneID) else { return }
        let nextOrder = (z.layers.map { $0.order }.max() ?? -1) + 1
        z.layers.append(Layer(kind: kind, order: nextOrder))
        store.updateZone(z)
        Haptic.success()
    }

    private func removeLayer(zone: Zone, layer: Layer) {
        var z = zone
        z.layers.removeAll { $0.id == layer.id }
        // re-pack orders
        let reordered = z.layers.sorted { $0.order < $1.order }
        for (i, l) in reordered.enumerated() {
            if let idx = z.layers.firstIndex(where: { $0.id == l.id }) { z.layers[idx].order = i }
        }
        store.updateZone(z)
        Haptic.warning()
    }
}
