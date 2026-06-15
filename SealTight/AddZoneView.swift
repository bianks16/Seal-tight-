//
//  AddZoneView.swift
//  SealTight
//
//  02 — Add Zone. Enter name, type, membrane, area, perimeter, wall turn-up
//  and penetration counts. Validates and saves to the store.
//

import SwiftUI

struct AddZoneView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.presentationMode) private var presentationMode

    /// When editing an existing zone, pass its id.
    var editingZoneID: UUID? = nil

    @State private var name = ""
    @State private var type: ZoneType = .bathroom
    @State private var membrane: MembraneType = .liquid
    @State private var floorArea: Double = 0
    @State private var perimeter: Double = 0
    @State private var turnUp: Double = 200
    @State private var coats: Int = 2
    @State private var drains = 1
    @State private var pipes = 1
    @State private var outlets = 0
    @State private var didLoad = false

    private var valid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty && floorArea > 0 && perimeter > 0
    }

    var body: some View {
        NavigationView {
            ZStack {
                Theme.background.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: Theme.Space.m) {

                        SectionHeader(title: "Zone", systemImage: "square.on.square.dashed")
                        TextFieldRow(title: "Name", placeholder: "e.g. Master Bathroom",
                                     text: $name, systemImage: "textformat")

                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                            ForEach(ZoneType.allCases) { t in
                                selectCard(title: t.title, icon: t.icon, selected: type == t) {
                                    withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                                        type = t
                                        if turnUp < t.minTurnUp { turnUp = t.defaultTurnUp }
                                    }
                                }
                            }
                        }

                        SectionHeader(title: "Membrane", systemImage: "square.stack.3d.up.fill")
                        HStack(spacing: 8) {
                            ForEach(MembraneType.allCases) { m in
                                Chip(title: m.title, systemImage: m.icon, selected: membrane == m) {
                                    membrane = m
                                }
                            }
                        }

                        SectionHeader(title: "Measurements", systemImage: "ruler.fill")
                        NumberField(title: "Floor area", unit: "m²", value: $floorArea, systemImage: "square.dashed")
                        NumberField(title: "Perimeter", unit: "m", value: $perimeter, systemImage: "skew")
                        NumberField(title: "Wall turn-up", unit: "mm", value: $turnUp, systemImage: "arrow.up.to.line")
                        turnUpHint
                        if membrane.usesCoats {
                            StepperRow(title: "Membrane coats", systemImage: "square.stack.3d.up.fill",
                                       value: $coats, range: 1...6)
                        }

                        SectionHeader(title: "Penetrations", systemImage: "circle.grid.cross.fill", accent: Theme.risk)
                        StepperRow(title: "Floor drains", systemImage: PenetrationType.floorDrain.icon,
                                   value: $drains, range: 0...10, accent: Theme.risk)
                        StepperRow(title: "Pipes", systemImage: PenetrationType.pipe.icon,
                                   value: $pipes, range: 0...20, accent: Theme.risk)
                        StepperRow(title: "Wall outlets", systemImage: PenetrationType.wallOutlet.icon,
                                   value: $outlets, range: 0...20, accent: Theme.risk)

                        PrimaryButton(title: editingZoneID == nil ? "Add Zone" : "Save Changes",
                                      systemImage: "checkmark", enabled: valid,
                                      gradient: Theme.hydroGradient) {
                            save()
                        }
                        .padding(.top, Theme.Space.s)
                    }
                    .padding(.horizontal, Theme.Space.m)
                    .padding(.vertical, Theme.Space.m)
                }
            }
            .navigationBarTitle(editingZoneID == nil ? "New Zone" : "Edit Zone", displayMode: .inline)
            .navigationBarItems(leading: Button("Cancel") { presentationMode.wrappedValue.dismiss() }
                .foregroundColor(Theme.textSecond))
            .onAppear(perform: loadIfEditing)
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private var turnUpHint: some View {
        let ok = turnUp >= type.minTurnUp
        return HStack(spacing: 6) {
            Image(systemName: ok ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                .font(.system(size: 12, weight: .bold)).foregroundColor(ok ? Theme.ok : Theme.risk)
            Text(ok ? "Meets the \(type.title) minimum of \(Fmt.mm(type.minTurnUp))."
                    : "\(type.title) needs at least \(Fmt.mm(type.minTurnUp)) turn-up.")
                .font(Theme.caption(12)).foregroundColor(ok ? Theme.ok : Theme.risk)
            Spacer()
        }
        .padding(.horizontal, 4)
    }

    private func selectCard(title: String, icon: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: { Haptic.select(); action() }) {
            VStack(spacing: 8) {
                Image(systemName: icon).font(.system(size: 22, weight: .semibold))
                    .foregroundColor(selected ? Theme.onPrimary : Theme.hydro)
                Text(title).font(Theme.caption(13)).foregroundColor(selected ? Theme.onPrimary : Theme.text)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 16)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: Theme.Radius.m).fill(Theme.card)
                    if selected { RoundedRectangle(cornerRadius: Theme.Radius.m).fill(Theme.hydroGradient) }
                }
            )
            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m).stroke(selected ? Color.clear : Theme.border, lineWidth: 1))
        }
        .buttonStyle(PlainButtonStyle())
    }

    private func loadIfEditing() {
        guard !didLoad, let id = editingZoneID, let z = store.zone(id) else { didLoad = true; return }
        name = z.name; type = z.type; membrane = z.membrane
        floorArea = z.floorArea; perimeter = z.perimeter; turnUp = z.wallTurnUp; coats = z.coats
        drains = z.penetrations.filter { $0.type == .floorDrain }.count
        pipes = z.penetrations.filter { $0.type == .pipe }.count
        outlets = z.penetrations.filter { $0.type == .wallOutlet }.count
        didLoad = true
    }

    private func save() {
        if let id = editingZoneID, var z = store.zone(id) {
            z.name = name; z.type = type
            if z.membrane != membrane { z.membrane = membrane; z.layers = Zone.defaultLayers(for: membrane) }
            z.floorArea = floorArea; z.perimeter = perimeter; z.wallTurnUp = turnUp; z.coats = coats
            z.penetrations = buildPenetrations(existing: z.penetrations)
            store.updateZone(z)
            store.log(.edited, "\(z.name) edited")
        } else {
            var z = Zone(name: name, type: type, membrane: membrane,
                         floorArea: floorArea, perimeter: perimeter, wallTurnUp: turnUp)
            z.coats = coats
            z.penetrations = buildPenetrations(existing: [])
            z.corners = [
                CornerItem(kind: .internalCorner, label: "Corner 1"),
                CornerItem(kind: .internalCorner, label: "Corner 2"),
                CornerItem(kind: .floorWallJunction, label: "Perimeter junction")
            ]
            store.addZone(z)
        }
        Haptic.success()
        presentationMode.wrappedValue.dismiss()
    }

    private func buildPenetrations(existing: [Penetration]) -> [Penetration] {
        func keepOrMake(_ type: PenetrationType, count: Int, prefix: String) -> [Penetration] {
            let kept = existing.filter { $0.type == type }
            var result: [Penetration] = []
            for i in 0..<count {
                if i < kept.count { result.append(kept[i]) }
                else { result.append(Penetration(type: type, label: "\(prefix) \(i + 1)")) }
            }
            return result
        }
        return keepOrMake(.floorDrain, count: drains, prefix: "Drain")
             + keepOrMake(.pipe, count: pipes, prefix: "Pipe")
             + keepOrMake(.wallOutlet, count: outlets, prefix: "Outlet")
    }
}
