//
//  PreTileCheckView.swift
//  SealTight
//
//  13 — Pre-Tile Check. The gate checklist. "Mark Tile-Ready" stays disabled
//  until every check — including the flood test — passes.
//

import SwiftUI

struct PreTileCheckView: View {
    @EnvironmentObject var store: AppStore
    let zoneID: UUID
    @State private var confirmed = false

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            if let zone = store.zone(zoneID) {
                let items = store.checklist(zone)
                let gate = store.gate(zone)
                let passed = items.filter { $0.passed }.count
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: Theme.Space.m) {
                        Card {
                            VStack(alignment: .leading, spacing: 10) {
                                SectionHeader(title: "Readiness", systemImage: "checklist", accent: gate.tileReady ? Theme.ok : Theme.testing)
                                ProgressBar(value: Double(passed) / Double(max(items.count, 1)),
                                            tint: gate.tileReady ? Theme.ok : Theme.testing)
                                Text("\(passed)/\(items.count) checks passed")
                                    .font(Theme.caption(12.5)).foregroundColor(Theme.textSecond)
                            }
                        }

                        ForEach(items) { item in
                            checkCard(item)
                        }

                        if gate.tileReady {
                            PrimaryButton(title: confirmed ? "Tile-Ready Confirmed" : "Mark Tile-Ready",
                                          systemImage: confirmed ? "checkmark.seal.fill" : "checkmark",
                                          gradient: Theme.hydroGradient) {
                                markReady(zone)
                            }
                            .padding(.top, 4)
                        } else {
                            HStack(spacing: 10) {
                                Image(systemName: "lock.fill").foregroundColor(Theme.testing)
                                Text("Tile-ready is locked. Clear every check above to unlock.")
                                    .font(Theme.body(14)).foregroundColor(Theme.textSecond)
                                Spacer()
                            }
                            .padding(Theme.Space.m)
                            .background(RoundedRectangle(cornerRadius: Theme.Radius.l).fill(Theme.testing.opacity(0.12)))
                            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.l).stroke(Theme.testing.opacity(0.4), lineWidth: 1))
                            .padding(.top, 4)
                        }

                        if confirmed {
                            HStack(spacing: 8) {
                                Image(systemName: "checkmark.seal.fill").foregroundColor(Theme.ok)
                                Text("Logged as tile-ready. Safe to lay tile.").font(Theme.caption(13)).foregroundColor(Theme.ok)
                            }
                        }
                    }
                    .padding(.horizontal, Theme.Space.m)
                    .padding(.vertical, Theme.Space.m)
                    .padding(.bottom, 60)
                }
            }
        }
        .navigationBarTitle("Pre-Tile Check", displayMode: .inline)
    }

    private func checkCard(_ item: CheckItem) -> some View {
        Card(padding: 14) {
            HStack(spacing: 12) {
                Image(systemName: item.passed ? "checkmark.circle.fill" : "xmark.circle.fill")
                    .font(.system(size: 22)).foregroundColor(item.passed ? Theme.ok : Theme.fail)
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.title).font(Theme.body(15)).foregroundColor(Theme.text)
                    Text(item.detail).font(Theme.caption(11.5)).foregroundColor(Theme.textMuted)
                }
                Spacer()
            }
        }
    }

    private func markReady(_ zone: Zone) {
        guard !confirmed else { return }
        store.log(.tileReady, "\(zone.name) marked tile-ready")
        // cancel any "don't tile" reminders for this zone
        let toRemove = store.data.reminders.filter { $0.kind == .doNotTile && $0.zoneName == zone.name }
        toRemove.forEach { store.deleteReminder($0) }
        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { confirmed = true }
        Haptic.success()
    }
}
