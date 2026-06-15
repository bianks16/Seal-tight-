//
//  LayersHubView.swift
//  SealTight
//
//  Layers tab — every zone's cake at a glance with quick access to the Layer
//  Stack builder and the drying Scheduler.
//

import SwiftUI

struct LayersHubView: View {
    @EnvironmentObject var store: AppStore

    var body: some View {
        NavigationView {
            ZStack {
                SealBackground()
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: Theme.Space.m) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Layer Stacks").font(Theme.title(28)).foregroundColor(Theme.text)
                            Text("Build the cake, watch it cure.").font(Theme.caption(13)).foregroundColor(Theme.hydroHi)
                        }
                        .padding(.top, Theme.Space.s)

                        if store.data.zones.isEmpty {
                            Card { EmptyState(icon: "square.stack.3d.up", title: "No zones", message: "Add a zone from the Board to start layering.") }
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
        let sched = store.schedule(zone)
        let dried = sched.rows.filter { $0.dry }.count
        return Card {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 10) {
                    Image(systemName: zone.type.icon).font(.system(size: 18)).foregroundColor(Theme.hydro)
                    Text(zone.name).font(Theme.heading(16)).foregroundColor(Theme.text)
                    Spacer()
                    Text("\(dried)/\(sched.rows.count) dry").font(Theme.caption(12)).foregroundColor(Theme.textSecond)
                }
                LayerCrossSection(layers: zone.layers, turnUp: zone.wallTurnUp)
                    .frame(height: 84)
                    .background(RoundedRectangle(cornerRadius: Theme.Radius.m).fill(Theme.bgDeep))
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.m))
                if let next = sched.nextReadyDate {
                    HStack(spacing: 6) {
                        Image(systemName: "hourglass").font(.system(size: 11)).foregroundColor(Theme.testing)
                        Text("Next coat ready \(Fmt.relative(to: next))").font(Theme.caption(11.5)).foregroundColor(Theme.testing)
                    }
                }
                HStack(spacing: 10) {
                    NavigationLink(destination: LayerStackView(zoneID: zone.id)) {
                        hubButton("Layer Stack", "square.stack.3d.up.fill", Theme.hydro)
                    }
                    .buttonStyle(PlainButtonStyle())
                    NavigationLink(destination: LayerSchedulerView(zoneID: zone.id)) {
                        hubButton("Scheduler", "timer", Theme.warm)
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
