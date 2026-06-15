//
//  AppStore.swift
//  SealTight
//
//  Single source of truth + ViewModel. Owns AppData, persists on mutation,
//  exposes CRUD and all derived results from the engines.
//

import SwiftUI

// MARK: - Derived zone status (for the board)

enum ZoneStatus: String {
    case draft, applying, drying, readyToTest, testing, tileReady, leak

    var title: String {
        switch self {
        case .draft:       return "Draft"
        case .applying:    return "Applying"
        case .drying:      return "Drying"
        case .readyToTest: return "Ready to Test"
        case .testing:     return "Test Running"
        case .tileReady:   return "Tile-Ready"
        case .leak:        return "Leak Reported"
        }
    }

    var color: Color {
        switch self {
        case .draft:       return Theme.textMuted
        case .applying:    return Theme.working
        case .drying:      return Theme.hydro
        case .readyToTest: return Theme.testing
        case .testing:     return Theme.testing
        case .tileReady:   return Theme.ok
        case .leak:        return Theme.fail
        }
    }

    var icon: String {
        switch self {
        case .draft:       return "square.dashed"
        case .applying:    return "paintbrush.fill"
        case .drying:      return "wind"
        case .readyToTest: return "drop"
        case .testing:     return "drop.fill"
        case .tileReady:   return "checkmark.seal.fill"
        case .leak:        return "exclamationmark.triangle.fill"
        }
    }
}

final class AppStore: ObservableObject {
    @Published var data: AppData {
        didSet { persistence.save(data) }
    }

    private let persistence = PersistenceManager.shared

    init() {
        if let loaded = persistence.load() {
            self.data = loaded
        } else {
            self.data = SampleData.make()
        }
    }

    var settings: Settings { data.settings }

    // MARK: - Zone CRUD

    func addZone(_ zone: Zone) {
        data.zones.append(zone)
        log(.added, "\(zone.name) added")
    }

    func updateZone(_ zone: Zone) {
        guard let i = data.zones.firstIndex(where: { $0.id == zone.id }) else { return }
        data.zones[i] = zone
    }

    func deleteZone(_ zone: Zone) {
        // clean up photos
        zone.photos.forEach { PhotoStore.shared.delete($0.filename) }
        zone.penetrations.compactMap { $0.photo }.forEach { PhotoStore.shared.delete($0) }
        data.zones.removeAll { $0.id == zone.id }
        log(.removed, "\(zone.name) removed")
    }

    func zone(_ id: UUID) -> Zone? { data.zones.first { $0.id == id } }

    /// Binding into the live zone so child views edit the source directly.
    func binding(for id: UUID) -> Binding<Zone>? {
        guard let i = data.zones.firstIndex(where: { $0.id == id }) else { return nil }
        return Binding(
            get: { self.data.zones[i] },
            set: { self.data.zones[i] = $0 }
        )
    }

    // MARK: - Layer actions

    func applyLayer(zoneID: UUID, layerID: UUID) {
        guard let zi = data.zones.firstIndex(where: { $0.id == zoneID }),
              let li = data.zones[zi].layers.firstIndex(where: { $0.id == layerID }) else { return }
        data.zones[zi].layers[li].appliedAt = Date()
        data.zones[zi].layers[li].done = false
        log(.layered, "\(data.zones[zi].layers[li].kind.title) applied · \(data.zones[zi].name)")
        scheduleDryReminder(zoneIndex: zi, layerIndex: li)
        resyncReminders()
    }

    func markLayerDried(zoneID: UUID, layerID: UUID) {
        guard let zi = data.zones.firstIndex(where: { $0.id == zoneID }),
              let li = data.zones[zi].layers.firstIndex(where: { $0.id == layerID }) else { return }
        data.zones[zi].layers[li].done = true
        if data.zones[zi].layers[li].appliedAt == nil {
            data.zones[zi].layers[li].appliedAt = Date()
        }
        log(.dried, "\(data.zones[zi].layers[li].kind.title) dried · \(data.zones[zi].name)")
    }

    // MARK: - Flood test

    func startFloodTest(zoneID: UUID, startLevel: Double, hours: Double) {
        guard let zi = data.zones.firstIndex(where: { $0.id == zoneID }) else { return }
        data.zones[zi].floodTest.status = .inProgress
        data.zones[zi].floodTest.startedAt = Date()
        data.zones[zi].floodTest.startLevelMM = startLevel
        data.zones[zi].floodTest.requiredHours = hours
        data.zones[zi].floodTest.endLevelMM = nil
        data.zones[zi].floodTest.passed = false
        log(.flooded, "Flood test started · \(data.zones[zi].name)")

        // reminders to finish the test and not tile early
        if let due = data.zones[zi].floodTest.dueDate {
            let name = data.zones[zi].name
            addReminder(Reminder(kind: .floodTestComplete,
                                 title: "Read flood test level — \(name)",
                                 date: due, zoneName: name))
            addReminder(Reminder(kind: .doNotTile,
                                 title: "Don't tile \(name) until the test passes",
                                 date: due, zoneName: name))
        }
        resyncReminders()
    }

    func completeFloodTest(zoneID: UUID, endLevel: Double, passed: Bool) {
        guard let zi = data.zones.firstIndex(where: { $0.id == zoneID }) else { return }
        data.zones[zi].floodTest.endLevelMM = endLevel
        data.zones[zi].floodTest.passed = passed
        data.zones[zi].floodTest.status = passed ? .passed : .failed
        if passed {
            log(.flooded, "Flood test passed · \(data.zones[zi].name)")
        } else {
            log(.leak, "Flood test failed · \(data.zones[zi].name)")
        }
    }

    func resetFloodTest(zoneID: UUID) {
        guard let zi = data.zones.firstIndex(where: { $0.id == zoneID }) else { return }
        data.zones[zi].floodTest = FloodTest(requiredHours: data.zones[zi].floodTest.requiredHours)
    }

    // MARK: - Leak notes

    func addLeak(zoneID: UUID, _ note: LeakNote) {
        guard let zi = data.zones.firstIndex(where: { $0.id == zoneID }) else { return }
        data.zones[zi].leaks.append(note)
        log(.leak, "Leak logged · \(data.zones[zi].name)")
    }

    // MARK: - Photos

    func addPhoto(zoneID: UUID, _ photo: PhotoRef) {
        guard let zi = data.zones.firstIndex(where: { $0.id == zoneID }) else { return }
        data.zones[zi].photos.append(photo)
    }

    func removePhoto(zoneID: UUID, photoID: UUID) {
        guard let zi = data.zones.firstIndex(where: { $0.id == zoneID }) else { return }
        if let p = data.zones[zi].photos.first(where: { $0.id == photoID }) {
            PhotoStore.shared.delete(p.filename)
        }
        data.zones[zi].photos.removeAll { $0.id == photoID }
    }

    // MARK: - Derived results

    func coverage(_ zone: Zone) -> CoverageResult { CoverageEngine.compute(for: zone, settings: settings) }
    func gate(_ zone: Zone) -> GateState { FloodTestGate.gate(for: zone, settings: settings) }
    func schedule(_ zone: Zone) -> ScheduleResult { SchedulerEngine.schedule(for: zone, settings: settings) }
    func cost(_ zone: Zone) -> CostResult { CostEngine.compute(for: zone, settings: settings) }
    func checklist(_ zone: Zone) -> [CheckItem] { PreTileChecklist.items(for: zone, settings: settings) }

    func status(_ zone: Zone) -> ZoneStatus {
        if zone.leaks.contains(where: { !$0.resolved }) { return .leak }
        let g = gate(zone)
        if g.tileReady { return .tileReady }
        switch zone.floodTest.status {
        case .inProgress: return .testing
        case .failed:     return .leak
        case .passed:     return g.tileReady ? .tileReady : .readyToTest
        case .notStarted: break
        }
        let sched = schedule(zone)
        let anyApplied = zone.layers.contains { $0.appliedAt != nil }
        if !anyApplied { return .draft }
        if sched.allComplete { return .readyToTest }
        if sched.rows.contains(where: { $0.drying }) { return .drying }
        return .applying
    }

    // MARK: - Board summary

    struct BoardSummary {
        var totalArea: Double
        var zoneCount: Int
        var totalCoats: Int
        var nodesToReinforce: Int
        var tileReady: Int
    }

    func summary() -> BoardSummary {
        var area = 0.0, coats = 0, nodes = 0, ready = 0
        for z in data.zones {
            let cov = coverage(z)
            area += cov.totalArea
            coats += z.membrane.usesCoats ? z.coats : 1
            nodes += z.corners.filter { !$0.banded }.count + z.penetrations.filter { !$0.collarInstalled }.count
            if gate(z).tileReady { ready += 1 }
        }
        return BoardSummary(totalArea: area, zoneCount: data.zones.count,
                            totalCoats: coats, nodesToReinforce: nodes, tileReady: ready)
    }

    // MARK: - Reminders

    func addReminder(_ reminder: Reminder) {
        data.reminders.append(reminder)
    }

    func toggleReminder(_ reminder: Reminder) {
        guard let i = data.reminders.firstIndex(where: { $0.id == reminder.id }) else { return }
        data.reminders[i].enabled.toggle()
        resyncReminders()
    }

    func deleteReminder(_ reminder: Reminder) {
        NotificationManager.shared.cancel(reminder)
        data.reminders.removeAll { $0.id == reminder.id }
    }

    func resyncReminders() {
        // prune past reminders
        data.reminders.removeAll { $0.date < Date().addingTimeInterval(-3600) }
        NotificationManager.shared.sync(data.reminders)
    }

    private func scheduleDryReminder(zoneIndex zi: Int, layerIndex li: Int) {
        let layer = data.zones[zi].layers[li]
        let adj = SchedulerEngine.adjustedHours(layer, settings: settings)
        guard adj > 0 else { return }
        let due = Date().addingTimeInterval(adj * 3600)
        let name = data.zones[zi].name
        addReminder(Reminder(kind: .layerDried,
                             title: "\(layer.kind.title) dry — apply next coat in \(name)",
                             date: due, zoneName: name))
    }

    // MARK: - Settings

    func updateSettings(_ s: Settings) { data.settings = s }

    func updatePreset(_ preset: MembranePreset) {
        if let i = data.settings.presets.firstIndex(where: { $0.id == preset.id }) {
            data.settings.presets[i] = preset
        }
    }

    // MARK: - History & lifecycle

    func log(_ kind: HistoryKind, _ text: String) {
        data.history.insert(HistoryEvent(kind: kind, text: text), at: 0)
        if data.history.count > 200 { data.history.removeLast(data.history.count - 200) }
    }

    func clearHistory() { data.history.removeAll() }

    func flush() { persistence.flush(data) }

    func exportJSON() -> Data? { persistence.exportData(data) }

    func loadSampleData() {
        data = SampleData.make()
        resyncReminders()
    }

    func wipeAll() {
        data.zones.forEach { z in
            z.photos.forEach { PhotoStore.shared.delete($0.filename) }
        }
        NotificationManager.shared.cancelAll()
        data = AppData(zones: [], settings: data.settings, history: [], reminders: [])
    }
}
