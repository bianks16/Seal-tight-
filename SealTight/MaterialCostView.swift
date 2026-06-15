//
//  MaterialCostView.swift
//  SealTight
//
//  10 — Material Cost. Primer, membrane/coating, band, collars, screed and
//  labour for the zone, using the membrane preset prices.
//

import SwiftUI

struct MaterialCostView: View {
    @EnvironmentObject var store: AppStore
    let zoneID: UUID

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            if let zone = store.zone(zoneID) {
                let cost = store.cost(zone)
                let currency = store.settings.currency
                let maxAmount = max(cost.lines.map { $0.amount }.max() ?? 1, 1)
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: Theme.Space.m) {
                        Card {
                            VStack(spacing: 6) {
                                Text("Estimated Cost").font(Theme.caption(13)).foregroundColor(Theme.textSecond)
                                Text(Fmt.money(cost.total, currency: currency))
                                    .font(Theme.numeric(34, weight: .heavy)).foregroundColor(Theme.hydroHi)
                                Text(zone.name).font(Theme.caption(12)).foregroundColor(Theme.textMuted)
                            }
                            .frame(maxWidth: .infinity)
                        }

                        SectionHeader(title: "Breakdown", systemImage: "list.bullet.rectangle.fill")
                        Card {
                            VStack(spacing: 14) {
                                ForEach(cost.lines) { line in
                                    VStack(spacing: 6) {
                                        HStack {
                                            Text(line.label).font(Theme.body(14)).foregroundColor(Theme.text)
                                            Spacer()
                                            Text(Fmt.money(line.amount, currency: currency))
                                                .font(Theme.numeric(15)).foregroundColor(Theme.hydro)
                                        }
                                        ProgressBar(value: line.amount / maxAmount, tint: Theme.hydro.opacity(0.7))
                                    }
                                }
                            }
                        }

                        Text("Prices come from the membrane preset in Settings. Adjust them to match your supplier.")
                            .font(Theme.caption(11.5)).foregroundColor(Theme.textMuted)
                    }
                    .padding(.horizontal, Theme.Space.m)
                    .padding(.vertical, Theme.Space.m)
                    .padding(.bottom, 60)
                }
            }
        }
        .navigationBarTitle("Material Cost", displayMode: .inline)
    }
}
