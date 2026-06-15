//
//  SealBoardView.swift
//  SealTight
//
//  01 — Seal Board (main). Zones with cake composition + status, plus a
//  summary of total area, coats and nodes still needing reinforcement.
//

import SwiftUI

struct SealBoardView: View {
    @EnvironmentObject var store: AppStore
    @State private var showAddZone = false

    var body: some View {
        NavigationView {
            ZStack {
                SealBackground()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: Theme.Space.m) {
                        header
                        summaryCard

                        SectionHeader(title: "Zones", systemImage: "square.grid.2x2.fill")
                            .padding(.top, 4)

                        if store.data.zones.isEmpty {
                            Card {
                                EmptyState(icon: "drop.degreesign",
                                           title: "No zones yet",
                                           message: "Add a wet zone to start building its waterproofing cake.")
                            }
                        } else {
                            ForEach(store.data.zones) { zone in
                                NavigationLink(destination: ZoneDetailView(zoneID: zone.id)) {
                                    ZoneCard(zone: zone)
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                        }
                    }
                    .padding(.horizontal, Theme.Space.m)
                    .padding(.bottom, 90)
                }
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showAddZone) {
                AddZoneView().environmentObject(store)
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Seal Board").font(Theme.title(28)).foregroundColor(Theme.text)
                Text("Seal it. Test it. Trust it.").font(Theme.caption(13)).foregroundColor(Theme.hydroHi)
            }
            Spacer()
            Button(action: { Haptic.tap(); showAddZone = true }) {
                Image(systemName: "plus")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(Theme.onPrimary)
                    .frame(width: 46, height: 46)
                    .background(Circle().fill(Theme.hydroGradient))
                    .shadow(color: Theme.hydroGlow, radius: 10, y: 4)
            }
            .buttonStyle(PlainButtonStyle())
        }
        .padding(.top, Theme.Space.s)
    }

    private var summaryCard: some View {
        let s = store.summary()
        return Card {
            VStack(spacing: Theme.Space.m) {
                HStack(spacing: 10) {
                    StatPill(value: Fmt.number(s.totalArea, 1), label: "Total m²",
                             accent: Theme.hydro, systemImage: "ruler.fill")
                    StatPill(value: "\(s.zoneCount)", label: "Zones",
                             accent: Theme.primary, systemImage: "square.grid.2x2.fill")
                    StatPill(value: "\(s.tileReady)", label: "Tile-Ready",
                             accent: Theme.ok, systemImage: "checkmark.seal.fill")
                }
                HStack(spacing: 10) {
                    StatPill(value: "\(s.totalCoats)", label: "Coats / Layers",
                             accent: Theme.hydroHi, systemImage: "square.stack.3d.up.fill")
                    StatPill(value: "\(s.nodesToReinforce)", label: "Nodes to Reinforce",
                             accent: s.nodesToReinforce > 0 ? Theme.risk : Theme.ok,
                             systemImage: "exclamationmark.triangle.fill")
                }
            }
        }
    }
}

// MARK: - Zone card

struct ZoneCard: View {
    @EnvironmentObject var store: AppStore
    let zone: Zone

    var body: some View {
        let status = store.status(zone)
        let cov = store.coverage(zone)
        let nodes = zone.corners.filter { !$0.banded }.count + zone.penetrations.filter { !$0.collarInstalled }.count

        Card {
            VStack(alignment: .leading, spacing: Theme.Space.s) {
                HStack(spacing: 10) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12).fill(Theme.hydro.opacity(0.16)).frame(width: 44, height: 44)
                        Image(systemName: zone.type.icon).font(.system(size: 20, weight: .semibold)).foregroundColor(Theme.hydro)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(zone.name).font(Theme.heading(17)).foregroundColor(Theme.text)
                        Text("\(zone.type.title) · \(zone.membrane.title)")
                            .font(Theme.caption(12.5)).foregroundColor(Theme.textSecond)
                    }
                    Spacer()
                    StatusBadge(text: status.title, color: status.color, systemImage: status.icon)
                }

                // mini cross-section
                LayerCrossSection(layers: zone.layers, turnUp: zone.wallTurnUp,
                                  showWater: zone.floodTest.status == .inProgress, animateWater: false)
                    .frame(height: 70)
                    .background(RoundedRectangle(cornerRadius: Theme.Radius.m).fill(Theme.bgDeep))
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.m))

                HStack(spacing: 8) {
                    miniStat(icon: "ruler", value: Fmt.area(cov.totalArea), tint: Theme.hydro)
                    miniStat(icon: "square.stack.3d.up", value: "\(zone.layers.count) layers", tint: Theme.primary)
                    miniStat(icon: "exclamationmark.triangle.fill",
                             value: "\(nodes) open", tint: nodes > 0 ? Theme.risk : Theme.ok)
                }

                // flood-test gate indicator
                HStack(spacing: 6) {
                    Image(systemName: store.gate(zone).tileReady ? "lock.open.fill" : "lock.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(store.gate(zone).tileReady ? Theme.ok : Theme.testing)
                    Text(store.gate(zone).tileReady ? "Tile-ready unlocked" : "Tile locked until flood test passes")
                        .font(Theme.caption(11.5))
                        .foregroundColor(store.gate(zone).tileReady ? Theme.ok : Theme.textSecond)
                    Spacer()
                    Image(systemName: "chevron.right").font(.system(size: 12, weight: .bold)).foregroundColor(Theme.textMuted)
                }
            }
        }
    }

    private func miniStat(icon: String, value: String, tint: Color) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon).font(.system(size: 10, weight: .bold)).foregroundColor(tint)
            Text(value).font(Theme.caption(11.5)).foregroundColor(Theme.textSecond)
        }
        .padding(.horizontal, 8).padding(.vertical, 5)
        .background(Capsule().fill(Theme.bgSoft))
    }
}
