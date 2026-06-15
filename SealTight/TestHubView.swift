//
//  TestHubView.swift
//  SealTight
//
//  Test tab — flood-test status across all zones and the tile-ready lock.
//

import SwiftUI

struct TestHubView: View {
    @EnvironmentObject var store: AppStore

    var body: some View {
        NavigationView {
            ZStack {
                SealBackground()
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: Theme.Space.m) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Flood Tests").font(Theme.title(28)).foregroundColor(Theme.text)
                            Text("No tile goes down until the water holds.").font(Theme.caption(13)).foregroundColor(Theme.hydroHi)
                        }
                        .padding(.top, Theme.Space.s)

                        if store.data.zones.isEmpty {
                            Card { EmptyState(icon: "drop", title: "No zones", message: "Add a zone to run a flood test.") }
                        } else {
                            ForEach(store.data.zones) { zone in
                                zoneRow(zone)
                            }
                        }
                    }
                    .padding(.horizontal, Theme.Space.m)
                    .padding(.bottom, 90)
                }
            }
            .navigationBarHidden(true)
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func zoneRow(_ zone: Zone) -> some View {
        let t = zone.floodTest
        let gate = store.gate(zone)
        return Card {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 10) {
                    Image(systemName: zone.type.icon).font(.system(size: 18)).foregroundColor(Theme.hydro)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(zone.name).font(Theme.heading(16)).foregroundColor(Theme.text)
                        Text(t.status == .inProgress
                             ? "Held \(Fmt.number(t.heldHours(), 1)) / \(Fmt.number(t.requiredHours, 0)) h"
                             : t.status.title)
                            .font(Theme.caption(12)).foregroundColor(Theme.textSecond)
                    }
                    Spacer()
                    StatusBadge(text: t.status.title, color: t.status.color,
                                systemImage: t.status == .passed ? "checkmark" : "drop.fill")
                }

                if t.status == .inProgress {
                    ProgressBar(value: min(1, t.heldHours() / max(1, t.requiredHours)),
                                tint: t.holdComplete() ? Theme.ok : Theme.testing)
                }

                HStack(spacing: 6) {
                    Image(systemName: gate.tileReady ? "lock.open.fill" : "lock.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(gate.tileReady ? Theme.ok : Theme.testing)
                    Text(gate.tileReady ? "Tile-ready unlocked" : "Tile-ready locked")
                        .font(Theme.caption(11.5)).foregroundColor(gate.tileReady ? Theme.ok : Theme.textSecond)
                    Spacer()
                }

                HStack(spacing: 10) {
                    NavigationLink(destination: FloodTestView(zoneID: zone.id)) {
                        hubButton("Flood Test", "drop.triangle.fill", Theme.testing)
                    }
                    .buttonStyle(PlainButtonStyle())
                    NavigationLink(destination: PreTileCheckView(zoneID: zone.id)) {
                        hubButton("Pre-Tile Check", "checklist", gate.tileReady ? Theme.ok : Theme.primary)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
        }
    }

    private func hubButton(_ title: String, _ icon: String, _ tint: Color) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon).font(.system(size: 12, weight: .bold))
            Text(title).font(Theme.caption(13))
        }
        .foregroundColor(tint)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.m).fill(tint.opacity(0.14)))
    }
}
