//
//  Components.swift
//  SealTight
//
//  Reusable UI building blocks: haptics, buttons, cards, chips, badges,
//  field rows, and the waterproofing cross-section renderer.
//

import SwiftUI

// MARK: - Haptics

enum Haptic {
    static func tap()     { UIImpactFeedbackGenerator(style: .medium).impactOccurred() }
    static func light()   { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    static func select()  { UISelectionFeedbackGenerator().selectionChanged() }
    static func success() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
    static func warning() { UINotificationFeedbackGenerator().notificationOccurred(.warning) }
    static func error()   { UINotificationFeedbackGenerator().notificationOccurred(.error) }
}

// MARK: - Buttons

struct PrimaryButton: View {
    let title: String
    var systemImage: String? = nil
    var enabled: Bool = true
    var gradient: LinearGradient = Theme.primaryGradient
    let action: () -> Void
    @State private var pressed = false

    var body: some View {
        Button(action: {
            guard enabled else { Haptic.warning(); return }
            Haptic.tap(); action()
        }) {
            HStack(spacing: 8) {
                if let s = systemImage { Image(systemName: s).font(.system(size: 15, weight: .bold)) }
                Text(title).font(Theme.heading(16))
            }
            .foregroundColor(Theme.onPrimary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(RoundedRectangle(cornerRadius: Theme.Radius.m).fill(gradient))
            .shadow(color: Theme.blueGlow, radius: pressed ? 4 : 12, x: 0, y: 4)
            .opacity(enabled ? 1 : 0.4)
            .scaleEffect(pressed ? 0.97 : 1)
        }
        .buttonStyle(PlainButtonStyle())
        .simultaneousGesture(DragGesture(minimumDistance: 0)
            .onChanged { _ in withAnimation(.easeOut(duration: 0.12)) { pressed = true } }
            .onEnded { _ in withAnimation(.easeOut(duration: 0.18)) { pressed = false } })
    }
}

struct SecondaryButton: View {
    let title: String
    var systemImage: String? = nil
    let action: () -> Void
    @State private var pressed = false

    var body: some View {
        Button(action: { Haptic.light(); action() }) {
            HStack(spacing: 8) {
                if let s = systemImage { Image(systemName: s).font(.system(size: 15, weight: .semibold)) }
                Text(title).font(Theme.heading(16))
            }
            .foregroundColor(Theme.onSecondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: Theme.Radius.m)
                    .fill(Theme.card)
                    .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m).stroke(Theme.border, lineWidth: 1))
            )
            .scaleEffect(pressed ? 0.97 : 1)
        }
        .buttonStyle(PlainButtonStyle())
        .simultaneousGesture(DragGesture(minimumDistance: 0)
            .onChanged { _ in withAnimation(.easeOut(duration: 0.12)) { pressed = true } }
            .onEnded { _ in withAnimation(.easeOut(duration: 0.18)) { pressed = false } })
    }
}

struct DangerButton: View {
    let title: String
    var systemImage: String? = nil
    let action: () -> Void

    var body: some View {
        Button(action: { Haptic.warning(); action() }) {
            HStack(spacing: 8) {
                if let s = systemImage { Image(systemName: s).font(.system(size: 15, weight: .bold)) }
                Text(title).font(Theme.heading(16))
            }
            .foregroundColor(Theme.onDanger)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(RoundedRectangle(cornerRadius: Theme.Radius.m).fill(Theme.fail))
        }
        .buttonStyle(PlainButtonStyle())
    }
}

/// Small pill icon button used in toolbars / cards.
struct IconPill: View {
    let systemImage: String
    var tint: Color = Theme.primary
    let action: () -> Void
    var body: some View {
        Button(action: { Haptic.light(); action() }) {
            Image(systemName: systemImage)
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(tint)
                .frame(width: 38, height: 38)
                .background(Circle().fill(tint.opacity(0.16)))
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Card container

struct Card<Content: View>: View {
    var padding: CGFloat = Theme.Space.m
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: Theme.Radius.l)
                    .fill(Theme.card)
                    .overlay(RoundedRectangle(cornerRadius: Theme.Radius.l).stroke(Theme.border, lineWidth: 1))
            )
            .shadow(color: Theme.shadow.opacity(0.35), radius: 10, x: 0, y: 6)
    }
}

// MARK: - Section header

struct SectionHeader: View {
    let title: String
    var systemImage: String? = nil
    var accent: Color = Theme.hydro
    var trailing: AnyView? = nil

    var body: some View {
        HStack(spacing: 8) {
            if let s = systemImage {
                Image(systemName: s).font(.system(size: 14, weight: .bold)).foregroundColor(accent)
            }
            Text(title).font(Theme.heading(15)).foregroundColor(Theme.text)
            Spacer()
            if let trailing = trailing { trailing }
        }
    }
}

// MARK: - Status badge

struct StatusBadge: View {
    let text: String
    let color: Color
    var systemImage: String? = nil

    var body: some View {
        HStack(spacing: 5) {
            if let s = systemImage { Image(systemName: s).font(.system(size: 10, weight: .bold)) }
            Text(text).font(Theme.caption(11.5))
        }
        .foregroundColor(color)
        .padding(.horizontal, 9).padding(.vertical, 5)
        .background(Capsule().fill(color.opacity(0.16)))
        .overlay(Capsule().stroke(color.opacity(0.4), lineWidth: 1))
    }
}

// MARK: - Chip (selectable)

struct Chip: View {
    let title: String
    var systemImage: String? = nil
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: { Haptic.select(); action() }) {
            HStack(spacing: 6) {
                if let s = systemImage { Image(systemName: s).font(.system(size: 12, weight: .bold)) }
                Text(title).font(Theme.caption(13))
            }
            .foregroundColor(selected ? Theme.onPrimary : Theme.textSecond)
            .padding(.horizontal, 14).padding(.vertical, 9)
            .background(
                ZStack {
                    Capsule().fill(Theme.card)
                    if selected { Capsule().fill(Theme.hydroGradient) }
                }
            )
            .overlay(Capsule().stroke(selected ? Color.clear : Theme.border, lineWidth: 1))
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Stat pill

struct StatPill: View {
    let value: String
    let label: String
    var accent: Color = Theme.hydro
    var systemImage: String? = nil

    var body: some View {
        VStack(spacing: 4) {
            if let s = systemImage {
                Image(systemName: s).font(.system(size: 13, weight: .bold)).foregroundColor(accent)
            }
            Text(value).font(Theme.numeric(17)).foregroundColor(Theme.text)
            Text(label).font(Theme.caption(10.5)).foregroundColor(Theme.textMuted)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.m).fill(Theme.bgSoft))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m).stroke(Theme.border, lineWidth: 1))
    }
}

// MARK: - Labelled field row (numeric input)

struct NumberField: View {
    let title: String
    var unit: String = ""
    @Binding var value: Double
    var systemImage: String? = nil

    var body: some View {
        HStack(spacing: 10) {
            if let s = systemImage {
                Image(systemName: s).font(.system(size: 14, weight: .semibold))
                    .foregroundColor(Theme.hydro).frame(width: 22)
            }
            Text(title).font(Theme.body(15)).foregroundColor(Theme.textSecond)
            Spacer()
            TextField("0", text: Binding(
                get: { value == 0 ? "" : Fmt.number(value, 2) },
                set: { value = Double($0.replacingOccurrences(of: ",", with: ".")) ?? 0 }
            ))
            .keyboardType(.decimalPad)
            .multilineTextAlignment(.trailing)
            .font(Theme.numeric(16))
            .foregroundColor(Theme.text)
            .frame(width: 90)
            if !unit.isEmpty {
                Text(unit).font(Theme.caption(13)).foregroundColor(Theme.textMuted).frame(width: 26, alignment: .leading)
            }
        }
        .padding(.vertical, 12).padding(.horizontal, Theme.Space.m)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.m).fill(Theme.bgSoft))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m).stroke(Theme.border, lineWidth: 1))
    }
}

struct TextFieldRow: View {
    let title: String
    var placeholder: String = ""
    @Binding var text: String
    var systemImage: String? = nil

    var body: some View {
        HStack(spacing: 10) {
            if let s = systemImage {
                Image(systemName: s).font(.system(size: 14, weight: .semibold))
                    .foregroundColor(Theme.hydro).frame(width: 22)
            }
            Text(title).font(Theme.body(15)).foregroundColor(Theme.textSecond)
            Spacer()
            TextField(placeholder, text: $text)
                .multilineTextAlignment(.trailing)
                .font(Theme.body(15)).foregroundColor(Theme.text)
        }
        .padding(.vertical, 12).padding(.horizontal, Theme.Space.m)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.m).fill(Theme.bgSoft))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m).stroke(Theme.border, lineWidth: 1))
    }
}

// MARK: - Stepper row

struct StepperRow: View {
    let title: String
    var systemImage: String? = nil
    @Binding var value: Int
    var range: ClosedRange<Int> = 0...20
    var accent: Color = Theme.hydro

    var body: some View {
        HStack(spacing: 12) {
            if let s = systemImage {
                Image(systemName: s).font(.system(size: 15, weight: .semibold))
                    .foregroundColor(accent).frame(width: 24)
            }
            Text(title).font(Theme.body(15)).foregroundColor(Theme.text)
            Spacer()
            HStack(spacing: 14) {
                stepButton("minus") { if value > range.lowerBound { value -= 1; Haptic.light() } }
                Text("\(value)").font(Theme.numeric(17)).foregroundColor(Theme.text).frame(minWidth: 26)
                stepButton("plus") { if value < range.upperBound { value += 1; Haptic.light() } }
            }
        }
        .padding(.vertical, 10).padding(.horizontal, Theme.Space.m)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.m).fill(Theme.bgSoft))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m).stroke(Theme.border, lineWidth: 1))
    }

    private func stepButton(_ icon: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: 13, weight: .bold)).foregroundColor(accent)
                .frame(width: 32, height: 32)
                .background(Circle().fill(accent.opacity(0.16)))
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Check toggle row

struct CheckRow: View {
    let title: String
    var subtitle: String? = nil
    var systemImage: String? = nil
    @Binding var on: Bool
    var onColor: Color = Theme.ok

    var body: some View {
        Button(action: { withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { on.toggle() }; Haptic.select() }) {
            HStack(spacing: 12) {
                if let s = systemImage {
                    Image(systemName: s).font(.system(size: 15, weight: .semibold))
                        .foregroundColor(on ? onColor : Theme.textMuted).frame(width: 24)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(Theme.body(15)).foregroundColor(Theme.text)
                    if let sub = subtitle {
                        Text(sub).font(Theme.caption(11.5)).foregroundColor(Theme.textMuted)
                    }
                }
                Spacer()
                Image(systemName: on ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22))
                    .foregroundColor(on ? onColor : Theme.textMuted)
                    .scaleEffect(on ? 1.0 : 0.95)
            }
            .padding(.vertical, 11).padding(.horizontal, Theme.Space.m)
            .background(RoundedRectangle(cornerRadius: Theme.Radius.m).fill(Theme.bgSoft))
            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m).stroke(on ? onColor.opacity(0.4) : Theme.border, lineWidth: 1))
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Empty state

struct EmptyState: View {
    let icon: String
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 44, weight: .light))
                .foregroundColor(Theme.hydro.opacity(0.7))
            Text(title).font(Theme.heading(17)).foregroundColor(Theme.text)
            Text(message).font(Theme.body(14)).foregroundColor(Theme.textSecond)
                .multilineTextAlignment(.center)
        }
        .padding(Theme.Space.xl)
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Screen scaffold

struct ScreenScaffold<Content: View>: View {
    let title: String
    var subtitle: String? = nil
    @ViewBuilder var content: () -> Content

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: Theme.Space.m) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(title).font(Theme.title(26)).foregroundColor(Theme.text)
                        if let sub = subtitle {
                            Text(sub).font(Theme.body(14)).foregroundColor(Theme.textSecond)
                        }
                    }
                    .padding(.top, Theme.Space.s)
                    content()
                }
                .padding(.horizontal, Theme.Space.m)
                .padding(.bottom, 90)
            }
        }
    }
}

// MARK: - Waterproofing cross-section renderer

/// Draws the layer cake in section: floor band of layers + a wall turn-up on the left.
struct LayerCrossSection: View {
    let layers: [Layer]
    var turnUp: Double = 200          // mm
    var showWater: Bool = false
    var animateWater: Bool = false

    @State private var waterLevel: CGFloat = 0

    var body: some View {
        GeometryReader { geo in
            let ordered = layers.sorted { $0.order < $1.order }
            let w = geo.size.width
            let h = geo.size.height
            let wallWidth = w * 0.13
            let baseY = h * 0.86
            let layerThickness: CGFloat = min(18, (baseY - h * 0.30) / CGFloat(max(ordered.count, 1)))

            ZStack(alignment: .bottomLeading) {
                // substrate
                Path { p in
                    p.move(to: CGPoint(x: 0, y: baseY))
                    p.addLine(to: CGPoint(x: w, y: baseY))
                    p.addLine(to: CGPoint(x: w, y: h))
                    p.addLine(to: CGPoint(x: 0, y: h))
                    p.closeSubpath()
                }
                .fill(Theme.cardHi)

                // each layer: floor strip + wall turn-up
                ForEach(Array(ordered.enumerated()), id: \.element.id) { idx, layer in
                    let y = baseY - CGFloat(idx + 1) * layerThickness
                    let wallHeight = CGFloat(min(turnUp / 2000.0, 1.0)) * (baseY - h * 0.10)
                    layerShape(y: y, thickness: layerThickness, wallWidth: wallWidth,
                               wallHeight: wallHeight, totalW: w, baseY: baseY)
                        .fill(layer.kind.color.opacity(layer.appliedAt == nil ? 0.30 : 0.92))
                        .overlay(
                            layerShape(y: y, thickness: layerThickness, wallWidth: wallWidth,
                                       wallHeight: wallHeight, totalW: w, baseY: baseY)
                                .stroke(layer.kind.color.opacity(0.5), lineWidth: 0.5)
                        )
                }

                // flood-test water
                if showWater {
                    let topLayerY = baseY - CGFloat(ordered.count) * layerThickness
                    Rectangle()
                        .fill(Theme.waterGradient)
                        .frame(width: w, height: (animateWater ? waterLevel : 1.0) * (topLayerY - h * 0.16))
                        .offset(y: 0)
                        .position(x: w / 2, y: topLayerY - ((animateWater ? waterLevel : 1.0) * (topLayerY - h * 0.16)) / 2)
                        .allowsHitTesting(false)
                }

                // risk markers on the inner corner & at the drain
                Circle().fill(Theme.risk)
                    .frame(width: 8, height: 8)
                    .position(x: wallWidth + 4, y: baseY - 4)
                Circle().fill(Theme.risk)
                    .frame(width: 8, height: 8)
                    .position(x: w * 0.7, y: baseY - 2)
            }
            .onAppear {
                guard animateWater else { return }
                withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) {
                    waterLevel = 1.0
                }
            }
            .onDisappear { waterLevel = 0 }
        }
    }

    private func layerShape(y: CGFloat, thickness: CGFloat, wallWidth: CGFloat,
                            wallHeight: CGFloat, totalW: CGFloat, baseY: CGFloat) -> Path {
        Path { p in
            // floor strip
            p.addRect(CGRect(x: wallWidth, y: y, width: totalW - wallWidth, height: thickness))
            // wall turn-up (left riser)
            p.addRect(CGRect(x: wallWidth - thickness, y: y - wallHeight, width: thickness, height: wallHeight + thickness))
        }
    }
}
