//
//  SealBackground.swift
//  SealTight
//
//  Ambient deep-blue backdrop with slow turquoise "membrane" waves.
//  All loops reset on disappear to avoid leaks.
//

import SwiftUI

struct SealBackground: View {
    var animated: Bool = true

    @State private var phase: CGFloat = 0
    @State private var glow: CGFloat = 0
    @State private var isVisible = true

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            // soft turquoise glow blob
            Circle()
                .fill(Theme.hydro.opacity(0.12))
                .frame(width: 320, height: 320)
                .blur(radius: 80)
                .offset(x: -90, y: -220)
                .scaleEffect(1 + glow * 0.12)

            Circle()
                .fill(Theme.primary.opacity(0.14))
                .frame(width: 300, height: 300)
                .blur(radius: 90)
                .offset(x: 120, y: 260)
                .scaleEffect(1 + glow * 0.10)

            // layered waves near the bottom
            ForEach(0..<3) { i in
                Wave(phase: phase + CGFloat(i) * 0.7, amplitude: 10 + CGFloat(i) * 4, baseline: 0.86 + CGFloat(i) * 0.04)
                    .stroke(Theme.hydro.opacity(0.10 - Double(i) * 0.02), lineWidth: 1.5)
            }
            .ignoresSafeArea()
        }
        .onAppear {
            isVisible = true
            guard animated else { return }
            withAnimation(.linear(duration: 6).repeatForever(autoreverses: false)) { phase = .pi * 2 }
            withAnimation(.easeInOut(duration: 4).repeatForever(autoreverses: true)) { glow = 1 }
        }
        .onDisappear {
            isVisible = false
            phase = 0
            glow = 0
        }
    }
}

struct Wave: Shape {
    var phase: CGFloat
    var amplitude: CGFloat
    var baseline: CGFloat   // fraction of height

    var animatableData: CGFloat {
        get { phase }
        set { phase = newValue }
    }

    func path(in rect: CGRect) -> Path {
        var p = Path()
        let midY = rect.height * baseline
        p.move(to: CGPoint(x: 0, y: midY))
        let step: CGFloat = 6
        var x: CGFloat = 0
        while x <= rect.width {
            let relative = x / rect.width
            let y = midY + sin(relative * .pi * 4 + phase) * amplitude
            p.addLine(to: CGPoint(x: x, y: y))
            x += step
        }
        return p
    }
}
