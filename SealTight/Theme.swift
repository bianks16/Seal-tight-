//
//  Theme.swift
//  SealTight
//
//  Centralised design system: colours, spacing, radii, typography, formatters.
//  iOS 14 safe — no native hex Color, no .formatted(), no Material.
//

import SwiftUI

// MARK: - Hex colour helpers (iOS 14 compatible)

extension UIColor {
    convenience init(hex: UInt, alpha: Double = 1.0) {
        let r = CGFloat((hex & 0xFF0000) >> 16) / 255.0
        let g = CGFloat((hex & 0x00FF00) >> 8) / 255.0
        let b = CGFloat(hex & 0x0000FF) / 255.0
        self.init(red: r, green: g, blue: b, alpha: CGFloat(alpha))
    }
}

extension Color {
    init(hex: UInt, alpha: Double = 1.0) {
        self = Color(UIColor(hex: hex, alpha: alpha))
    }

    /// Resolves a different colour depending on the active interface style.
    static func dynamic(light: UInt, dark: UInt) -> Color {
        Color(UIColor { trait in
            trait.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light)
        })
    }
}

// MARK: - Theme namespace

enum Theme {

    // Backgrounds (deep-blue dark dominant, light counterparts for theme switch)
    static let bg     = Color.dynamic(light: 0xEAF1FB, dark: 0x0C1622)
    static let bgDeep = Color.dynamic(light: 0xDDE8F6, dark: 0x07101A)
    static let bgSoft = Color.dynamic(light: 0xF4F8FE, dark: 0x122031)

    // Cards & lines
    static let card     = Color.dynamic(light: 0xFFFFFF, dark: 0x16263A)
    static let cardHi   = Color.dynamic(light: 0xF0F5FD, dark: 0x1F3349)
    static let border   = Color.dynamic(light: 0xCFDDF0, dark: 0x2A405C)
    static let divider  = Color(hex: 0x5EEAD4, alpha: 0.10)

    // Primary — tool blue
    static let primary       = Color(hex: 0x2A6FEA)
    static let primaryActive = Color(hex: 0x1B56CC)
    static let primaryHi     = Color(hex: 0x689CF4)

    // Hydro / turquoise — the membrane & water accent
    static let hydro   = Color(hex: 0x14B8A6)
    static let hydroHi = Color(hex: 0x5EEAD4)

    // Leak-risk orange
    static let risk    = Color(hex: 0xF97316)
    static let riskHi  = Color(hex: 0xFBA862)

    // Warm attention
    static let warm    = Color(hex: 0xF5B400)

    // Status palette
    static let ok      = Color(hex: 0x22C55E)   // passed / dry
    static let working = Color(hex: 0x2A6FEA)   // in work
    static let testing = Color(hex: 0xF5B400)   // test running / attention
    static let fail    = Color(hex: 0xEF4444)   // leak / failed

    // Text
    static let text       = Color.dynamic(light: 0x14222F, dark: 0xE8F1FE)
    static let textSecond = Color.dynamic(light: 0x5A6A82, dark: 0xA6BAD6)
    static let textMuted  = Color.dynamic(light: 0x8C99AE, dark: 0x647698)

    // Button label colours
    static let onPrimary   = Color(hex: 0x0C1622)
    static let onSecondary = Color.dynamic(light: 0x14222F, dark: 0xDBE8FB)
    static let onDanger    = Color.white

    // Glows & shadows
    static let blueGlow  = Color(red: 42/255, green: 111/255, blue: 234/255).opacity(0.36)
    static let hydroGlow = Color(red: 20/255, green: 184/255, blue: 166/255).opacity(0.30)
    static let water     = Color(red: 94/255, green: 234/255, blue: 212/255).opacity(0.20)
    static let shadow    = Color.black.opacity(0.72)

    // Gradients
    static var background: LinearGradient {
        LinearGradient(colors: [bgDeep, bg, bgSoft], startPoint: .top, endPoint: .bottom)
    }
    static var primaryGradient: LinearGradient {
        LinearGradient(colors: [primaryHi, primary, primaryActive],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    static var hydroGradient: LinearGradient {
        LinearGradient(colors: [hydroHi, hydro], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    static var riskGradient: LinearGradient {
        LinearGradient(colors: [riskHi, risk], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    static var waterGradient: LinearGradient {
        LinearGradient(colors: [hydroHi.opacity(0.55), hydro.opacity(0.30), primary.opacity(0.18)],
                       startPoint: .top, endPoint: .bottom)
    }

    // Spacing
    enum Space {
        static let xs: CGFloat = 6
        static let s: CGFloat  = 10
        static let m: CGFloat  = 16
        static let l: CGFloat  = 22
        static let xl: CGFloat = 32
    }

    // Corner radii
    enum Radius {
        static let s: CGFloat    = 10
        static let m: CGFloat    = 16
        static let l: CGFloat    = 22
        static let pill: CGFloat = 100
    }

    // Typography (rounded, iOS 14 safe)
    static func title(_ size: CGFloat = 27) -> Font  { .system(size: size, weight: .heavy,    design: .rounded) }
    static func heading(_ size: CGFloat = 18) -> Font { .system(size: size, weight: .semibold, design: .rounded) }
    static func body(_ size: CGFloat = 15) -> Font   { .system(size: size, weight: .regular,  design: .rounded) }
    static func caption(_ size: CGFloat = 12) -> Font { .system(size: size, weight: .medium,   design: .rounded) }
    static func numeric(_ size: CGFloat = 16, weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }
}

// MARK: - Formatters (cached, iOS 14 safe — no .formatted())

enum Fmt {
    private static let decimal: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.maximumFractionDigits = 2
        f.minimumFractionDigits = 0
        return f
    }()

    private static let dayTime: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "d MMM, HH:mm"
        return f
    }()

    private static let dayOnly: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "d MMM yyyy"
        return f
    }()

    static func number(_ value: Double, _ digits: Int = 2) -> String {
        decimal.maximumFractionDigits = digits
        return decimal.string(from: NSNumber(value: value)) ?? "0"
    }

    static func area(_ value: Double)  -> String { number(value, 2) + " m²" }
    static func meters(_ value: Double) -> String { number(value, 2) + " m" }
    static func mm(_ value: Double)    -> String { number(value, 0) + " mm" }
    static func kg(_ value: Double)    -> String { number(value, value < 100 ? 2 : 1) + " kg" }
    static func percent(_ value: Double, digits: Int = 1) -> String { number(value, digits) + "%" }
    static func hours(_ value: Double) -> String { number(value, value < 10 ? 1 : 0) + " h" }
    static func money(_ value: Double, currency: String) -> String { currency + number(value, value < 100 ? 2 : 0) }

    static func dateTime(_ date: Date) -> String { dayTime.string(from: date) }
    static func date(_ date: Date)     -> String { dayOnly.string(from: date) }

    /// "in 3h 20m" / "2h ago" relative description.
    static func relative(to date: Date, now: Date = Date()) -> String {
        let secs = date.timeIntervalSince(now)
        let future = secs >= 0
        let abs = Swift.abs(secs)
        let h = Int(abs) / 3600
        let m = (Int(abs) % 3600) / 60
        let body: String
        if h > 0 { body = "\(h)h \(m)m" } else { body = "\(m)m" }
        return future ? "in \(body)" : "\(body) ago"
    }
}
