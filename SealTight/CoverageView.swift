//
//  CoverageView.swift
//  SealTight
//
//  04 — Coverage & Coats. Area including wall turn-up, then material
//  consumption: liquid kg/m²×coats, sheet area-with-overlaps→rolls, plus
//  primer and corner band separately.
//

import SwiftUI

struct CoverageView: View {
    @EnvironmentObject var store: AppStore
    let zoneID: UUID

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            if let zone = store.zone(zoneID) {
                let cov = store.coverage(zone)
                let preset = CoverageEngine.preset(for: zone, settings: store.settings)
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: Theme.Space.m) {

                        // area breakdown
                        Card {
                            VStack(alignment: .leading, spacing: 12) {
                                SectionHeader(title: "Area with Wall Turn-up", systemImage: "ruler.fill")
                                breakdownRow("Floor", Fmt.area(cov.floorArea), Theme.primary)
                                breakdownRow("Wall turn-up (\(Fmt.mm(zone.wallTurnUp)) × \(Fmt.meters(zone.perimeter)))",
                                             Fmt.area(cov.wallArea), Theme.hydro)
                                Divider().background(Theme.border)
                                breakdownRow("Total waterproofed", Fmt.area(cov.totalArea), Theme.hydroHi, bold: true)
                            }
                        }

                        if zone.membrane.usesCoats {
                            Card {
                                VStack(alignment: .leading, spacing: 12) {
                                    SectionHeader(title: "Coats", systemImage: "square.stack.3d.up.fill")
                                    StepperRow(title: "Number of coats", systemImage: "square.stack.3d.up.fill",
                                               value: coatsBinding(zone), range: 1...6)
                                    breakdownRow("\(zone.membrane.title) @ \(Fmt.number(preset.kgPerM2PerCoat, 2)) kg/m² × \(cov.coats) coats",
                                                 Fmt.kg(cov.membraneKg), Theme.hydro, bold: true)
                                    if cov.primerKg > 0 {
                                        breakdownRow("Primer @ \(Fmt.number(preset.primerKgPerM2, 2)) kg/m²",
                                                     Fmt.kg(cov.primerKg), Theme.primary)
                                    }
                                }
                            }
                        } else {
                            Card {
                                VStack(alignment: .leading, spacing: 12) {
                                    SectionHeader(title: "Rolls & Overlaps", systemImage: "doc.plaintext.fill")
                                    breakdownRow("Roll width", Fmt.meters(preset.rollWidthM), Theme.textSecond)
                                    breakdownRow("Overlap", Fmt.mm(preset.overlapMM), Theme.textSecond)
                                    breakdownRow("Overlap waste", Fmt.percent(cov.overlapWastePct), Theme.warm)
                                    breakdownRow("Effective area", Fmt.area(cov.effectiveArea), Theme.hydro)
                                    Divider().background(Theme.border)
                                    breakdownRow("Rolls needed", "\(cov.rolls) rolls", Theme.hydroHi, bold: true)
                                    if cov.primerKg > 0 {
                                        breakdownRow("Primer", Fmt.kg(cov.primerKg), Theme.primary)
                                    }
                                }
                            }
                        }

                        // band + collars
                        Card {
                            VStack(alignment: .leading, spacing: 12) {
                                SectionHeader(title: "Reinforcement", systemImage: "ruler.fill", accent: Theme.risk)
                                breakdownRow("Corner band / tape", Fmt.meters(cov.bandLengthM), Theme.risk, bold: true)
                                breakdownRow("Collars / cuffs", "\(cov.collars) pcs", Theme.risk)
                                Text("Band covers the floor–wall junction plus an allowance per corner and penetration.")
                                    .font(Theme.caption(11.5)).foregroundColor(Theme.textMuted)
                            }
                        }
                    }
                    .padding(.horizontal, Theme.Space.m)
                    .padding(.vertical, Theme.Space.m)
                    .padding(.bottom, 60)
                }
            }
        }
        .navigationBarTitle("Coverage & Coats", displayMode: .inline)
    }

    private func breakdownRow(_ label: String, _ value: String, _ tint: Color, bold: Bool = false) -> some View {
        HStack {
            Text(label).font(Theme.body(bold ? 15 : 14)).foregroundColor(bold ? Theme.text : Theme.textSecond)
            Spacer()
            Text(value).font(Theme.numeric(bold ? 17 : 15, weight: bold ? .heavy : .semibold)).foregroundColor(tint)
        }
    }

    private func coatsBinding(_ zone: Zone) -> Binding<Int> {
        Binding(
            get: { zone.coats },
            set: { var z = zone; z.coats = $0; store.updateZone(z) }
        )
    }
}
