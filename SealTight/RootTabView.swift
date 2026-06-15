//
//  RootTabView.swift
//  SealTight
//
//  Main app shell: tab-driven content with a custom bottom bar.
//

import SwiftUI

struct RootTabView: View {
    @EnvironmentObject var store: AppStore
    @State private var tab: AppTab = .board

    var body: some View {
        ZStack(alignment: .bottom) {
            Theme.bg.ignoresSafeArea()

            Group {
                switch tab {
                case .board:    SealBoardView()
                case .layers:   LayersHubView()
                case .test:     TestHubView()
                case .reports:  ReportsView()
                case .settings: SettingsView()
                }
            }
            .padding(.bottom, 64)
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            CustomTabBar(selection: $tab)
        }
        .onAppear { NotificationManager.shared.refreshStatus() }
    }
}
