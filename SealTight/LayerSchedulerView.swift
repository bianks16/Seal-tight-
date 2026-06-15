//
//  LayerSchedulerView.swift
//  SealTight
//
//  07 — Layer Scheduler. Drying timers; the next coat / screed stays locked
//  until the previous layer has cured (dry time scales with temp & humidity).
//

import SwiftUI

struct LayerSchedulerView: View {
    @EnvironmentObject var store: AppStore
    let zoneID: UUID

    @State private var now = Date()
    @State private var timer: Timer?

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            if let zone = store.zone(zoneID) {
                let result = SchedulerEngine.schedule(for: zone, settings: store.settings, now: now)
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: Theme.Space.m) {
                        conditionsCard
                        SectionHeader(title: "Drying Sequence", systemImage: "timer")
                        ForEach(Array(result.rows.enumerated()), id: \.element.id) { _, row in
                            scheduleRow(zone: zone, row: row)
                        }
                        if result.allComplete {
                            HStack(spacing: 8) {
                                Image(systemName: "checkmark.seal.fill").foregroundColor(Theme.ok)
                                Text("All layers cured — ready for the flood test.")
                                    .font(Theme.body(14)).foregroundColor(Theme.ok)
                            }
                            .padding(.top, 4)
                        }
                    }
                    .padding(.horizontal, Theme.Space.m)
                    .padding(.vertical, Theme.Space.m)
                    .padding(.bottom, 60)
                }
            }
        }
        .navigationBarTitle("Layer Scheduler", displayMode: .inline)
        .onAppear {
            now = Date()
            let t = Timer.scheduledTimer(withTimeInterval: 20, repeats: true) { _ in now = Date() }
            RunLoop.main.add(t, forMode: .common)
            timer = t
        }
        .onDisappear { timer?.invalidate(); timer = nil }
    }

    private var conditionsCard: some View {
        let factor = SchedulerEngine.dryFactor(temperatureC: store.settings.temperatureC,
                                               humidityPct: store.settings.humidityPct)
        return Card {
            HStack(spacing: 12) {
                Image(systemName: "thermometer.medium").font(.system(size: 20)).foregroundColor(Theme.warm)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Cure conditions").font(Theme.heading(15)).foregroundColor(Theme.text)
                    Text("\(Fmt.number(store.settings.temperatureC, 0))°C · \(Fmt.number(store.settings.humidityPct, 0))% RH · ×\(Fmt.number(factor, 2)) dry time")
                        .font(Theme.caption(12)).foregroundColor(Theme.textSecond)
                }
                Spacer()
            }
        }
    }

    private func scheduleRow(zone: Zone, row: LayerSchedule) -> some View {
        let state = row
        let statusColor: Color = state.dry ? Theme.ok : (state.drying ? Theme.testing : (state.unlocked ? Theme.primary : Theme.textMuted))
        let statusText: String = state.dry ? "Dry" : (state.drying ? "Drying" : (state.unlocked ? "Ready to apply" : "Locked"))

        return Card(padding: 12) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 10) {
                    RoundedRectangle(cornerRadius: 6).fill(state.layer.kind.color).frame(width: 12, height: 34)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(state.layer.kind.title).font(Theme.heading(15)).foregroundColor(Theme.text)
                        if let ready = state.readyAt, state.drying {
                            Text("Dry \(Fmt.relative(to: ready, now: now)) · \(Fmt.dateTime(ready))")
                                .font(Theme.caption(11.5)).foregroundColor(Theme.testing)
                        } else if state.dry {
                            Text("Cured").font(Theme.caption(11.5)).foregroundColor(Theme.ok)
                        } else {
                            Text("Est. dry \(Fmt.hours(SchedulerEngine.adjustedHours(state.layer, settings: store.settings)))")
                                .font(Theme.caption(11.5)).foregroundColor(Theme.textMuted)
                        }
                    }
                    Spacer()
                    StatusBadge(text: statusText, color: statusColor,
                                systemImage: state.dry ? "checkmark" : (state.drying ? "hourglass" : (state.unlocked ? "play.fill" : "lock.fill")))
                }

                if state.drying, let ready = state.readyAt {
                    ProgressBar(value: dryProgress(state.layer, ready: ready), tint: Theme.testing)
                }

                HStack(spacing: 10) {
                    if state.unlocked && state.layer.appliedAt == nil {
                        actionButton("Apply Now", "paintbrush.fill", Theme.primary) {
                            store.applyLayer(zoneID: zoneID, layerID: state.layer.id); now = Date()
                        }
                    }
                    if state.drying {
                        actionButton("Mark Dried", "wind", Theme.ok) {
                            store.markLayerDried(zoneID: zoneID, layerID: state.layer.id); now = Date()
                        }
                    }
                }
            }
        }
        .opacity(state.unlocked || state.dry || state.drying ? 1 : 0.5)
    }

    private func dryProgress(_ layer: Layer, ready: Date) -> Double {
        guard let applied = layer.appliedAt else { return 0 }
        let total = ready.timeIntervalSince(applied)
        guard total > 0 else { return 1 }
        return max(0, min(1, now.timeIntervalSince(applied) / total))
    }

    private func actionButton(_ title: String, _ icon: String, _ tint: Color, _ action: @escaping () -> Void) -> some View {
        Button(action: { Haptic.tap(); action() }) {
            HStack(spacing: 6) {
                Image(systemName: icon).font(.system(size: 12, weight: .bold))
                Text(title).font(Theme.caption(13))
            }
            .foregroundColor(tint)
            .padding(.horizontal, 14).padding(.vertical, 9)
            .background(Capsule().fill(tint.opacity(0.16)))
        }
        .buttonStyle(PlainButtonStyle())
    }
}
