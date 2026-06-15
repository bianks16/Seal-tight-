//
//  SettingsView.swift
//  SealTight
//
//  18 — Settings. Theme, currency, turn-up default, cure conditions, membrane
//  presets, backup/export, and links to History & Reminders.
//

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var notifications: NotificationManager
    @AppStorage("appearance") private var appearanceRaw = AppAppearance.dark.rawValue

    @State private var shareURL: URL?
    @State private var showShare = false
    @State private var showWipeConfirm = false

    private var appearance: AppAppearance { AppAppearance(rawValue: appearanceRaw) ?? .dark }

    var body: some View {
        NavigationView {
            ZStack {
                SealBackground()
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: Theme.Space.m) {
                        Text("Settings").font(Theme.title(28)).foregroundColor(Theme.text)
                            .padding(.top, Theme.Space.s)

                        appearanceCard
                        unitsCard
                        cureCard
                        presetsCard
                        dataCard
                        navCard
                        aboutCard
                    }
                    .padding(.horizontal, Theme.Space.m)
                    .padding(.bottom, 90)
                }
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showShare) {
                if let url = shareURL { ShareSheet(items: [url]) }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    // MARK: Appearance

    private var appearanceCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Theme", systemImage: "paintpalette.fill")
                HStack(spacing: 10) {
                    ForEach(AppAppearance.allCases) { mode in
                        Button(action: {
                            withAnimation(.easeInOut(duration: 0.25)) { appearanceRaw = mode.rawValue }
                            Haptic.select()
                        }) {
                            VStack(spacing: 8) {
                                Image(systemName: mode.icon).font(.system(size: 20, weight: .semibold))
                                Text(mode.label).font(Theme.caption(12))
                            }
                            .foregroundColor(appearance == mode ? Theme.onPrimary : Theme.textSecond)
                            .frame(maxWidth: .infinity).padding(.vertical, 14)
                            .background(
                                ZStack {
                                    RoundedRectangle(cornerRadius: Theme.Radius.m).fill(Theme.bgSoft)
                                    if appearance == mode { RoundedRectangle(cornerRadius: Theme.Radius.m).fill(Theme.hydroGradient) }
                                }
                            )
                            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m)
                                .stroke(appearance == mode ? Color.clear : Theme.border, lineWidth: 1))
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
            }
        }
    }

    // MARK: Units & currency

    private var unitsCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Units & Currency", systemImage: "ruler.fill")
                HStack {
                    Image(systemName: "ruler").foregroundColor(Theme.hydro).frame(width: 24)
                    Text("Measurement units").font(Theme.body(15)).foregroundColor(Theme.text)
                    Spacer()
                    Text("Metric · m², kg, mm").font(Theme.caption(13)).foregroundColor(Theme.textMuted)
                }
                Divider().background(Theme.border)
                HStack(spacing: 10) {
                    Image(systemName: "dollarsign.circle").foregroundColor(Theme.hydro).frame(width: 24)
                    Text("Currency").font(Theme.body(15)).foregroundColor(Theme.text)
                    Spacer()
                    ForEach(Settings.currencyOptions, id: \.self) { c in
                        Button(action: { var s = store.settings; s.currency = c; store.updateSettings(s); Haptic.select() }) {
                            Text(c).font(Theme.numeric(14))
                                .foregroundColor(store.settings.currency == c ? Theme.onPrimary : Theme.textSecond)
                                .frame(width: 34, height: 34)
                                .background(
                                    ZStack {
                                        Circle().fill(Theme.bgSoft)
                                        if store.settings.currency == c { Circle().fill(Theme.hydroGradient) }
                                    }
                                )
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
                Divider().background(Theme.border)
                NumberField(title: "Default wall turn-up", unit: "mm",
                            value: Binding(get: { store.settings.defaultTurnUp },
                                           set: { var s = store.settings; s.defaultTurnUp = $0; store.updateSettings(s) }),
                            systemImage: "arrow.up.to.line")
            }
        }
    }

    // MARK: Cure conditions

    private var cureCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Cure Conditions", systemImage: "thermometer.medium", accent: Theme.warm)
                Text("Colder, damper sites dry slower — this scales every drying timer.")
                    .font(Theme.caption(12)).foregroundColor(Theme.textMuted)
                sliderRow(icon: "thermometer.medium", label: "Temperature",
                          value: Binding(get: { store.settings.temperatureC },
                                         set: { var s = store.settings; s.temperatureC = $0; store.updateSettings(s) }),
                          range: 5...40, step: 1, suffix: "°C")
                sliderRow(icon: "humidity.fill", label: "Humidity",
                          value: Binding(get: { store.settings.humidityPct },
                                         set: { var s = store.settings; s.humidityPct = $0; store.updateSettings(s) }),
                          range: 20...95, step: 1, suffix: "%")
                let factor = SchedulerEngine.dryFactor(temperatureC: store.settings.temperatureC, humidityPct: store.settings.humidityPct)
                Text("Drying multiplier: ×\(Fmt.number(factor, 2))").font(Theme.caption(12.5)).foregroundColor(Theme.hydroHi)
            }
        }
    }

    private func sliderRow(icon: String, label: String, value: Binding<Double>,
                           range: ClosedRange<Double>, step: Double, suffix: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon).foregroundColor(Theme.warm).frame(width: 24)
            Text(label).font(Theme.body(14)).foregroundColor(Theme.textSecond)
            Slider(value: value, in: range, step: step).accentColor(Theme.hydro)
            Text("\(Fmt.number(value.wrappedValue, 0))\(suffix)").font(Theme.numeric(14))
                .foregroundColor(Theme.text).frame(width: 48, alignment: .trailing)
        }
    }

    // MARK: Presets

    private var presetsCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Membrane Presets", systemImage: "slider.horizontal.3")
                ForEach(store.settings.presets) { preset in
                    NavigationLink(destination: PresetEditorView(presetID: preset.id)) {
                        HStack(spacing: 10) {
                            Image(systemName: preset.type.icon).foregroundColor(Theme.hydro).frame(width: 24)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(preset.name).font(Theme.body(15)).foregroundColor(Theme.text)
                                Text(preset.type.usesCoats
                                     ? "\(Fmt.number(preset.kgPerM2PerCoat, 2)) kg/m²/coat"
                                     : "roll \(Fmt.meters(preset.rollWidthM)), overlap \(Fmt.mm(preset.overlapMM))")
                                    .font(Theme.caption(11.5)).foregroundColor(Theme.textMuted)
                            }
                            Spacer()
                            Image(systemName: "chevron.right").font(.system(size: 12, weight: .bold)).foregroundColor(Theme.textMuted)
                        }
                        .padding(.vertical, 6)
                    }
                    .buttonStyle(PlainButtonStyle())
                    if preset.id != store.settings.presets.last?.id { Divider().background(Theme.border) }
                }
            }
        }
    }

    // MARK: Data

    private var dataCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Backup & Data", systemImage: "externaldrive.fill")
                settingsButton("Export Backup (JSON)", "square.and.arrow.up", Theme.hydro) {
                    if let data = store.exportJSON() {
                        let url = FileManager.default.temporaryDirectory.appendingPathComponent("SealTight-Backup.json")
                        try? data.write(to: url, options: .atomic)
                        shareURL = url; showShare = true; Haptic.success()
                    }
                }
                Divider().background(Theme.border)
                settingsButton("Load Sample Data", "sparkles", Theme.primary) {
                    store.loadSampleData(); Haptic.success()
                }
                Divider().background(Theme.border)
                settingsButton("Wipe All Data", "trash.fill", Theme.fail) {
                    showWipeConfirm = true
                }
            }
        }
        .alert(isPresented: $showWipeConfirm) {
            Alert(title: Text("Wipe all data?"),
                  message: Text("This removes every zone, photo and reminder. This cannot be undone."),
                  primaryButton: .destructive(Text("Wipe")) { store.wipeAll(); Haptic.warning() },
                  secondaryButton: .cancel())
        }
    }

    private var navCard: some View {
        Card {
            VStack(spacing: 0) {
                NavigationLink(destination: HistoryView()) {
                    navRow("History", "clock.arrow.circlepath", Theme.primary)
                }
                .buttonStyle(PlainButtonStyle())
                Divider().background(Theme.border)
                NavigationLink(destination: RemindersView()) {
                    navRow("Reminders", "bell.fill", Theme.warm)
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
    }

    private var aboutCard: some View {
        Card {
            HStack(spacing: 12) {
                LogoMark().frame(width: 46, height: 46)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Seal Tight").font(Theme.heading(16)).foregroundColor(Theme.text)
                    Text("Waterproofing planner · v1.0").font(Theme.caption(12)).foregroundColor(Theme.textMuted)
                }
                Spacer()
            }
        }
    }

    private func settingsButton(_ title: String, _ icon: String, _ tint: Color, _ action: @escaping () -> Void) -> some View {
        Button(action: { Haptic.light(); action() }) {
            HStack(spacing: 10) {
                Image(systemName: icon).foregroundColor(tint).frame(width: 24)
                Text(title).font(Theme.body(15)).foregroundColor(tint == Theme.fail ? Theme.fail : Theme.text)
                Spacer()
            }
            .padding(.vertical, 4)
        }
        .buttonStyle(PlainButtonStyle())
    }

    private func navRow(_ title: String, _ icon: String, _ tint: Color) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon).foregroundColor(tint).frame(width: 24)
            Text(title).font(Theme.body(15)).foregroundColor(Theme.text)
            Spacer()
            Image(systemName: "chevron.right").font(.system(size: 12, weight: .bold)).foregroundColor(Theme.textMuted)
        }
        .padding(.vertical, 8)
    }
}

// MARK: - Preset editor

struct PresetEditorView: View {
    @EnvironmentObject var store: AppStore
    let presetID: UUID

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            if let preset = store.settings.presets.first(where: { $0.id == presetID }) {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: Theme.Space.m) {
                        Card {
                            VStack(alignment: .leading, spacing: 12) {
                                SectionHeader(title: "Consumption", systemImage: preset.type.icon)
                                if preset.type.usesCoats {
                                    field("Membrane per coat", "kg/m²", \.kgPerM2PerCoat, preset)
                                    field("Primer", "kg/m²", \.primerKgPerM2, preset)
                                } else {
                                    field("Roll width", "m", \.rollWidthM, preset)
                                    field("Overlap", "mm", \.overlapMM, preset)
                                    field("Primer", "kg/m²", \.primerKgPerM2, preset)
                                }
                            }
                        }
                        Card {
                            VStack(alignment: .leading, spacing: 12) {
                                SectionHeader(title: "Unit Prices (\(store.settings.currency))", systemImage: "dollarsign.circle.fill", accent: Theme.ok)
                                if preset.primerKgPerM2 > 0 { field("Primer / kg", "", \.pricePrimerPerKg, preset) }
                                field(preset.type == .sheet ? "Membrane / m²" : "Membrane / kg", "", \.priceMembranePerKg, preset)
                                field("Tape / m", "", \.priceTapePerM, preset)
                                field("Collar each", "", \.priceCollarEach, preset)
                                field("Screed / m²", "", \.priceScreedPerM2, preset)
                                field("Labour / m²", "", \.priceLabourPerM2, preset)
                            }
                        }
                    }
                    .padding(.horizontal, Theme.Space.m)
                    .padding(.vertical, Theme.Space.m)
                    .padding(.bottom, 40)
                }
            }
        }
        .navigationBarTitle(store.settings.presets.first(where: { $0.id == presetID })?.name ?? "Preset", displayMode: .inline)
    }

    private func field(_ title: String, _ unit: String, _ key: WritableKeyPath<MembranePreset, Double>, _ preset: MembranePreset) -> some View {
        NumberField(title: title, unit: unit, value: Binding(
            get: { preset[keyPath: key] },
            set: { newVal in
                var p = preset
                p[keyPath: key] = newVal
                store.updatePreset(p)
            }
        ))
    }
}
