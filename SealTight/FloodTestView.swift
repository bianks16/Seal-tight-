//
//  FloodTestView.swift
//  SealTight
//
//  08 — Flood Test (the gate). Fill water, mark start level, start the hold.
//  The test passes only if the level holds for the required time. "Tile-ready"
//  is unlocked elsewhere only once this passes.
//

import SwiftUI

struct FloodTestView: View {
    @EnvironmentObject var store: AppStore
    let zoneID: UUID

    @State private var startLevel: Double = 30
    @State private var hours: Int = 24
    @State private var endLevel: Double = 30
    @State private var now = Date()
    @State private var timer: Timer?

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            if let zone = store.zone(zoneID) {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: Theme.Space.m) {
                        waterVisual(zone)
                        statusCard(zone)
                        switch zone.floodTest.status {
                        case .notStarted: setupCard(zone)
                        case .inProgress: progressCard(zone); completeCard(zone)
                        case .passed, .failed: resultCard(zone)
                        }
                        prerequisitesCard(zone)
                    }
                    .padding(.horizontal, Theme.Space.m)
                    .padding(.vertical, Theme.Space.m)
                    .padding(.bottom, 60)
                }
            }
        }
        .navigationBarTitle("Flood Test", displayMode: .inline)
        .onAppear {
            now = Date()
            if let z = store.zone(zoneID) {
                hours = Int(z.floodTest.requiredHours)
                if let s = z.floodTest.startLevelMM { startLevel = s; endLevel = s }
            }
            let t = Timer.scheduledTimer(withTimeInterval: 20, repeats: true) { _ in now = Date() }
            RunLoop.main.add(t, forMode: .common)
            timer = t
        }
        .onDisappear { timer?.invalidate(); timer = nil }
    }

    private func waterVisual(_ zone: Zone) -> some View {
        Card {
            LayerCrossSection(layers: zone.layers, turnUp: zone.wallTurnUp,
                              showWater: zone.floodTest.status == .inProgress || zone.floodTest.status == .passed,
                              animateWater: zone.floodTest.status == .inProgress)
                .frame(height: 150)
                .background(RoundedRectangle(cornerRadius: Theme.Radius.m).fill(Theme.bgDeep))
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.m))
        }
    }

    private func statusCard(_ zone: Zone) -> some View {
        let t = zone.floodTest
        return HStack(spacing: 12) {
            Image(systemName: "drop.triangle.fill").font(.system(size: 22)).foregroundColor(t.status.color)
            VStack(alignment: .leading, spacing: 2) {
                Text("Flood test: \(t.status.title)").font(Theme.heading(15)).foregroundColor(Theme.text)
                Text(gateSubtitle(zone)).font(Theme.caption(12)).foregroundColor(Theme.textSecond)
            }
            Spacer()
        }
        .padding(Theme.Space.m)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.l).fill(t.status.color.opacity(0.12)))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.l).stroke(t.status.color.opacity(0.4), lineWidth: 1))
    }

    private func gateSubtitle(_ zone: Zone) -> String {
        store.gate(zone).tileReady ? "Tile-ready is unlocked." : "Tile-ready stays locked until this passes."
    }

    // MARK: - Setup

    private func setupCard(_ zone: Zone) -> some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Start the Test", systemImage: "play.circle.fill", accent: Theme.testing)
                Text("Block the drain, fill water over the floor, then record the level and start the hold timer.")
                    .font(Theme.caption(12.5)).foregroundColor(Theme.textSecond)
                NumberField(title: "Start water level", unit: "mm", value: $startLevel, systemImage: "ruler")
                StepperRow(title: "Hold time", systemImage: "clock.fill", value: $hours, range: 1...72, accent: Theme.testing)
                PrimaryButton(title: "Start Flood Test", systemImage: "drop.fill", gradient: Theme.hydroGradient) {
                    store.startFloodTest(zoneID: zoneID, startLevel: startLevel, hours: Double(hours))
                    endLevel = startLevel
                    now = Date()
                }
            }
        }
    }

    // MARK: - In progress

    private func progressCard(_ zone: Zone) -> some View {
        let t = zone.floodTest
        let held = t.heldHours(now: now)
        let progress = min(1, held / max(1, t.requiredHours))
        return Card {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Hold in Progress", systemImage: "hourglass", accent: Theme.testing)
                ProgressBar(value: progress, tint: t.holdComplete(now: now) ? Theme.ok : Theme.testing)
                HStack {
                    statBlock("\(Fmt.number(held, 1)) h", "Held")
                    Spacer()
                    statBlock("\(Fmt.number(t.requiredHours, 0)) h", "Required")
                    Spacer()
                    if let due = t.dueDate {
                        statBlock(t.holdComplete(now: now) ? "Done" : Fmt.relative(to: due, now: now), "Due")
                    }
                }
                if let s = t.startLevelMM {
                    Text("Start level: \(Fmt.mm(s)). Read the same point at the end — a drop means a leak.")
                        .font(Theme.caption(11.5)).foregroundColor(Theme.textMuted)
                }
            }
        }
    }

    private func completeCard(_ zone: Zone) -> some View {
        let t = zone.floodTest
        let holdOK = t.holdComplete(now: now)
        return Card {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Record Result", systemImage: "checkmark.circle.fill", accent: Theme.ok)
                NumberField(title: "End water level", unit: "mm", value: $endLevel, systemImage: "ruler")

                let levelHeld = (t.startLevelMM ?? endLevel) - endLevel <= FloodTestGate.levelToleranceMM
                let wouldPass = levelHeld && holdOK
                HStack(spacing: 8) {
                    Image(systemName: wouldPass ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                        .foregroundColor(wouldPass ? Theme.ok : Theme.warm)
                    Text(passHint(holdOK: holdOK, levelHeld: levelHeld))
                        .font(Theme.caption(12)).foregroundColor(Theme.textSecond)
                    Spacer()
                }

                PrimaryButton(title: "Mark Passed", systemImage: "checkmark",
                              enabled: wouldPass, gradient: Theme.hydroGradient) {
                    store.completeFloodTest(zoneID: zoneID, endLevel: endLevel, passed: true)
                    Haptic.success(); now = Date()
                }
                DangerButton(title: "Mark Failed (leak)", systemImage: "xmark.octagon.fill") {
                    store.completeFloodTest(zoneID: zoneID, endLevel: endLevel, passed: false)
                    addLeakFromFail(zone)
                }
            }
        }
    }

    private func passHint(holdOK: Bool, levelHeld: Bool) -> String {
        if !holdOK { return "Hold time not reached yet — keep the water in." }
        if !levelHeld { return "Level dropped beyond tolerance — that's a leak." }
        return "Level held for the full duration. Safe to pass."
    }

    // MARK: - Result

    private func resultCard(_ zone: Zone) -> some View {
        let t = zone.floodTest
        let passed = t.status == .passed
        return Card {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    Image(systemName: passed ? "checkmark.seal.fill" : "xmark.octagon.fill")
                        .font(.system(size: 26)).foregroundColor(passed ? Theme.ok : Theme.fail)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(passed ? "Flood Test Passed" : "Flood Test Failed")
                            .font(Theme.heading(17)).foregroundColor(passed ? Theme.ok : Theme.fail)
                        if let s = t.startLevelMM, let e = t.endLevelMM {
                            Text("Level \(Fmt.mm(s)) → \(Fmt.mm(e)) over \(Fmt.number(t.requiredHours, 0)) h")
                                .font(Theme.caption(12)).foregroundColor(Theme.textSecond)
                        }
                    }
                    Spacer()
                }
                if !t.note.isEmpty {
                    Text(t.note).font(Theme.caption(12.5)).foregroundColor(Theme.textMuted)
                }
                SecondaryButton(title: "Reset & Re-test", systemImage: "arrow.counterclockwise") {
                    store.resetFloodTest(zoneID: zoneID)
                    now = Date()
                }
            }
        }
    }

    private func prerequisitesCard(_ zone: Zone) -> some View {
        let g = store.gate(zone)
        return Card {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "Tile-Ready Gate", systemImage: "lock.fill")
                gateLine("All layers dried", g.layersDried)
                gateLine("Corners & junctions banded", g.cornersBanded)
                gateLine("Penetrations collared", g.penetrationsCollared)
                gateLine("Fall to drain checked", g.slopeChecked)
                gateLine("Wall turn-up ≥ minimum", g.turnUpOK)
                gateLine("Flood test passed", g.floodPassed)
            }
        }
    }

    private func gateLine(_ title: String, _ ok: Bool) -> some View {
        HStack(spacing: 8) {
            Image(systemName: ok ? "checkmark.circle.fill" : "circle")
                .font(.system(size: 16)).foregroundColor(ok ? Theme.ok : Theme.textMuted)
            Text(title).font(Theme.body(14)).foregroundColor(ok ? Theme.text : Theme.textSecond)
            Spacer()
        }
    }

    private func statBlock(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(Theme.numeric(16)).foregroundColor(Theme.text)
            Text(label).font(Theme.caption(10.5)).foregroundColor(Theme.textMuted)
        }
    }

    private func addLeakFromFail(_ zone: Zone) {
        store.addLeak(zoneID: zoneID, LeakNote(location: "Flood test", relatedNode: "Unknown",
                                               action: "Locate drop and reseal before retesting"))
        Haptic.error()
        now = Date()
    }
}
