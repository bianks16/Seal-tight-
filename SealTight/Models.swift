//
//  Models.swift
//  SealTight
//
//  Domain model for the waterproofing planner. All value types, Codable.
//

import SwiftUI

// MARK: - Zone type

enum ZoneType: String, Codable, CaseIterable, Identifiable {
    case bathroom, shower, balcony, flatRoof, foundation
    var id: String { rawValue }

    var title: String {
        switch self {
        case .bathroom:   return "Bathroom"
        case .shower:     return "Shower"
        case .balcony:    return "Balcony"
        case .flatRoof:   return "Flat Roof"
        case .foundation: return "Foundation"
        }
    }

    var icon: String {
        switch self {
        case .bathroom:   return "bathtub.fill"
        case .shower:     return "shower.fill"
        case .balcony:    return "building.columns.fill"
        case .flatRoof:   return "house.fill"
        case .foundation: return "square.3.layers.3d.down.right.fill"
        }
    }

    /// Recommended minimum wall turn-up in millimetres for this zone.
    var minTurnUp: Double {
        switch self {
        case .bathroom:   return 150
        case .shower:     return 1800   // full splash zone
        case .balcony:    return 150
        case .flatRoof:   return 250     // up parapets
        case .foundation: return 300
        }
    }

    /// Sensible default turn-up the onboarding/add-zone prefill uses.
    var defaultTurnUp: Double {
        switch self {
        case .shower:     return 2000
        case .flatRoof:   return 300
        case .foundation: return 400
        default:          return 200
        }
    }

    var defaultDrains: Int { self == .flatRoof || self == .foundation ? 1 : 1 }

    var blurb: String {
        switch self {
        case .bathroom:   return "Wet floor + splash zones. Turn-up at least 150 mm up walls."
        case .shower:     return "Highest risk. Waterproof the full shower wall height."
        case .balcony:    return "Outdoor, freeze-thaw. Slope to drain and seal the threshold."
        case .flatRoof:   return "Ponding risk. Carry the membrane up every parapet & upstand."
        case .foundation: return "Below grade. Tank against hydrostatic pressure."
        }
    }
}

// MARK: - Membrane type

enum MembraneType: String, Codable, CaseIterable, Identifiable {
    case liquid, sheet, cementitious
    var id: String { rawValue }

    var title: String {
        switch self {
        case .liquid:       return "Liquid"
        case .sheet:        return "Sheet"
        case .cementitious: return "Cementitious"
        }
    }

    var subtitle: String {
        switch self {
        case .liquid:       return "Brush / roll coats"
        case .sheet:        return "Rolled membrane"
        case .cementitious: return "Slurry coats"
        }
    }

    var icon: String {
        switch self {
        case .liquid:       return "paintbrush.fill"
        case .sheet:        return "doc.plaintext.fill"
        case .cementitious: return "drop.triangle.fill"
        }
    }

    /// Liquid & cementitious are measured by coats; sheet by rolls + overlaps.
    var usesCoats: Bool { self != .sheet }
}

// MARK: - Layer (the cake)

enum LayerKind: String, Codable, CaseIterable, Identifiable {
    case primer, cornerBand, membraneCoat, reinforcementMesh, protectiveScreed
    var id: String { rawValue }

    var title: String {
        switch self {
        case .primer:            return "Primer"
        case .cornerBand:        return "Corner Band / Tape"
        case .membraneCoat:      return "Membrane Coat"
        case .reinforcementMesh: return "Reinforcement Mesh"
        case .protectiveScreed:  return "Protective Screed"
        }
    }

    var icon: String {
        switch self {
        case .primer:            return "paintbrush.pointed.fill"
        case .cornerBand:        return "ruler.fill"
        case .membraneCoat:      return "square.stack.3d.up.fill"
        case .reinforcementMesh: return "grid"
        case .protectiveScreed:  return "rectangle.fill"
        }
    }

    /// Cross-section colour for the layer renderer.
    var color: Color {
        switch self {
        case .primer:            return Theme.primaryHi
        case .cornerBand:        return Theme.risk
        case .membraneCoat:      return Theme.hydro
        case .reinforcementMesh: return Theme.hydroHi
        case .protectiveScreed:  return Theme.textMuted
        }
    }

    var defaultThicknessMM: Double {
        switch self {
        case .primer:            return 0.2
        case .cornerBand:        return 1.0
        case .membraneCoat:      return 1.0
        case .reinforcementMesh: return 0.5
        case .protectiveScreed:  return 40
        }
    }

    var defaultDryHours: Double {
        switch self {
        case .primer:            return 2
        case .cornerBand:        return 1
        case .membraneCoat:      return 6
        case .reinforcementMesh: return 0
        case .protectiveScreed:  return 48
        }
    }
}

struct Layer: Identifiable, Codable, Equatable {
    var id = UUID()
    var kind: LayerKind
    var order: Int
    var thicknessMM: Double
    var dryHours: Double
    var appliedAt: Date?
    var done: Bool = false

    init(kind: LayerKind, order: Int) {
        self.kind = kind
        self.order = order
        self.thicknessMM = kind.defaultThicknessMM
        self.dryHours = kind.defaultDryHours
    }
}

// MARK: - Penetration (leak hotspots)

enum PenetrationType: String, Codable, CaseIterable, Identifiable {
    case floorDrain, pipe, wallOutlet
    var id: String { rawValue }

    var title: String {
        switch self {
        case .floorDrain: return "Floor Drain"
        case .pipe:       return "Pipe"
        case .wallOutlet: return "Wall Outlet"
        }
    }

    var icon: String {
        switch self {
        case .floorDrain: return "drop.circle.fill"
        case .pipe:       return "pipe.and.drop.fill"
        case .wallOutlet: return "poweroutlet.type.b.fill"
        }
    }
}

struct Penetration: Identifiable, Codable, Equatable {
    var id = UUID()
    var type: PenetrationType
    var label: String
    var collarInstalled: Bool = false   // reinforcement collar / cuff
    var sealed: Bool = false            // final seal done
    var photo: String?                  // PhotoStore filename
    var note: String = ""
}

// MARK: - Corners & junctions

enum CornerKind: String, Codable, CaseIterable, Identifiable {
    case internalCorner, externalCorner, floorWallJunction
    var id: String { rawValue }

    var title: String {
        switch self {
        case .internalCorner:   return "Internal Corner"
        case .externalCorner:   return "External Corner"
        case .floorWallJunction: return "Floor–Wall Junction"
        }
    }

    var icon: String {
        switch self {
        case .internalCorner:   return "arrow.down.right.and.arrow.up.left"
        case .externalCorner:   return "arrow.up.left.and.arrow.down.right"
        case .floorWallJunction: return "square.bottomthird.inset.filled"
        }
    }
}

struct CornerItem: Identifiable, Codable, Equatable {
    var id = UUID()
    var kind: CornerKind
    var label: String
    var banded: Bool = false   // reinforced with waterproofing band
}

// MARK: - Flood test (the gate)

enum FloodTestStatus: String, Codable {
    case notStarted, inProgress, passed, failed

    var title: String {
        switch self {
        case .notStarted: return "Not Started"
        case .inProgress: return "In Progress"
        case .passed:     return "Passed"
        case .failed:     return "Failed"
        }
    }

    var color: Color {
        switch self {
        case .notStarted: return Theme.textMuted
        case .inProgress: return Theme.testing
        case .passed:     return Theme.ok
        case .failed:     return Theme.fail
        }
    }
}

struct FloodTest: Codable, Equatable {
    var status: FloodTestStatus = .notStarted
    var startedAt: Date?
    var requiredHours: Double = 24
    var startLevelMM: Double?
    var endLevelMM: Double?
    var passed: Bool = false
    var note: String = ""

    /// Hours of water held so far.
    func heldHours(now: Date = Date()) -> Double {
        guard let s = startedAt else { return 0 }
        return max(0, now.timeIntervalSince(s) / 3600.0)
    }

    /// Whether the required hold time has elapsed.
    func holdComplete(now: Date = Date()) -> Bool {
        heldHours(now: now) >= requiredHours
    }

    /// When the test is due to be read.
    var dueDate: Date? {
        guard let s = startedAt else { return nil }
        return s.addingTimeInterval(requiredHours * 3600)
    }
}

// MARK: - Slope / fall to drain

struct SlopeInfo: Codable, Equatable {
    var hasFallToDrain: Bool = false
    var fallPercent: Double = 1.5
    var checked: Bool = false
}

// MARK: - Photos

enum PhotoKind: String, Codable, CaseIterable, Identifiable {
    case layer, corner, penetration, before, after
    var id: String { rawValue }
    var title: String {
        switch self {
        case .layer:       return "Layer"
        case .corner:      return "Corner"
        case .penetration: return "Penetration"
        case .before:      return "Before"
        case .after:       return "After"
        }
    }
}

struct PhotoRef: Identifiable, Codable, Equatable {
    var id = UUID()
    var filename: String
    var caption: String = ""
    var kind: PhotoKind = .layer
    var date: Date = Date()
}

// MARK: - Leak watch

struct LeakNote: Identifiable, Codable, Equatable {
    var id = UUID()
    var date: Date = Date()
    var location: String
    var relatedNode: String = ""
    var action: String = ""
    var resolved: Bool = false
}

// MARK: - Zone

struct Zone: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var type: ZoneType
    var membrane: MembraneType
    var floorArea: Double        // m²
    var perimeter: Double        // m
    var wallTurnUp: Double       // mm
    var coats: Int = 2
    var layers: [Layer] = []
    var penetrations: [Penetration] = []
    var corners: [CornerItem] = []
    var floodTest = FloodTest()
    var slope = SlopeInfo()
    var photos: [PhotoRef] = []
    var leaks: [LeakNote] = []
    var createdAt: Date = Date()

    init(name: String, type: ZoneType, membrane: MembraneType,
         floorArea: Double, perimeter: Double, wallTurnUp: Double) {
        self.name = name
        self.type = type
        self.membrane = membrane
        self.floorArea = floorArea
        self.perimeter = perimeter
        self.wallTurnUp = wallTurnUp
        self.layers = Zone.defaultLayers(for: membrane)
    }

    /// Builds the suggested layer cake for a membrane type.
    static func defaultLayers(for membrane: MembraneType) -> [Layer] {
        var kinds: [LayerKind] = [.primer, .cornerBand, .membraneCoat]
        if membrane == .sheet { kinds = [.primer, .cornerBand, .membraneCoat, .reinforcementMesh] }
        kinds.append(.protectiveScreed)
        return kinds.enumerated().map { idx, k in Layer(kind: k, order: idx) }
    }
}

// MARK: - Membrane preset (settings)

struct MembranePreset: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var type: MembraneType
    var kgPerM2PerCoat: Double   // liquid / cementitious consumption per coat
    var primerKgPerM2: Double
    var rollWidthM: Double       // sheet
    var overlapMM: Double        // sheet
    // unit prices
    var pricePrimerPerKg: Double
    var priceMembranePerKg: Double   // or per m² for sheet
    var priceTapePerM: Double
    var priceCollarEach: Double
    var priceScreedPerM2: Double
    var priceLabourPerM2: Double
}

// MARK: - History

enum HistoryKind: String, Codable {
    case added, layered, dried, flooded, tileReady, leak, edited, removed

    var icon: String {
        switch self {
        case .added:     return "plus.circle.fill"
        case .layered:   return "square.stack.3d.up.fill"
        case .dried:     return "wind"
        case .flooded:   return "drop.fill"
        case .tileReady: return "checkmark.seal.fill"
        case .leak:      return "exclamationmark.triangle.fill"
        case .edited:    return "pencil"
        case .removed:   return "trash.fill"
        }
    }

    var color: Color {
        switch self {
        case .added:     return Theme.primary
        case .layered:   return Theme.hydro
        case .dried:     return Theme.ok
        case .flooded:   return Theme.testing
        case .tileReady: return Theme.ok
        case .leak:      return Theme.fail
        case .edited:    return Theme.textSecond
        case .removed:   return Theme.fail
        }
    }
}

struct HistoryEvent: Identifiable, Codable, Equatable {
    var id = UUID()
    var kind: HistoryKind
    var text: String
    var date: Date = Date()
}

// MARK: - Reminders

enum ReminderKind: String, Codable, CaseIterable, Identifiable {
    case layerDried, floodTestComplete, doNotTile
    var id: String { rawValue }

    var title: String {
        switch self {
        case .layerDried:        return "Layer dried — next coat"
        case .floodTestComplete: return "Finish flood test"
        case .doNotTile:         return "Don't tile until tested"
        }
    }

    var icon: String {
        switch self {
        case .layerDried:        return "wind"
        case .floodTestComplete: return "drop.fill"
        case .doNotTile:         return "hand.raised.fill"
        }
    }
}

struct Reminder: Identifiable, Codable, Equatable {
    var id = UUID()
    var kind: ReminderKind
    var title: String
    var date: Date
    var zoneName: String = ""
    var enabled: Bool = true
}

// MARK: - Settings

enum AppAppearance: String, Codable, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }

    var label: String {
        switch self {
        case .system: return "System"
        case .light:  return "Light"
        case .dark:   return "Dark"
        }
    }

    var icon: String {
        switch self {
        case .system: return "circle.lefthalf.filled"
        case .light:  return "sun.max.fill"
        case .dark:   return "moon.fill"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light:  return .light
        case .dark:   return .dark
        }
    }
}

struct Settings: Codable, Equatable {
    var currency: String = "$"
    var defaultTurnUp: Double = 200      // mm
    var temperatureC: Double = 20
    var humidityPct: Double = 50
    var presets: [MembranePreset] = MembranePreset.defaults

    static let currencyOptions = ["$", "€", "£", "₽", "kr", "zł"]
}

extension MembranePreset {
    static var defaults: [MembranePreset] {
        [
            MembranePreset(name: "Standard Liquid", type: .liquid,
                           kgPerM2PerCoat: 1.2, primerKgPerM2: 0.25,
                           rollWidthM: 1.0, overlapMM: 100,
                           pricePrimerPerKg: 6, priceMembranePerKg: 9,
                           priceTapePerM: 2.2, priceCollarEach: 7,
                           priceScreedPerM2: 8, priceLabourPerM2: 14),
            MembranePreset(name: "Sheet Bitumen", type: .sheet,
                           kgPerM2PerCoat: 0, primerKgPerM2: 0.3,
                           rollWidthM: 1.0, overlapMM: 100,
                           pricePrimerPerKg: 6, priceMembranePerKg: 12,
                           priceTapePerM: 2.2, priceCollarEach: 7,
                           priceScreedPerM2: 8, priceLabourPerM2: 16),
            MembranePreset(name: "Cement Slurry", type: .cementitious,
                           kgPerM2PerCoat: 1.6, primerKgPerM2: 0.0,
                           rollWidthM: 1.0, overlapMM: 100,
                           pricePrimerPerKg: 0, priceMembranePerKg: 4,
                           priceTapePerM: 2.0, priceCollarEach: 6,
                           priceScreedPerM2: 8, priceLabourPerM2: 13)
        ]
    }
}

// MARK: - Root persisted document

struct AppData: Codable {
    var zones: [Zone] = []
    var settings = Settings()
    var history: [HistoryEvent] = []
    var reminders: [Reminder] = []
}
