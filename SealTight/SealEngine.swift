//
//  SealEngine.swift
//  SealTight
//
//  Pure-function engines: coverage / material consumption, flood-test gate,
//  drying scheduler, cost, and the pre-tile checklist.
//

import Foundation

// MARK: - Coverage result

struct CoverageResult {
    var floorArea: Double
    var wallArea: Double
    var totalArea: Double
    // liquid / cementitious
    var membraneKg: Double
    var primerKg: Double
    // sheet
    var rolls: Int
    var effectiveArea: Double
    var overlapWastePct: Double
    // common
    var bandLengthM: Double
    var collars: Int
    var coats: Int
    var usesCoats: Bool
}

enum CoverageEngine {

    /// Resolve the preset that matches a zone's membrane (or first of that type / default).
    static func preset(for zone: Zone, settings: Settings) -> MembranePreset {
        settings.presets.first { $0.type == zone.membrane }
            ?? settings.presets.first
            ?? MembranePreset.defaults[0]
    }

    static func compute(for zone: Zone, settings: Settings) -> CoverageResult {
        let p = preset(for: zone, settings: settings)
        let floor = max(0, zone.floorArea)
        let wall = max(0, zone.perimeter) * (max(0, zone.wallTurnUp) / 1000.0)
        let total = floor + wall
        let coats = max(1, zone.coats)

        // Liquid / cementitious consumption (10% application waste).
        let wasteFactor = 1.10
        let membraneKg = zone.membrane.usesCoats
            ? total * p.kgPerM2PerCoat * Double(coats) * wasteFactor
            : 0
        let primerKg = total * p.primerKgPerM2

        // Sheet membrane: overlaps add waste.
        let rollWidth = max(0.1, p.rollWidthM)
        let overlap = max(0, p.overlapMM) / 1000.0
        // Fraction of each strip lost to side + end laps relative to its width.
        let overlapWaste = overlap / rollWidth + 0.05   // +5% end laps
        let effective = total * (1 + overlapWaste)
        // A roll covers ~ rollWidth × 10 m by convention.
        let rollArea = rollWidth * 10.0
        let rolls = zone.membrane == .sheet ? Int((effective / rollArea).rounded(.up)) : 0

        // Corner band: floor-wall junction (~perimeter) + 0.6 m per corner + 0.5 m per penetration.
        let cornerAllowance = Double(zone.corners.count) * 0.6
        let penAllowance = Double(zone.penetrations.count) * 0.5
        let band = zone.perimeter + cornerAllowance + penAllowance

        return CoverageResult(
            floorArea: floor, wallArea: wall, totalArea: total,
            membraneKg: membraneKg, primerKg: primerKg,
            rolls: rolls, effectiveArea: effective, overlapWastePct: overlapWaste * 100,
            bandLengthM: band, collars: zone.penetrations.count,
            coats: coats, usesCoats: zone.membrane.usesCoats)
    }
}

// MARK: - Flood-test gate

struct GateState {
    var layersDried: Bool
    var cornersBanded: Bool
    var penetrationsCollared: Bool
    var slopeChecked: Bool
    var turnUpOK: Bool
    var floodPassed: Bool

    var tileReady: Bool {
        layersDried && cornersBanded && penetrationsCollared && slopeChecked && turnUpOK && floodPassed
    }
}

enum FloodTestGate {

    static let levelToleranceMM: Double = 3

    /// A flood test counts as passed only if it was marked passed, the water held
    /// (no level drop beyond tolerance) and the required hold time has elapsed.
    static func floodPassed(_ t: FloodTest, now: Date = Date()) -> Bool {
        guard t.status == .passed, t.passed else { return false }
        if let start = t.startLevelMM, let end = t.endLevelMM {
            if end < start - levelToleranceMM { return false }
        }
        return t.holdComplete(now: now)
    }

    static func gate(for zone: Zone, settings: Settings = Settings(), now: Date = Date()) -> GateState {
        let scheduler = SchedulerEngine.schedule(for: zone, settings: settings, now: now)
        let layersDried = scheduler.allComplete
        let banded = !zone.corners.isEmpty && zone.corners.allSatisfy { $0.banded }
        let collared = zone.penetrations.allSatisfy { $0.collarInstalled }
        let turnUpOK = zone.wallTurnUp >= zone.type.minTurnUp
        return GateState(
            layersDried: layersDried,
            cornersBanded: banded,
            penetrationsCollared: collared,
            slopeChecked: zone.slope.checked,
            turnUpOK: turnUpOK,
            floodPassed: floodPassed(zone.floodTest, now: now))
    }
}

// MARK: - Drying scheduler

struct LayerSchedule: Identifiable {
    var id: UUID
    var layer: Layer
    var unlocked: Bool      // previous layer dried, can be applied
    var drying: Bool        // applied but not yet dry
    var dry: Bool           // dried & done
    var readyAt: Date?      // when it will be dry
}

struct ScheduleResult {
    var rows: [LayerSchedule]
    var allComplete: Bool   // every layer applied and dried
    var nextReadyDate: Date?
}

enum SchedulerEngine {

    /// Cooler / damper conditions extend drying.
    static func dryFactor(temperatureC: Double, humidityPct: Double) -> Double {
        let tempFactor = max(0.6, 1.0 + (20 - temperatureC) * 0.04)   // colder => longer
        let humFactor  = max(0.8, 1.0 + (humidityPct - 50) * 0.006)   // damper => longer
        return tempFactor * humFactor
    }

    static func adjustedHours(_ layer: Layer, settings: Settings) -> Double {
        layer.dryHours * dryFactor(temperatureC: settings.temperatureC, humidityPct: settings.humidityPct)
    }

    static func schedule(for zone: Zone, settings: Settings = Settings(), now: Date = Date()) -> ScheduleResult {
        let ordered = zone.layers.sorted { $0.order < $1.order }
        var rows: [LayerSchedule] = []
        var prevDry = true
        var allComplete = true
        var nextReady: Date?

        for layer in ordered {
            let adj = adjustedHours(layer, settings: settings)
            var dry = false
            var drying = false
            var readyAt: Date?

            if let applied = layer.appliedAt {
                readyAt = applied.addingTimeInterval(adj * 3600)
                if let r = readyAt, now >= r { dry = true } else { drying = true }
            }
            // A zero-dry-time layer (mesh) is dry as soon as it is applied.
            if layer.appliedAt != nil && adj == 0 { dry = true; drying = false }
            if layer.done { dry = true; drying = false }

            let unlocked = prevDry
            rows.append(LayerSchedule(id: layer.id, layer: layer,
                                      unlocked: unlocked, drying: drying, dry: dry, readyAt: readyAt))

            if drying, let r = readyAt, (nextReady == nil || r < nextReady!) { nextReady = r }
            if !dry { allComplete = false }
            prevDry = dry
        }
        return ScheduleResult(rows: rows, allComplete: allComplete && !ordered.isEmpty, nextReadyDate: nextReady)
    }
}

// MARK: - Cost

struct CostBreakdown: Identifiable {
    var id = UUID()
    var label: String
    var amount: Double
}

struct CostResult {
    var lines: [CostBreakdown]
    var total: Double
}

enum CostEngine {

    static func compute(for zone: Zone, settings: Settings) -> CostResult {
        let p = CoverageEngine.preset(for: zone, settings: settings)
        let cov = CoverageEngine.compute(for: zone, settings: settings)
        var lines: [CostBreakdown] = []

        if cov.primerKg > 0 {
            lines.append(.init(label: "Primer", amount: cov.primerKg * p.pricePrimerPerKg))
        }
        if zone.membrane == .sheet {
            lines.append(.init(label: "Sheet membrane", amount: cov.effectiveArea * p.priceMembranePerKg))
        } else {
            lines.append(.init(label: "Membrane / coating", amount: cov.membraneKg * p.priceMembranePerKg))
        }
        lines.append(.init(label: "Corner band / tape", amount: cov.bandLengthM * p.priceTapePerM))
        if cov.collars > 0 {
            lines.append(.init(label: "Collars / cuffs", amount: Double(cov.collars) * p.priceCollarEach))
        }
        lines.append(.init(label: "Protective screed", amount: cov.totalArea * p.priceScreedPerM2))
        lines.append(.init(label: "Labour", amount: cov.totalArea * p.priceLabourPerM2))

        let total = lines.reduce(0) { $0 + $1.amount }
        return CostResult(lines: lines, total: total)
    }
}

// MARK: - Pre-tile checklist

struct CheckItem: Identifiable {
    var id = UUID()
    var title: String
    var detail: String
    var passed: Bool
}

enum PreTileChecklist {

    static func items(for zone: Zone, settings: Settings, now: Date = Date()) -> [CheckItem] {
        let g = FloodTestGate.gate(for: zone, settings: settings, now: now)
        let cornerCount = zone.corners.count
        let bandedCount = zone.corners.filter { $0.banded }.count
        let collaredCount = zone.penetrations.filter { $0.collarInstalled }.count

        return [
            CheckItem(title: "Wall turn-up height",
                      detail: "Need ≥ \(Fmt.mm(zone.type.minTurnUp)) · have \(Fmt.mm(zone.wallTurnUp))",
                      passed: g.turnUpOK),
            CheckItem(title: "Corners & junctions banded",
                      detail: "\(bandedCount)/\(cornerCount) reinforced",
                      passed: g.cornersBanded),
            CheckItem(title: "Penetrations collared",
                      detail: "\(collaredCount)/\(zone.penetrations.count) sealed with cuffs",
                      passed: g.penetrationsCollared),
            CheckItem(title: "All layers dried",
                      detail: "Every coat & screed cured",
                      passed: g.layersDried),
            CheckItem(title: "Fall to drain checked",
                      detail: zone.slope.checked ? "Slope \(Fmt.percent(zone.slope.fallPercent))" : "Not verified",
                      passed: g.slopeChecked),
            CheckItem(title: "Flood test passed",
                      detail: zone.floodTest.status.title,
                      passed: g.floodPassed)
        ]
    }
}
