//
//  SealTightApp.swift
//  SealTight
//
//  App entry point: injects shared state, applies the persisted theme,
//  configures UIKit chrome, flushes data on background.
//

import SwiftUI

@main
struct SealTightApp: App {
    @StateObject private var store = AppStore()
    @StateObject private var notifications = NotificationManager.shared
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("appearance") private var appearanceRaw = AppAppearance.dark.rawValue

    private var appearance: AppAppearance { AppAppearance(rawValue: appearanceRaw) ?? .dark }

    init() { Self.configureChrome() }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(notifications)
                .preferredColorScheme(appearance.colorScheme)
        }
        .onChange(of: scenePhase) { phase in
            if phase != .active { store.flush() }
            if phase == .active { notifications.refreshStatus() }
        }
    }

    private static func configureChrome() {
        UITableView.appearance().backgroundColor = .clear
        UITableViewCell.appearance().backgroundColor = .clear
        UIScrollView.appearance().keyboardDismissMode = .interactive
        UISwitch.appearance().onTintColor = UIColor(hex: 0x14B8A6)   // hydro tint for all toggles

        let nav = UINavigationBarAppearance()
        nav.configureWithTransparentBackground()
        nav.backgroundColor = UIColor(hex: 0x07101A, alpha: 0.85)
        nav.titleTextAttributes = [.foregroundColor: UIColor(hex: 0xE8F1FE)]
        nav.largeTitleTextAttributes = [.foregroundColor: UIColor(hex: 0xE8F1FE)]
        UINavigationBar.appearance().standardAppearance = nav
        UINavigationBar.appearance().scrollEdgeAppearance = nav
        UINavigationBar.appearance().compactAppearance = nav
        UINavigationBar.appearance().tintColor = UIColor(hex: 0x2A6FEA)
    }
}
