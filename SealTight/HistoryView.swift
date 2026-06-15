//
//  HistoryView.swift
//  SealTight
//
//  16 — History. Timeline of zone events: added / layered / dried /
//  flood-tested / tile-ready / leak.
//

import SwiftUI

struct HistoryView: View {
    @EnvironmentObject var store: AppStore

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: Theme.Space.s) {
                    if store.data.history.isEmpty {
                        Card { EmptyState(icon: "clock.arrow.circlepath", title: "No history yet", message: "Actions you take across zones will appear here.") }
                            .padding(.top, Theme.Space.m)
                    } else {
                        ForEach(Array(store.data.history.enumerated()), id: \.element.id) { idx, event in
                            eventRow(event, isLast: idx == store.data.history.count - 1)
                        }
                        Button(action: { store.clearHistory(); Haptic.warning() }) {
                            Text("Clear History").font(Theme.caption(13)).foregroundColor(Theme.fail)
                        }
                        .padding(.top, Theme.Space.m)
                    }
                }
                .padding(.horizontal, Theme.Space.m)
                .padding(.vertical, Theme.Space.m)
                .padding(.bottom, 40)
            }
        }
        .navigationBarTitle("History", displayMode: .inline)
    }

    private func eventRow(_ event: HistoryEvent, isLast: Bool) -> some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(spacing: 0) {
                ZStack {
                    Circle().fill(event.kind.color.opacity(0.18)).frame(width: 34, height: 34)
                    Image(systemName: event.kind.icon).font(.system(size: 14, weight: .bold)).foregroundColor(event.kind.color)
                }
                if !isLast {
                    Rectangle().fill(Theme.border).frame(width: 1.5, height: 26)
                }
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(event.text).font(Theme.body(14)).foregroundColor(Theme.text)
                Text(Fmt.dateTime(event.date)).font(Theme.caption(11)).foregroundColor(Theme.textMuted)
            }
            .padding(.top, 6)
            Spacer()
        }
    }
}
