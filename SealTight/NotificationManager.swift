//
//  NotificationManager.swift
//  SealTight
//
//  Thin wrapper over UNUserNotificationCenter for real local reminders.
//

import UserNotifications
import SwiftUI

final class NotificationManager: ObservableObject {
    static let shared = NotificationManager()

    @Published var authorized: Bool = false

    private init() { refreshStatus() }

    func refreshStatus() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                self.authorized = settings.authorizationStatus == .authorized
                    || settings.authorizationStatus == .provisional
            }
        }
    }

    func requestAuthorization(_ completion: ((Bool) -> Void)? = nil) {
        UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .badge, .sound]) { granted, _ in
                DispatchQueue.main.async {
                    self.authorized = granted
                    completion?(granted)
                }
            }
    }

    func schedule(_ reminder: Reminder) {
        guard reminder.enabled, reminder.date > Date() else { return }
        let content = UNMutableNotificationContent()
        content.title = reminder.kind.title
        content.body = reminder.title
        content.sound = .default

        let comps = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute], from: reminder.date)
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        let request = UNNotificationRequest(identifier: reminder.id.uuidString,
                                            content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request, withCompletionHandler: nil)
    }

    func cancel(_ reminder: Reminder) {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: [reminder.id.uuidString])
    }

    func cancelAll() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }

    /// Re-syncs the entire reminder set with the system. Requests permission lazily.
    func sync(_ reminders: [Reminder]) {
        cancelAll()
        let due = reminders.filter { $0.enabled && $0.date > Date() }
        guard !due.isEmpty else { return }
        if authorized {
            due.forEach { schedule($0) }
        } else {
            requestAuthorization { granted in
                if granted { due.forEach { self.schedule($0) } }
            }
        }
    }
}
