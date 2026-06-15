//
//  SampleData.swift
//  SealTight
//
//  Seed data so the board is meaningful on first launch.
//

import Foundation

enum SampleData {

    static func make() -> AppData {
        var data = AppData()
        data.settings = Settings()

        // Zone 1 — Master bathroom, mid-progress, flood test running.
        var bath = Zone(name: "Master Bathroom", type: .bathroom, membrane: .liquid,
                        floorArea: 6.2, perimeter: 10.0, wallTurnUp: 200)
        bath.coats = 2
        bath.corners = [
            CornerItem(kind: .internalCorner, label: "NE internal", banded: true),
            CornerItem(kind: .internalCorner, label: "NW internal", banded: true),
            CornerItem(kind: .internalCorner, label: "SE internal", banded: false),
            CornerItem(kind: .floorWallJunction, label: "Perimeter junction", banded: true)
        ]
        bath.penetrations = [
            Penetration(type: .floorDrain, label: "Shower drain", collarInstalled: true),
            Penetration(type: .pipe, label: "WC supply", collarInstalled: false)
        ]
        bath.slope = SlopeInfo(hasFallToDrain: true, fallPercent: 1.5, checked: true)
        // mark primer + band + first coat applied & dried
        applyAndDry(&bath, upTo: 2, hoursAgo: 30)
        bath.floodTest = FloodTest(status: .inProgress,
                                   startedAt: Date().addingTimeInterval(-3 * 3600),
                                   requiredHours: 24, startLevelMM: 30, endLevelMM: nil,
                                   passed: false, note: "Filled to 30 mm over drain")

        // Zone 2 — Walk-in shower, just started.
        var shower = Zone(name: "Walk-in Shower", type: .shower, membrane: .cementitious,
                          floorArea: 2.4, perimeter: 6.2, wallTurnUp: 2000)
        shower.coats = 3
        shower.corners = [
            CornerItem(kind: .internalCorner, label: "Back-left", banded: false),
            CornerItem(kind: .internalCorner, label: "Back-right", banded: false),
            CornerItem(kind: .floorWallJunction, label: "Tray junction", banded: false)
        ]
        shower.penetrations = [
            Penetration(type: .floorDrain, label: "Linear drain", collarInstalled: false),
            Penetration(type: .pipe, label: "Mixer outlet", collarInstalled: false)
        ]

        // Zone 3 — Balcony, fully done & tile-ready (flood test passed).
        var balcony = Zone(name: "Rear Balcony", type: .balcony, membrane: .sheet,
                           floorArea: 8.0, perimeter: 12.0, wallTurnUp: 200)
        balcony.coats = 1
        balcony.corners = [
            CornerItem(kind: .floorWallJunction, label: "Wall junction", banded: true),
            CornerItem(kind: .externalCorner, label: "Threshold", banded: true)
        ]
        balcony.penetrations = [
            Penetration(type: .floorDrain, label: "Scupper drain", collarInstalled: true, sealed: true)
        ]
        balcony.slope = SlopeInfo(hasFallToDrain: true, fallPercent: 2.0, checked: true)
        applyAndDry(&balcony, upTo: balcony.layers.count, hoursAgo: 80)
        balcony.floodTest = FloodTest(status: .passed,
                                      startedAt: Date().addingTimeInterval(-30 * 3600),
                                      requiredHours: 24, startLevelMM: 40, endLevelMM: 40,
                                      passed: true, note: "Held 30 h, no drop, no leak below")

        data.zones = [bath, shower, balcony]

        data.history = [
            HistoryEvent(kind: .tileReady, text: "Rear Balcony marked tile-ready",
                         date: Date().addingTimeInterval(-1 * 3600)),
            HistoryEvent(kind: .flooded, text: "Master Bathroom flood test started",
                         date: Date().addingTimeInterval(-3 * 3600)),
            HistoryEvent(kind: .layered, text: "Walk-in Shower added", date: Date().addingTimeInterval(-26 * 3600)),
            HistoryEvent(kind: .added, text: "Master Bathroom added", date: Date().addingTimeInterval(-72 * 3600))
        ]

        if let due = bath.floodTest.dueDate {
            data.reminders = [
                Reminder(kind: .floodTestComplete, title: "Read flood test level — Master Bathroom",
                         date: due, zoneName: bath.name),
                Reminder(kind: .doNotTile, title: "Don't tile Walk-in Shower until tested",
                         date: Date().addingTimeInterval(48 * 3600), zoneName: shower.name)
            ]
        }
        return data
    }

    /// Marks the first `upTo` layers applied & dried (started `hoursAgo` ago).
    private static func applyAndDry(_ zone: inout Zone, upTo: Int, hoursAgo: Double) {
        let ordered = zone.layers.sorted { $0.order < $1.order }
        var t = Date().addingTimeInterval(-hoursAgo * 3600)
        for layer in ordered.prefix(upTo) {
            if let idx = zone.layers.firstIndex(where: { $0.id == layer.id }) {
                zone.layers[idx].appliedAt = t
                zone.layers[idx].done = true
                t = t.addingTimeInterval(zone.layers[idx].dryHours * 3600 + 600)
            }
        }
    }
}
