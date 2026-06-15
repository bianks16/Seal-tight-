//
//  ZoneDetailView.swift
//  SealTight
//
//  12 — Zone Detail. The hub for one zone: cake, nodes, consumption, test
//  status, photos, history, and links to every per-zone tool.
//

import SwiftUI

struct ZoneDetailView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.presentationMode) private var presentationMode
    let zoneID: UUID

    @State private var showEdit = false
    @State private var showDeleteConfirm = false

    var body: some View {
        ZStack {
            SealBackground()
            if let zone = store.zone(zoneID) {
                content(zone)
            } else {
                EmptyState(icon: "drop.degreesign", title: "Zone removed", message: "This zone no longer exists.")
            }
        }
        .navigationBarTitle("", displayMode: .inline)
        .navigationBarItems(trailing: Button(action: { showEdit = true }) {
            Image(systemName: "slider.horizontal.3").foregroundColor(Theme.hydro)
        })
        .sheet(isPresented: $showEdit) {
            AddZoneView(editingZoneID: zoneID).environmentObject(store)
        }
    }

    private func content(_ zone: Zone) -> some View {
        let status = store.status(zone)
        let cov = store.coverage(zone)
        let gate = store.gate(zone)

        return ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: Theme.Space.m) {
                // header
                HStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 14).fill(Theme.hydro.opacity(0.16)).frame(width: 52, height: 52)
                        Image(systemName: zone.type.icon).font(.system(size: 24, weight: .semibold)).foregroundColor(Theme.hydro)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(zone.name).font(Theme.title(23)).foregroundColor(Theme.text)
                        Text("\(zone.type.title) · \(zone.membrane.title)").font(Theme.caption(13)).foregroundColor(Theme.textSecond)
                    }
                    Spacer()
                }
                StatusBadge(text: status.title, color: status.color, systemImage: status.icon)

                // cross-section preview
                Card {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeader(title: "Waterproofing Cake", systemImage: "square.stack.3d.up.fill")
                        LayerCrossSection(layers: zone.layers, turnUp: zone.wallTurnUp,
                                          showWater: zone.floodTest.status == .inProgress, animateWater: true)
                            .frame(height: 130)
                            .background(RoundedRectangle(cornerRadius: Theme.Radius.m).fill(Theme.bgDeep))
                            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.m))
                        HStack(spacing: 10) {
                            StatPill(value: Fmt.area(cov.totalArea), label: "Total area", accent: Theme.hydro)
                            StatPill(value: Fmt.mm(zone.wallTurnUp), label: "Turn-up", accent: Theme.primary)
                            StatPill(value: "\(zone.layers.count)", label: "Layers", accent: Theme.hydroHi)
                        }
                    }
                }

                // gate banner
                gateBanner(gate)

                // tools grid
                SectionHeader(title: "Tools", systemImage: "wrench.and.screwdriver.fill")
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    toolLink("Layer Stack", "square.stack.3d.up.fill", Theme.hydro, AnyView(LayerStackView(zoneID: zoneID)))
                    toolLink("Coverage & Coats", "drop.fill", Theme.primary, AnyView(CoverageView(zoneID: zoneID)))
                    toolLink("Corners & Bands", "ruler.fill", Theme.hydroHi, AnyView(CornersView(zoneID: zoneID)))
                    toolLink("Penetrations", "circle.grid.cross.fill", Theme.risk, AnyView(PenetrationDetailView(zoneID: zoneID)))
                    toolLink("Layer Scheduler", "timer", Theme.warm, AnyView(LayerSchedulerView(zoneID: zoneID)))
                    toolLink("Flood Test", "drop.triangle.fill", Theme.testing, AnyView(FloodTestView(zoneID: zoneID)))
                    toolLink("Drain & Slope", "arrow.down.right", Theme.primary, AnyView(SlopeView(zoneID: zoneID)))
                    toolLink("Material Cost", "dollarsign.circle.fill", Theme.ok, AnyView(MaterialCostView(zoneID: zoneID)))
                    toolLink("Photos", "photo.fill", Theme.hydro, AnyView(MarkerPhotoView(zoneID: zoneID)))
                    toolLink("Pre-Tile Check", "checklist", Theme.ok, AnyView(PreTileCheckView(zoneID: zoneID)))
                    toolLink("Leak Watch", "exclamationmark.triangle.fill", Theme.fail, AnyView(LeakWatchView(zoneID: zoneID)))
                }

                DangerButton(title: "Delete Zone", systemImage: "trash.fill") {
                    showDeleteConfirm = true
                }
                .padding(.top, Theme.Space.s)
                .alert(isPresented: $showDeleteConfirm) {
                    Alert(title: Text("Delete \(zone.name)?"),
                          message: Text("This removes the zone and its photos. This cannot be undone."),
                          primaryButton: .destructive(Text("Delete")) {
                              store.deleteZone(zone)
                              presentationMode.wrappedValue.dismiss()
                          },
                          secondaryButton: .cancel())
                }
            }
            .padding(.horizontal, Theme.Space.m)
            .padding(.top, Theme.Space.s)
            .padding(.bottom, 100)
        }
    }

    private func gateBanner(_ gate: GateState) -> some View {
        let ready = gate.tileReady
        return HStack(spacing: 12) {
            Image(systemName: ready ? "checkmark.seal.fill" : "lock.fill")
                .font(.system(size: 22, weight: .bold))
                .foregroundColor(ready ? Theme.ok : Theme.testing)
            VStack(alignment: .leading, spacing: 2) {
                Text(ready ? "Tile-ready unlocked" : "Tile-ready locked")
                    .font(Theme.heading(15)).foregroundColor(ready ? Theme.ok : Theme.text)
                Text(ready ? "All checks passed including the flood test."
                           : "Pass the flood test and finish all nodes to unlock.")
                    .font(Theme.caption(12)).foregroundColor(Theme.textSecond)
            }
            Spacer()
        }
        .padding(Theme.Space.m)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.l)
            .fill((ready ? Theme.ok : Theme.testing).opacity(0.12)))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.l)
            .stroke((ready ? Theme.ok : Theme.testing).opacity(0.4), lineWidth: 1))
    }

    private func toolLink(_ title: String, _ icon: String, _ tint: Color, _ dest: AnyView) -> some View {
        NavigationLink(destination: dest) {
            HStack(spacing: 10) {
                Image(systemName: icon).font(.system(size: 17, weight: .semibold)).foregroundColor(tint).frame(width: 26)
                Text(title).font(Theme.body(14)).foregroundColor(Theme.text)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(.vertical, 14).padding(.horizontal, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: Theme.Radius.m).fill(Theme.card))
            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m).stroke(Theme.border, lineWidth: 1))
        }
        .buttonStyle(PlainButtonStyle())
    }
}
