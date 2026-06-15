//
//  SlopeView.swift
//  SealTight
//
//  09 — Drain & Slope Link. Verify a fall toward the drain so water actually
//  leaves the wet area, and mark it checked before tiling.
//

import SwiftUI

struct SlopeView: View {
    @EnvironmentObject var store: AppStore
    let zoneID: UUID

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            if let zone = store.zone(zoneID) {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: Theme.Space.m) {
                        // slope diagram
                        Card {
                            VStack(alignment: .leading, spacing: 10) {
                                SectionHeader(title: "Fall to Drain", systemImage: "arrow.down.right", accent: Theme.primary)
                                SlopeDiagram(fallPercent: zone.slope.fallPercent)
                                    .frame(height: 110)
                                Text("Water must run toward the drain. A flat or reverse fall ponds and finds the weakest seam.")
                                    .font(Theme.caption(12)).foregroundColor(Theme.textMuted)
                            }
                        }

                        Card {
                            VStack(alignment: .leading, spacing: 12) {
                                CheckRow(title: "Fall to drain present", systemImage: "arrow.down.right",
                                         on: hasFallBinding(zone), onColor: Theme.primary)

                                HStack(spacing: 10) {
                                    Image(systemName: "angle").foregroundColor(Theme.textMuted)
                                    Text("Slope").font(Theme.body(14)).foregroundColor(Theme.textSecond)
                                    Slider(value: fallBinding(zone), in: 0...4, step: 0.1).accentColor(Theme.primary)
                                    Text(Fmt.percent(zone.slope.fallPercent)).font(Theme.numeric(14))
                                        .foregroundColor(Theme.text).frame(width: 52, alignment: .trailing)
                                }
                                let recommended = zone.slope.fallPercent >= 1.0
                                HStack(spacing: 6) {
                                    Image(systemName: recommended ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                                        .foregroundColor(recommended ? Theme.ok : Theme.warm).font(.system(size: 12, weight: .bold))
                                    Text(recommended ? "At or above the 1% minimum fall." : "Below 1% — water may pond.")
                                        .font(Theme.caption(12)).foregroundColor(recommended ? Theme.ok : Theme.warm)
                                    Spacer()
                                }
                            }
                        }

                        CheckRow(title: "Slope verified before waterproofing", systemImage: "checkmark.seal.fill",
                                 on: checkedBinding(zone), onColor: Theme.ok)
                    }
                    .padding(.horizontal, Theme.Space.m)
                    .padding(.vertical, Theme.Space.m)
                    .padding(.bottom, 60)
                }
            }
        }
        .navigationBarTitle("Drain & Slope", displayMode: .inline)
    }

    private func hasFallBinding(_ zone: Zone) -> Binding<Bool> {
        Binding(get: { zone.slope.hasFallToDrain },
                set: { v in var z = zone; z.slope.hasFallToDrain = v; store.updateZone(z) })
    }
    private func fallBinding(_ zone: Zone) -> Binding<Double> {
        Binding(get: { zone.slope.fallPercent },
                set: { v in var z = zone; z.slope.fallPercent = v; store.updateZone(z) })
    }
    private func checkedBinding(_ zone: Zone) -> Binding<Bool> {
        Binding(get: { zone.slope.checked },
                set: { v in var z = zone; z.slope.checked = v; store.updateZone(z) })
    }
}

private struct SlopeDiagram: View {
    let fallPercent: Double

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let drop = min(h * 0.5, CGFloat(fallPercent) / 4.0 * h * 0.5)
            ZStack {
                // floor slope
                Path { p in
                    p.move(to: CGPoint(x: 0, y: h * 0.3))
                    p.addLine(to: CGPoint(x: w * 0.8, y: h * 0.3 + drop))
                    p.addLine(to: CGPoint(x: w * 0.8, y: h))
                    p.addLine(to: CGPoint(x: 0, y: h))
                    p.closeSubpath()
                }
                .fill(Theme.hydro.opacity(0.5))

                // drain
                RoundedRectangle(cornerRadius: 4).fill(Theme.risk)
                    .frame(width: w * 0.12, height: 10)
                    .position(x: w * 0.86, y: h * 0.3 + drop)

                // arrow
                Image(systemName: "arrow.down.right")
                    .font(.system(size: 16, weight: .bold)).foregroundColor(Theme.hydroHi)
                    .position(x: w * 0.45, y: h * 0.3 + drop * 0.4 - 14)
            }
        }
    }
}
