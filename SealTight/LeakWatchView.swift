//
//  LeakWatchView.swift
//  SealTight
//
//  14 — Leak Watch. Log leaks / doubts after handover: where it drips, which
//  node it relates to, and what to redo.
//

import SwiftUI

struct LeakWatchView: View {
    @EnvironmentObject var store: AppStore
    let zoneID: UUID
    @State private var showAdd = false
    @State private var location = ""
    @State private var node = ""
    @State private var action = ""

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            if let zone = store.zone(zoneID) {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: Theme.Space.m) {
                        if showAdd { addForm(zone) }

                        SecondaryButton(title: showAdd ? "Close" : "Log a Leak / Doubt",
                                        systemImage: showAdd ? "xmark" : "plus") {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { showAdd.toggle() }
                        }

                        SectionHeader(title: "Reports (\(zone.leaks.count))", systemImage: "exclamationmark.triangle.fill", accent: Theme.fail)
                        if zone.leaks.isEmpty {
                            Card { EmptyState(icon: "checkmark.shield", title: "No leaks logged", message: "Watch the area below for the first weeks after tiling.") }
                        } else {
                            ForEach(zone.leaks.sorted { $0.date > $1.date }) { leak in
                                leakCard(zone: zone, leak: leak)
                            }
                        }
                    }
                    .padding(.horizontal, Theme.Space.m)
                    .padding(.vertical, Theme.Space.m)
                    .padding(.bottom, 60)
                }
            }
        }
        .navigationBarTitle("Leak Watch", displayMode: .inline)
    }

    private func addForm(_ zone: Zone) -> some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "New Report", systemImage: "plus.circle.fill", accent: Theme.fail)
                TextFieldRow(title: "Where", placeholder: "e.g. ceiling below", text: $location, systemImage: "mappin")
                TextFieldRow(title: "Node", placeholder: "e.g. shower drain", text: $node, systemImage: "circle.grid.cross")
                TextFieldRow(title: "Redo", placeholder: "e.g. reseal cuff", text: $action, systemImage: "wrench.fill")
                PrimaryButton(title: "Add Report", systemImage: "checkmark",
                              enabled: !location.trimmingCharacters(in: .whitespaces).isEmpty,
                              gradient: Theme.riskGradient) {
                    store.addLeak(zoneID: zoneID, LeakNote(location: location, relatedNode: node, action: action))
                    location = ""; node = ""; action = ""
                    withAnimation { showAdd = false }
                    Haptic.success()
                }
            }
        }
    }

    private func leakCard(zone: Zone, leak: LeakNote) -> some View {
        Card {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 10) {
                    Image(systemName: leak.resolved ? "checkmark.circle.fill" : "drop.fill")
                        .font(.system(size: 18)).foregroundColor(leak.resolved ? Theme.ok : Theme.fail)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(leak.location).font(Theme.heading(15)).foregroundColor(Theme.text)
                        Text(Fmt.date(leak.date)).font(Theme.caption(11)).foregroundColor(Theme.textMuted)
                    }
                    Spacer()
                    StatusBadge(text: leak.resolved ? "Resolved" : "Open",
                                color: leak.resolved ? Theme.ok : Theme.fail)
                }
                if !leak.relatedNode.isEmpty {
                    detailLine("Node", leak.relatedNode, "circle.grid.cross.fill")
                }
                if !leak.action.isEmpty {
                    detailLine("Redo", leak.action, "wrench.fill")
                }
                HStack(spacing: 10) {
                    Button(action: { toggle(zone: zone, leak: leak) }) {
                        Text(leak.resolved ? "Reopen" : "Mark Resolved")
                            .font(Theme.caption(13)).foregroundColor(leak.resolved ? Theme.warm : Theme.ok)
                            .padding(.horizontal, 12).padding(.vertical, 7)
                            .background(Capsule().fill((leak.resolved ? Theme.warm : Theme.ok).opacity(0.16)))
                    }
                    .buttonStyle(PlainButtonStyle())
                    Spacer()
                    Button(action: { remove(zone: zone, leak: leak) }) {
                        Image(systemName: "trash").font(.system(size: 13, weight: .bold)).foregroundColor(Theme.fail)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
        }
    }

    private func detailLine(_ label: String, _ value: String, _ icon: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon).font(.system(size: 11)).foregroundColor(Theme.textMuted)
            Text(label).font(Theme.caption(12)).foregroundColor(Theme.textMuted)
            Text(value).font(Theme.caption(12.5)).foregroundColor(Theme.textSecond)
            Spacer()
        }
    }

    private func toggle(zone: Zone, leak: LeakNote) {
        var z = zone
        if let i = z.leaks.firstIndex(where: { $0.id == leak.id }) { z.leaks[i].resolved.toggle(); store.updateZone(z); Haptic.select() }
    }

    private func remove(zone: Zone, leak: LeakNote) {
        var z = zone
        z.leaks.removeAll { $0.id == leak.id }
        store.updateZone(z)
        Haptic.warning()
    }
}
