//
//  CustomTabBar.swift
//  SealTight
//
//  Themed bottom navigation bar.
//

import SwiftUI

enum AppTab: Int, CaseIterable, Identifiable {
    case board, layers, test, reports, settings
    var id: Int { rawValue }

    var title: String {
        switch self {
        case .board:    return "Board"
        case .layers:   return "Layers"
        case .test:     return "Test"
        case .reports:  return "Reports"
        case .settings: return "Settings"
        }
    }

    var icon: String {
        switch self {
        case .board:    return "square.grid.2x2.fill"
        case .layers:   return "square.stack.3d.up.fill"
        case .test:     return "drop.fill"
        case .reports:  return "doc.text.fill"
        case .settings: return "gearshape.fill"
        }
    }
}

struct CustomTabBar: View {
    @Binding var selection: AppTab

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases) { tab in
                let isSel = selection == tab
                Button(action: {
                    Haptic.select()
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) { selection = tab }
                }) {
                    VStack(spacing: 4) {
                        Image(systemName: tab.icon)
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(isSel ? Theme.onPrimary : Theme.textMuted)
                            .frame(width: 44, height: 34)
                            .background(
                                ZStack { if isSel { Capsule().fill(Theme.hydroGradient) } }
                            )
                        Text(tab.title)
                            .font(Theme.caption(10))
                            .foregroundColor(isSel ? Theme.hydro : Theme.textMuted)
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding(.top, 8)
        .padding(.horizontal, 8)
        .padding(.bottom, 6)
        .background(
            Theme.bgDeep
                .opacity(0.96)
                .overlay(Rectangle().fill(Theme.divider).frame(height: 1), alignment: .top)
                .ignoresSafeArea(edges: .bottom)
        )
    }
}
