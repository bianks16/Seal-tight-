//
//  RemindersView.swift
//  SealTight
//
//  17 — Reminders. Real local notifications: layer dried → next coat,
//  finish the flood test in N hours, don't tile until tested.
//

import SwiftUI

struct RemindersView: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var notifications: NotificationManager

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: Theme.Space.m) {
                    permissionCard

                    SectionHeader(title: "Scheduled (\(activeCount))", systemImage: "bell.fill")
                    let upcoming = store.data.reminders.sorted { $0.date < $1.date }
                    if upcoming.isEmpty {
                        Card { EmptyState(icon: "bell.slash", title: "No reminders", message: "Start a flood test or apply a layer to get timed reminders.") }
                    } else {
                        ForEach(upcoming) { reminder in
                            reminderRow(reminder)
                        }
                    }
                }
                .padding(.horizontal, Theme.Space.m)
                .padding(.vertical, Theme.Space.m)
                .padding(.bottom, 40)
            }
        }
        .navigationBarTitle("Reminders", displayMode: .inline)
        .onAppear { notifications.refreshStatus() }
    }

    private var activeCount: Int { store.data.reminders.filter { $0.enabled }.count }

    private var permissionCard: some View {
        Card {
            HStack(spacing: 12) {
                Image(systemName: notifications.authorized ? "bell.badge.fill" : "bell.slash.fill")
                    .font(.system(size: 22)).foregroundColor(notifications.authorized ? Theme.ok : Theme.warm)
                VStack(alignment: .leading, spacing: 2) {
                    Text(notifications.authorized ? "Notifications on" : "Notifications off")
                        .font(Theme.heading(15)).foregroundColor(Theme.text)
                    Text(notifications.authorized ? "Timed reminders will alert you." : "Enable to receive cure & flood-test alerts.")
                        .font(Theme.caption(12)).foregroundColor(Theme.textSecond)
                }
                Spacer()
                if !notifications.authorized {
                    Button(action: { notifications.requestAuthorization { _ in store.resyncReminders() } }) {
                        Text("Enable").font(Theme.caption(13)).foregroundColor(Theme.onPrimary)
                            .padding(.horizontal, 14).padding(.vertical, 8)
                            .background(Capsule().fill(Theme.hydroGradient))
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
        }
    }

    private func reminderRow(_ reminder: Reminder) -> some View {
        Card(padding: 14) {
            HStack(spacing: 12) {
                ZStack {
                    Circle().fill(Theme.hydro.opacity(0.16)).frame(width: 38, height: 38)
                    Image(systemName: reminder.kind.icon).font(.system(size: 16, weight: .bold)).foregroundColor(Theme.hydro)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(reminder.title).font(Theme.body(14)).foregroundColor(Theme.text)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("\(Fmt.dateTime(reminder.date)) · \(Fmt.relative(to: reminder.date))")
                        .font(Theme.caption(11)).foregroundColor(reminder.date < Date() ? Theme.fail : Theme.textMuted)
                }
                Spacer()
                Toggle("", isOn: Binding(
                    get: { reminder.enabled },
                    set: { _ in store.toggleReminder(reminder) }
                ))
                .labelsHidden()
            }
            .contentShape(Rectangle())
        }
        .overlay(
            Button(action: { store.deleteReminder(reminder); Haptic.warning() }) {
                Image(systemName: "xmark.circle.fill").font(.system(size: 18)).foregroundColor(Theme.textMuted)
            }
            .buttonStyle(PlainButtonStyle())
            .padding(8),
            alignment: .topTrailing
        )
    }
}
