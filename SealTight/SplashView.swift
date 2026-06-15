//
//  SplashView.swift
//  SealTight
//
//  Thematic launch: a turquoise membrane spreads across the floor and turns up
//  the wall, a blue flood-test water layer rises over it, then the logo + title
//  spring in. Single Timer coordinator; all loops reset on disappear.
//

import SwiftUI

struct SplashView: View {
    let onFinish: () -> Void

    // staged-reveal flags
    @State private var showBackdrop = false
    @State private var membraneProgress: CGFloat = 0   // 0 → 1 spread
    @State private var waterProgress: CGFloat = 0       // 0 → 1 rise
    @State private var showLogo = false
    @State private var showTitle = false
    @State private var exiting = false

    // looping flags
    @State private var glowPulse: CGFloat = 0
    @State private var shimmer: CGFloat = 0
    @State private var ripple: CGFloat = 0

    // coordinator
    @State private var isVisible = true
    @State private var elapsed: Double = 0
    @State private var timer: Timer?

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height

            ZStack {
                // ---- Layer 1: background gradient + breathing glow ----
                Theme.background.ignoresSafeArea()
                Circle()
                    .fill(Theme.hydro.opacity(0.18))
                    .frame(width: 360, height: 360)
                    .blur(radius: 90)
                    .scaleEffect(1 + glowPulse * 0.18)
                    .offset(y: -h * 0.12)
                    .opacity(showBackdrop ? 1 : 0)

                // ---- Layer 2: membrane spreading across floor + wall turn-up ----
                MembraneShape(progress: membraneProgress)
                    .fill(Theme.hydroGradient)
                    .overlay(
                        // shimmer sweep along the membrane
                        MembraneShape(progress: membraneProgress)
                            .fill(
                                LinearGradient(colors: [.clear, Theme.hydroHi.opacity(0.6), .clear],
                                               startPoint: .leading, endPoint: .trailing)
                            )
                            .mask(
                                Rectangle()
                                    .frame(width: w * 0.4)
                                    .offset(x: -w * 0.5 + shimmer * w)
                            )
                    )
                    .ignoresSafeArea()

                // ---- Layer 3: flood-test water rising over the membrane ----
                WaterShape(level: waterProgress, ripple: ripple)
                    .fill(Theme.waterGradient)
                    .ignoresSafeArea()
                    .opacity(0.92)

                // ---- Layer 4: logo + title ----
                VStack(spacing: 16) {
                    LogoMark(pulse: glowPulse)
                        .frame(width: 108, height: 108)
                        .scaleEffect(showLogo ? (exiting ? 1.6 : 1) : 0.5)
                        .opacity(showLogo ? (exiting ? 0 : 1) : 0)

                    VStack(spacing: 8) {
                        Text("SEAL TIGHT")
                            .font(.system(size: 32, weight: .heavy, design: .rounded))
                            .foregroundColor(Theme.text)
                            .tracking(2)
                        Text("Seal it. Test it. Trust it.")
                            .font(Theme.body(15))
                            .foregroundColor(Theme.hydroHi)
                    }
                    .opacity(showTitle ? (exiting ? 0 : 1) : 0)
                    .offset(y: showTitle ? 0 : 14)
                }
                .offset(y: -h * 0.04)
            }
        }
        .onAppear { start() }
        .onDisappear { teardown() }
    }

    // MARK: - Coordinator

    private func start() {
        isVisible = true
        // looping animations
        withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) { glowPulse = 1 }
        withAnimation(.linear(duration: 1.6).repeatForever(autoreverses: false)) { shimmer = 1 }
        withAnimation(.easeInOut(duration: 2.0).repeatForever(autoreverses: true)) { ripple = 1 }

        elapsed = 0
        let t = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { _ in
            elapsed += 0.05
            tick()
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    private func tick() {
        guard isVisible else { return }
        if elapsed >= 0.1 && !showBackdrop {
            withAnimation(.easeOut(duration: 0.6)) { showBackdrop = true }
        }
        if elapsed >= 0.5 && membraneProgress == 0 {
            withAnimation(.easeInOut(duration: 1.1)) { membraneProgress = 1 }
        }
        if elapsed >= 1.2 && waterProgress == 0 {
            withAnimation(.easeInOut(duration: 1.0)) { waterProgress = 1 }
        }
        if elapsed >= 1.5 && !showLogo {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.6)) { showLogo = true }
        }
        if elapsed >= 1.9 && !showTitle {
            withAnimation(.spring(response: 0.55, dampingFraction: 0.7)) { showTitle = true }
        }
        if elapsed >= 2.6 && !exiting {
            withAnimation(.easeIn(duration: 0.45)) { exiting = true }
        }
        if elapsed >= 3.05 {
            timer?.invalidate(); timer = nil
            onFinish()
        }
    }

    private func teardown() {
        isVisible = false
        timer?.invalidate(); timer = nil
        // reset every animation flag to prevent leaks
        showBackdrop = false
        membraneProgress = 0
        waterProgress = 0
        showLogo = false
        showTitle = false
        exiting = false
        glowPulse = 0
        shimmer = 0
        ripple = 0
    }
}

// MARK: - Logo mark

struct LogoMark: View {
    var pulse: CGFloat = 0

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 26)
                .fill(Theme.card)
                .overlay(RoundedRectangle(cornerRadius: 26).stroke(Theme.hydro.opacity(0.5), lineWidth: 1.5))
                .shadow(color: Theme.hydroGlow, radius: 18 + pulse * 8)

            // shield with a water drop
            Image(systemName: "shield.fill")
                .font(.system(size: 46, weight: .bold))
                .foregroundColor(Theme.primary)
            Image(systemName: "drop.fill")
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(Theme.hydroHi)
                .offset(y: 2)
        }
    }
}

// MARK: - Membrane shape (floor spread + wall turn-up)

private struct MembraneShape: Shape {
    var progress: CGFloat   // 0…1

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func path(in rect: CGRect) -> Path {
        var p = Path()
        let floorY = rect.height * 0.74
        let floorTopY = floorY - 26
        let spread = rect.width * progress
        // wall turn-up height grows with progress
        let wallH = (rect.height * 0.34) * progress
        let wallW: CGFloat = 26

        // floor slab spreading from left
        p.addRect(CGRect(x: 0, y: floorTopY, width: spread, height: rect.height - floorTopY))
        // wall riser on the left
        if progress > 0.2 {
            p.addRect(CGRect(x: 0, y: floorTopY - wallH, width: wallW, height: wallH + 26))
        }
        return p
    }
}

// MARK: - Water shape (rising flood test)

private struct WaterShape: Shape {
    var level: CGFloat      // 0…1
    var ripple: CGFloat

    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(level, ripple) }
        set { level = newValue.first; ripple = newValue.second }
    }

    func path(in rect: CGRect) -> Path {
        var p = Path()
        let floorY = rect.height * 0.74 - 26
        let maxRise = rect.height * 0.20
        let topY = floorY - maxRise * level
        guard level > 0 else { return p }

        p.move(to: CGPoint(x: 0, y: topY))
        let amp: CGFloat = 5
        let step: CGFloat = 6
        var x: CGFloat = 0
        while x <= rect.width {
            let rel = x / rect.width
            let y = topY + sin(rel * .pi * 6 + ripple * .pi * 2) * amp
            p.addLine(to: CGPoint(x: x, y: y))
            x += step
        }
        p.addLine(to: CGPoint(x: rect.width, y: floorY))
        p.addLine(to: CGPoint(x: 0, y: floorY))
        p.closeSubpath()
        return p
    }
}
