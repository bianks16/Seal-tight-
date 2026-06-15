//
//  OnboardingView.swift
//  SealTight
//
//  Four interactive pages: Zone (tap-burst), Membrane (drag-select),
//  Wall turn-up (drag-to-raise), Penetrations (long-press to add markers).
//  Choices seed the user's first zone + default turn-up.
//

import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject var store: AppStore
    let onComplete: () -> Void

    @AppStorage("prefZone") private var prefZone = ZoneType.bathroom.rawValue
    @AppStorage("prefMembrane") private var prefMembrane = MembraneType.liquid.rawValue
    @AppStorage("prefTurnUp") private var prefTurnUp = 200.0

    @State private var page = 0
    @State private var zoneType: ZoneType = .bathroom
    @State private var membrane: MembraneType = .liquid
    @State private var turnUp: Double = 200
    @State private var drains = 1
    @State private var pipes = 1
    @State private var outlets = 0

    var body: some View {
        ZStack {
            SealBackground(animated: true)

            VStack(spacing: 0) {
                // Skip
                HStack {
                    Spacer()
                    Button("Skip") { finish() }
                        .font(Theme.caption(14))
                        .foregroundColor(Theme.textSecond)
                        .padding(.trailing, Theme.Space.l)
                        .padding(.top, Theme.Space.s)
                }

                TabView(selection: $page) {
                    ZonePage(selected: $zoneType).tag(0)
                    MembranePage(selected: $membrane).tag(1)
                    TurnUpPage(turnUp: $turnUp, zone: zoneType).tag(2)
                    PenetrationsPage(drains: $drains, pipes: $pipes, outlets: $outlets).tag(3)
                }
                .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
                .animation(.easeInOut, value: page)

                // dots
                HStack(spacing: 8) {
                    ForEach(0..<4) { i in
                        Capsule()
                            .fill(i == page ? Theme.hydro : Theme.border)
                            .frame(width: i == page ? 24 : 8, height: 8)
                            .animation(.spring(response: 0.4, dampingFraction: 0.7), value: page)
                    }
                }
                .padding(.vertical, 14)

                // nav buttons
                HStack(spacing: 12) {
                    if page > 0 {
                        SecondaryButton(title: "Back", systemImage: "arrow.left") {
                            withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) { page -= 1 }
                        }
                        .frame(width: 130)
                    }
                    PrimaryButton(title: primaryTitle,
                                  systemImage: page == 3 ? "drop.fill" : "arrow.right",
                                  gradient: Theme.hydroGradient) {
                        advance()
                    }
                }
                .padding(.horizontal, Theme.Space.l)
                .padding(.bottom, Theme.Space.l)
            }
        }
        .onAppear {
            zoneType = ZoneType(rawValue: prefZone) ?? .bathroom
            membrane = MembraneType(rawValue: prefMembrane) ?? .liquid
            turnUp = prefTurnUp
        }
        .onChange(of: zoneType) { newValue in
            // adapt turn-up suggestion to zone
            turnUp = newValue.defaultTurnUp
        }
    }

    private var primaryTitle: String {
        switch page {
        case 0: return "Set Zone"
        case 1: return "Set Membrane"
        case 2: return "Set Turn-up"
        default: return "Start Sealing"
        }
    }

    private func advance() {
        if page < 3 {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) { page += 1 }
        } else {
            finish()
        }
    }

    private func finish() {
        prefZone = zoneType.rawValue
        prefMembrane = membrane.rawValue
        prefTurnUp = turnUp

        var s = store.settings
        s.defaultTurnUp = turnUp
        store.updateSettings(s)

        // build the user's first zone from their choices
        var zone = Zone(name: zoneType.title, type: zoneType, membrane: membrane,
                        floorArea: 6.0, perimeter: 10.0, wallTurnUp: turnUp)
        zone.corners = [
            CornerItem(kind: .internalCorner, label: "Corner 1"),
            CornerItem(kind: .internalCorner, label: "Corner 2"),
            CornerItem(kind: .floorWallJunction, label: "Perimeter junction")
        ]
        var pens: [Penetration] = []
        for i in 0..<drains { pens.append(Penetration(type: .floorDrain, label: "Drain \(i + 1)")) }
        for i in 0..<pipes  { pens.append(Penetration(type: .pipe, label: "Pipe \(i + 1)")) }
        for i in 0..<outlets { pens.append(Penetration(type: .wallOutlet, label: "Outlet \(i + 1)")) }
        zone.penetrations = pens
        zone.floodTest.requiredHours = 24
        store.addZone(zone)

        Haptic.success()
        onComplete()
    }
}

// MARK: - Shared header

private struct OnboardHeader: View {
    let icon: String
    let title: String
    let subtitle: String

    var body: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle().fill(Theme.hydro.opacity(0.16)).frame(width: 78, height: 78)
                Image(systemName: icon).font(.system(size: 32, weight: .bold)).foregroundColor(Theme.hydro)
            }
            Text(title).font(Theme.title(25)).foregroundColor(Theme.text)
            Text(subtitle).font(Theme.body(14)).foregroundColor(Theme.textSecond)
                .multilineTextAlignment(.center).padding(.horizontal, Theme.Space.l)
        }
        .padding(.top, Theme.Space.s)
    }
}

// MARK: - O1 Zone (tap to burst + select)

private struct ZonePage: View {
    @Binding var selected: ZoneType
    @State private var burst: ZoneType? = nil
    @State private var burstScale: CGFloat = 0

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: Theme.Space.l) {
                OnboardHeader(icon: "square.on.square.dashed",
                              title: "Zone",
                              subtitle: "Pick the wet area. It sets the layer cake and which nodes you must reinforce.")

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    ForEach(ZoneType.allCases) { type in
                        zoneCard(type)
                    }
                }
                .padding(.horizontal, Theme.Space.l)

                Text(selected.blurb)
                    .font(Theme.caption(13))
                    .foregroundColor(Theme.hydroHi)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, Theme.Space.xl)
                    .animation(.easeInOut, value: selected)
            }
            .padding(.bottom, Theme.Space.l)
        }
    }

    private func zoneCard(_ type: ZoneType) -> some View {
        let isSel = selected == type
        return ZStack {
            VStack(spacing: 10) {
                Image(systemName: type.icon)
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundColor(isSel ? Theme.onPrimary : Theme.hydro)
                Text(type.title)
                    .font(Theme.heading(15))
                    .foregroundColor(isSel ? Theme.onPrimary : Theme.text)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 22)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: Theme.Radius.l).fill(Theme.card)
                    if isSel { RoundedRectangle(cornerRadius: Theme.Radius.l).fill(Theme.hydroGradient) }
                }
            )
            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.l)
                .stroke(isSel ? Color.clear : Theme.border, lineWidth: 1))

            // tap-burst ripple
            if burst == type {
                Circle()
                    .stroke(Theme.hydroHi, lineWidth: 2)
                    .scaleEffect(burstScale)
                    .opacity(Double(2 - burstScale))
                    .frame(width: 80, height: 80)
                    .allowsHitTesting(false)
            }
        }
        .scaleEffect(isSel ? 1.03 : 1)
        .onTapGesture {
            Haptic.select()
            withAnimation(.spring(response: 0.4, dampingFraction: 0.65)) { selected = type }
            triggerBurst(type)
        }
    }

    private func triggerBurst(_ type: ZoneType) {
        burst = type
        burstScale = 0.3
        withAnimation(.easeOut(duration: 0.55)) { burstScale = 2.0 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) {
            if burst == type { burst = nil }
        }
    }
}

// MARK: - O2 Membrane (drag to slide-select)

private struct MembranePage: View {
    @Binding var selected: MembraneType
    @State private var dragX: CGFloat = 0

    private let options = MembraneType.allCases

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: Theme.Space.l) {
                OnboardHeader(icon: "square.stack.3d.up.fill",
                              title: "Membrane Type",
                              subtitle: "Drag across to choose. Liquid & cementitious work in coats; sheet works in rolls with overlaps.")

                // draggable segmented selector
                GeometryReader { geo in
                    let segW = geo.size.width / CGFloat(options.count)
                    let selIndex = options.firstIndex(of: selected) ?? 0
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: Theme.Radius.l)
                            .fill(Theme.card)
                            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.l).stroke(Theme.border, lineWidth: 1))

                        RoundedRectangle(cornerRadius: Theme.Radius.m)
                            .fill(Theme.hydroGradient)
                            .frame(width: segW - 10)
                            .offset(x: CGFloat(selIndex) * segW + 5)
                            .animation(.spring(response: 0.4, dampingFraction: 0.75), value: selected)

                        HStack(spacing: 0) {
                            ForEach(options) { m in
                                VStack(spacing: 6) {
                                    Image(systemName: m.icon).font(.system(size: 20, weight: .bold))
                                    Text(m.title).font(Theme.caption(12.5))
                                }
                                .foregroundColor(selected == m ? Theme.onPrimary : Theme.textSecond)
                                .frame(width: segW)
                            }
                        }
                    }
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                let idx = max(0, min(options.count - 1, Int(value.location.x / segW)))
                                if options[idx] != selected {
                                    Haptic.select()
                                    selected = options[idx]
                                }
                            }
                    )
                }
                .frame(height: 84)
                .padding(.horizontal, Theme.Space.l)

                Card {
                    HStack(spacing: 12) {
                        Image(systemName: selected.icon).font(.system(size: 24)).foregroundColor(Theme.hydro)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(selected.title).font(Theme.heading(16)).foregroundColor(Theme.text)
                            Text(selected.usesCoats
                                 ? "Measured by coats applied over floor + wall turn-up."
                                 : "Measured by rolls, with side & end overlaps adding waste.")
                                .font(Theme.caption(12.5)).foregroundColor(Theme.textSecond)
                        }
                    }
                }
                .padding(.horizontal, Theme.Space.l)
            }
            .padding(.bottom, Theme.Space.l)
        }
    }
}

// MARK: - O3 Wall turn-up (drag to raise)

private struct TurnUpPage: View {
    @Binding var turnUp: Double
    let zone: ZoneType

    private let minMM: Double = 100
    private let maxMM: Double = 2500

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: Theme.Space.l) {
                OnboardHeader(icon: "arrow.up.to.line",
                              title: "Wall Turn-up",
                              subtitle: "Drag up the wall to raise how high the membrane climbs. Showers need it high.")

                // wall cross-section, drag to raise fill
                GeometryReader { geo in
                    let h = geo.size.height
                    let frac = CGFloat((turnUp - minMM) / (maxMM - minMM))
                    let fillH = max(8, frac * (h - 30))
                    ZStack(alignment: .bottom) {
                        // wall
                        RoundedRectangle(cornerRadius: Theme.Radius.m)
                            .fill(Theme.cardHi)
                            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m).stroke(Theme.border, lineWidth: 1))

                        // membrane fill rising up the wall
                        RoundedRectangle(cornerRadius: Theme.Radius.m)
                            .fill(Theme.hydroGradient)
                            .frame(height: fillH)
                            .overlay(
                                VStack {
                                    Text(Fmt.mm(turnUp))
                                        .font(Theme.numeric(15)).foregroundColor(Theme.onPrimary)
                                        .padding(.top, 6)
                                    Spacer()
                                }
                            )
                            .animation(.spring(response: 0.25, dampingFraction: 0.9), value: turnUp)
                    }
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                let y = value.location.y
                                let f = max(0, min(1, 1 - y / h))
                                let newVal = (minMM + Double(f) * (maxMM - minMM)).rounded()
                                let snapped = (newVal / 50).rounded() * 50
                                if snapped != turnUp { Haptic.light() }
                                turnUp = snapped
                            }
                    )
                }
                .frame(height: 240)
                .padding(.horizontal, Theme.Space.xl)

                let ok = turnUp >= zone.minTurnUp
                StatusBadge(text: ok ? "Meets \(zone.title) minimum (\(Fmt.mm(zone.minTurnUp)))"
                                     : "Below \(zone.title) minimum (\(Fmt.mm(zone.minTurnUp)))",
                            color: ok ? Theme.ok : Theme.risk,
                            systemImage: ok ? "checkmark" : "exclamationmark.triangle.fill")
            }
            .padding(.bottom, Theme.Space.l)
        }
    }
}

// MARK: - O4 Penetrations (steppers + long-press to add markers)

private struct PenetrationsPage: View {
    @Binding var drains: Int
    @Binding var pipes: Int
    @Binding var outlets: Int

    @State private var markers: [CGPoint] = []

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: Theme.Space.l) {
                OnboardHeader(icon: "circle.grid.cross.fill",
                              title: "Penetrations",
                              subtitle: "Drains and pipes are the #1 leak spots. Long-press the floor to drop a marker, or use the steppers.")

                // floor plan — long press to add a risk marker (becomes a pipe)
                GeometryReader { geo in
                    ZStack {
                        RoundedRectangle(cornerRadius: Theme.Radius.l)
                            .fill(Theme.card)
                            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.l).stroke(Theme.border, lineWidth: 1))
                        Text("Long-press to add a node")
                            .font(Theme.caption(12)).foregroundColor(Theme.textMuted)

                        ForEach(Array(markers.enumerated()), id: \.offset) { _, pt in
                            ZStack {
                                Circle().fill(Theme.risk.opacity(0.25)).frame(width: 30, height: 30)
                                Image(systemName: "drop.fill").font(.system(size: 13, weight: .bold))
                                    .foregroundColor(Theme.risk)
                            }
                            .position(pt)
                        }
                    }
                    .contentShape(Rectangle())
                    .gesture(
                        LongPressGesture(minimumDuration: 0.35)
                            .sequenced(before: DragGesture(minimumDistance: 0))
                            .onEnded { value in
                                if case .second(true, let drag?) = value {
                                    Haptic.tap()
                                    withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) {
                                        markers.append(drag.location)
                                    }
                                    pipes += 1
                                }
                            }
                    )
                }
                .frame(height: 180)
                .padding(.horizontal, Theme.Space.l)

                VStack(spacing: 10) {
                    StepperRow(title: "Floor drains", systemImage: PenetrationType.floorDrain.icon,
                               value: $drains, range: 0...10, accent: Theme.risk)
                    StepperRow(title: "Pipes", systemImage: PenetrationType.pipe.icon,
                               value: $pipes, range: 0...20, accent: Theme.risk)
                    StepperRow(title: "Wall outlets", systemImage: PenetrationType.wallOutlet.icon,
                               value: $outlets, range: 0...20, accent: Theme.risk)
                }
                .padding(.horizontal, Theme.Space.l)

                Text("\(drains + pipes + outlets) nodes will require mandatory collars / cuffs.")
                    .font(Theme.caption(13)).foregroundColor(Theme.hydroHi)
            }
            .padding(.bottom, Theme.Space.l)
        }
    }
}
