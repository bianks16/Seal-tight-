//
//  PDFReport.swift
//  SealTight
//
//  Builds a waterproofing schedule PDF for all zones using UIGraphicsPDFRenderer.
//

import UIKit

enum PDFReport {

    static func generate(data: AppData) -> URL? {
        let pageW: CGFloat = 612, pageH: CGFloat = 792   // US Letter
        let margin: CGFloat = 40
        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: pageW, height: pageH))

        let url = FileManager.default.temporaryDirectory.appendingPathComponent("SealTight-Report.pdf")
        let settings = data.settings

        do {
            try renderer.writePDF(to: url) { ctx in
                var y: CGFloat = margin
                ctx.beginPage()

                func newPageIfNeeded(_ needed: CGFloat) {
                    if y + needed > pageH - margin { ctx.beginPage(); y = margin }
                }
                func text(_ s: String, x: CGFloat = margin, size: CGFloat = 11,
                          weight: UIFont.Weight = .regular, color: UIColor = .black) {
                    let attrs: [NSAttributedString.Key: Any] = [
                        .font: UIFont.systemFont(ofSize: size, weight: weight),
                        .foregroundColor: color
                    ]
                    s.draw(at: CGPoint(x: x, y: y), withAttributes: attrs)
                }
                func line() {
                    let path = UIBezierPath()
                    path.move(to: CGPoint(x: margin, y: y))
                    path.addLine(to: CGPoint(x: pageW - margin, y: y))
                    UIColor(white: 0.8, alpha: 1).setStroke()
                    path.lineWidth = 0.5; path.stroke()
                }

                // Title
                text("Seal Tight — Waterproofing Schedule", size: 20, weight: .bold)
                y += 26
                text("Generated \(Fmt.date(Date())) · \(data.zones.count) zones", size: 10, color: .gray)
                y += 22; line(); y += 14

                for zone in data.zones {
                    newPageIfNeeded(180)
                    let cov = CoverageEngine.compute(for: zone, settings: settings)
                    let cost = CostEngine.compute(for: zone, settings: settings)
                    let gate = FloodTestGate.gate(for: zone, settings: settings)

                    text(zone.name, size: 15, weight: .bold)
                    y += 18
                    text("\(zone.type.title) · \(zone.membrane.title) · turn-up \(Fmt.mm(zone.wallTurnUp))", size: 10, color: .darkGray)
                    y += 18

                    // cake
                    let cake = zone.layers.sorted { $0.order < $1.order }.map { $0.kind.title }.joined(separator: " → ")
                    text("Cake: " + cake, size: 10)
                    y += 16

                    // areas / materials
                    text("Total area: \(Fmt.area(cov.totalArea))   (floor \(Fmt.area(cov.floorArea)) + walls \(Fmt.area(cov.wallArea)))", size: 10)
                    y += 14
                    if zone.membrane.usesCoats {
                        text("Membrane: \(Fmt.kg(cov.membraneKg)) over \(cov.coats) coats   Primer: \(Fmt.kg(cov.primerKg))", size: 10)
                    } else {
                        text("Rolls: \(cov.rolls)   Effective area: \(Fmt.area(cov.effectiveArea))   Primer: \(Fmt.kg(cov.primerKg))", size: 10)
                    }
                    y += 14
                    text("Band: \(Fmt.meters(cov.bandLengthM))   Collars: \(cov.collars)", size: 10)
                    y += 14

                    // nodes
                    let banded = zone.corners.filter { $0.banded }.count
                    let collared = zone.penetrations.filter { $0.collarInstalled }.count
                    text("Corners banded: \(banded)/\(zone.corners.count)   Penetrations collared: \(collared)/\(zone.penetrations.count)", size: 10)
                    y += 14

                    // flood test
                    let ft = zone.floodTest
                    var ftLine = "Flood test: \(ft.status.title)"
                    if let s = ft.startLevelMM, let e = ft.endLevelMM { ftLine += "  (\(Fmt.mm(s)) → \(Fmt.mm(e)))" }
                    text(ftLine, size: 10, weight: .medium,
                         color: ft.status == .passed ? UIColor(hex: 0x1A8F3C) : (ft.status == .failed ? .red : .darkGray))
                    y += 14

                    text(gate.tileReady ? "TILE-READY ✓" : "Tile-ready: LOCKED", size: 11, weight: .bold,
                         color: gate.tileReady ? UIColor(hex: 0x1A8F3C) : UIColor(hex: 0xB26A00))
                    y += 14

                    text("Estimated cost: \(Fmt.money(cost.total, currency: settings.currency))", size: 10, weight: .medium)
                    y += 18
                    line(); y += 14
                }
            }
            return url
        } catch {
            return nil
        }
    }
}
