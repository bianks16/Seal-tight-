//
//  ReportsView.swift
//  SealTight
//
//  15 — Reports. Waterproofing schedule per zone with a PDF export.
//

import SwiftUI

struct ReportsView: View {
    @EnvironmentObject var store: AppStore
    @State private var shareURL: URL?
    @State private var showShare = false

    var body: some View {
        ZStack {
            SealBackground()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: Theme.Space.m) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Reports").font(Theme.title(28)).foregroundColor(Theme.text)
                        Text("Waterproofing schedule & costs.").font(Theme.caption(13)).foregroundColor(Theme.hydroHi)
                    }
                    .padding(.top, Theme.Space.s)

                    totals

                    PrimaryButton(title: "Export PDF", systemImage: "square.and.arrow.up", gradient: Theme.hydroGradient) {
                        if let url = PDFReport.generate(data: store.data) {
                            shareURL = url; showShare = true; Haptic.success()
                        }
                    }

                    SectionHeader(title: "Zones", systemImage: "doc.text.fill")
                    if store.data.zones.isEmpty {
                        Card { EmptyState(icon: "doc.text", title: "Nothing to report", message: "Add zones to build a schedule.") }
                    } else {
                        ForEach(store.data.zones) { zone in
                            reportCard(zone)
                        }
                    }
                }
                .padding(.horizontal, Theme.Space.m)
                .padding(.bottom, 90)
            }
        }
        .sheet(isPresented: $showShare) {
            if let url = shareURL { ShareSheet(items: [url]) }
        }
    }

    private var totals: some View {
        let s = store.summary()
        let totalCost = store.data.zones.reduce(0.0) { $0 + store.cost($1).total }
        return Card {
            HStack(spacing: 10) {
                StatPill(value: Fmt.number(s.totalArea, 1), label: "Total m²", accent: Theme.hydro)
                StatPill(value: "\(s.tileReady)/\(s.zoneCount)", label: "Tile-Ready", accent: Theme.ok)
                StatPill(value: Fmt.money(totalCost, currency: store.settings.currency), label: "Est. Cost", accent: Theme.hydroHi)
            }
        }
    }

    private func reportCard(_ zone: Zone) -> some View {
        let cov = store.coverage(zone)
        let cost = store.cost(zone)
        let gate = store.gate(zone)
        return Card {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(zone.name).font(Theme.heading(16)).foregroundColor(Theme.text)
                    Spacer()
                    StatusBadge(text: gate.tileReady ? "Tile-Ready" : "Locked",
                                color: gate.tileReady ? Theme.ok : Theme.testing,
                                systemImage: gate.tileReady ? "checkmark" : "lock.fill")
                }
                infoLine("Cake", zone.layers.sorted { $0.order < $1.order }.map { $0.kind.title }.joined(separator: " → "))
                infoLine("Area", "\(Fmt.area(cov.totalArea)) · turn-up \(Fmt.mm(zone.wallTurnUp))")
                if zone.membrane.usesCoats {
                    infoLine("Materials", "\(Fmt.kg(cov.membraneKg)) membrane · \(Fmt.kg(cov.primerKg)) primer · \(Fmt.meters(cov.bandLengthM)) band")
                } else {
                    infoLine("Materials", "\(cov.rolls) rolls · \(Fmt.kg(cov.primerKg)) primer · \(Fmt.meters(cov.bandLengthM)) band")
                }
                infoLine("Flood test", zone.floodTest.status.title)
                infoLine("Cost", Fmt.money(cost.total, currency: store.settings.currency))
            }
        }
    }

    private func infoLine(_ label: String, _ value: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text(label).font(Theme.caption(12)).foregroundColor(Theme.textMuted).frame(width: 72, alignment: .leading)
            Text(value).font(Theme.caption(12.5)).foregroundColor(Theme.textSecond)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }
}

// MARK: - Share sheet

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}
