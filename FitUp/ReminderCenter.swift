import FitUpCore
import os
import UserNotifications

/// Keeps the pending notifications equal to `GameState.reminderPlan(today:calendar:)`.
@MainActor
final class ReminderCenter {
    static let shared = ReminderCenter()

    nonisolated static let doneAction = "done"
    nonisolated static let snoozeAction = "snooze"
    nonisolated static let questKey = "questID"
    private static let quickCategory = "quest"
    private static let openCategory = "quest-open"
    /// Sleep is ticked after waking up, not when its bedtime reminder fires.
    private static let noDoneQuests: Set = ["sleep"]
    private static let snoozePrefix = "snooze."

    private let center = UNUserNotificationCenter.current()
    private let logger = Logger(subsystem: "com.dccabao.fitup", category: "reminders")
    private var syncTask: Task<Void, Never>?

    func registerCategories() {
        // Needs an unlocked phone, because the save file cannot be read before the first unlock.
        let done = UNNotificationAction(identifier: Self.doneAction, title: "Done", options: .authenticationRequired)
        let snooze = UNNotificationAction(identifier: Self.snoozeAction, title: "Snooze 10 min")
        center.setNotificationCategories([
            UNNotificationCategory(identifier: Self.quickCategory, actions: [done, snooze], intentIdentifiers: []),
            // Check-ins, weigh-ins and sports need numbers, and sleep is ticked later, so these are only finished in the app.
            UNNotificationCategory(identifier: Self.openCategory, actions: [snooze], intentIdentifiers: []),
        ])
    }

    func requestPermission() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
    }

    /// Starting over also drops snoozed and delivered reminders, because "Done" on an old one would count for the new start.
    func sync(_ state: GameState, plan: [PlannedReminder], startingOver: Bool = false) {
        if startingOver { center.removeAllDeliveredNotifications() }
        let previous = syncTask
        syncTask = Task {
            // One at a time, so an older plan never overwrites a newer one.
            await previous?.value
            await apply(state, plan: plan, dropSnoozed: startingOver || !state.remindersOn)
        }
    }

    private func apply(_ state: GameState, plan: [PlannedReminder], dropSnoozed: Bool) async {
        let wanted = Set(plan.map(\.id))
        let pending = await center.pendingNotificationRequests().map(\.identifier)
        center.removePendingNotificationRequests(withIdentifiers: pending.filter {
            $0.hasPrefix(Self.snoozePrefix) ? dropSnoozed : !wanted.contains($0)
        })

        let needsApp = Set(state.unlockedQuests.filter { [.checkIn, .weighIn, .sport].contains($0.kind) }.map(\.id))
            .union(Self.noDoneQuests)
        for item in plan {
            let content = UNMutableNotificationContent()
            content.title = item.title
            content.body = item.body
            content.sound = .reminder
            content.threadIdentifier = item.questID
            content.categoryIdentifier = needsApp.contains(item.questID) ? Self.openCategory : Self.quickCategory
            content.userInfo = [Self.questKey: item.questID]
            let when = DateComponents(hour: item.time.hour, minute: item.time.minute, weekday: item.weekday)
            let trigger = UNCalendarNotificationTrigger(dateMatching: when, repeats: true)
            do {
                try await center.add(UNNotificationRequest(identifier: item.id, content: content, trigger: trigger))
            } catch {
                logger.error("Could not schedule \(item.id, privacy: .public): \(error.localizedDescription, privacy: .public)")
            }
        }
        let count = await center.pendingNotificationRequests().count
        logger.notice("Reminders pending: \(count), planned: \(plan.count)")
    }

    func snooze(_ original: SnoozeRequest) async {
        let content = UNMutableNotificationContent()
        content.title = original.title
        content.body = original.body
        content.sound = .reminder
        content.threadIdentifier = original.questID
        content.categoryIdentifier = original.category
        content.userInfo = [Self.questKey: original.questID]
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 600, repeats: false)
        try? await center.add(UNNotificationRequest(
            identifier: Self.snoozePrefix + original.questID, content: content, trigger: trigger))
    }
}

struct SnoozeRequest: Sendable {
    let questID: String
    let title: String
    let body: String
    let category: String
}

/// The system may call these on any thread. Only plain values cross over to the main actor.
final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .list, .sound])
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let content = response.notification.request.content
        guard let questID = content.userInfo[ReminderCenter.questKey] as? String else { return completionHandler() }
        let action = response.actionIdentifier
        let delivered = response.notification.date
        let request = SnoozeRequest(
            questID: questID, title: content.title, body: content.body, category: content.categoryIdentifier)
        // Called exactly once, on the main actor, after the change is saved.
        nonisolated(unsafe) let finish = completionHandler

        Task { @MainActor in
            switch action {
            case ReminderCenter.doneAction:
                GameStore.shared.completeFromNotification(questID, delivered: delivered)
            case ReminderCenter.snoozeAction:
                await ReminderCenter.shared.snooze(request)
            case UNNotificationDefaultActionIdentifier:
                GameStore.shared.questToOpen = questID
            default:
                break
            }
            finish()
        }
    }
}
