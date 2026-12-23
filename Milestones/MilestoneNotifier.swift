import Foundation
import UserNotifications

@MainActor
final class MilestoneNotifier: NSObject, UNUserNotificationCenterDelegate {
    static let shared = MilestoneNotifier()

    private let defaults = UserDefaults.standard
    private let notifiedKey = "notifiedMilestoneKeys"
    private let seededKey = "didSeedMilestoneNotifications"
    private var lastScheduleSignature: String?

    private override init() {
        super.init()
    }

    func start() {
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        center.requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    func sync(milestones: [TrackedMilestone], enabled: Bool) {
        guard enabled else {
            UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
            return
        }

        if !defaults.bool(forKey: seededKey) {
            saveNotified(currentAchievedKeys(milestones))
            defaults.set(true, forKey: seededKey)
            rescheduleIfNeeded(milestones)
            return
        }

        UNUserNotificationCenter.current().getDeliveredNotifications { notifications in
            let delivered = Set(notifications.map(\.request.identifier))
            Task { @MainActor in
                self.finishSync(milestones: milestones, delivered: delivered)
            }
        }
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        await markNotified(notification.request.identifier)
        return [.banner, .sound]
    }

    private func finishSync(milestones: [TrackedMilestone], delivered: Set<String>) {
        var notified = loadNotified().union(delivered)
        let achieved = currentAchievedKeys(milestones)
        notified = notified.intersection(achieved.union(upcomingKeys(milestones)))

        for milestone in milestones {
            let progress = MilestoneProgress.make(start: milestone.since, now: Date())
            for item in progress.achieved {
                let key = notificationKey(milestoneID: milestone.id, milestone: item)
                guard !notified.contains(key) else { continue }
                notified.insert(key)
                deliver(milestone: milestone, reached: item)
            }
        }

        saveNotified(notified)
        rescheduleIfNeeded(milestones)
    }

    private func markNotified(_ key: String) {
        var notified = loadNotified()
        notified.insert(key)
        saveNotified(notified)
    }

    private func deliver(milestone: TrackedMilestone, reached: Milestone) {
        let content = UNMutableNotificationContent()
        content.title = milestone.displayTitle
        content.body = "Reached \(reached.title)."
        content.sound = .default
        let request = UNNotificationRequest(
            identifier: notificationKey(milestoneID: milestone.id, milestone: reached),
            content: content,
            trigger: nil
        )
        UNUserNotificationCenter.current().add(request)
    }

    private func rescheduleIfNeeded(_ milestones: [TrackedMilestone]) {
        let signature = scheduleSignature(milestones)
        guard signature != lastScheduleSignature else { return }
        lastScheduleSignature = signature
        reschedule(milestones)
    }

    private func scheduleSignature(_ milestones: [TrackedMilestone]) -> String {
        let now = Date()
        return milestones.map { milestone in
            let progress = MilestoneProgress.make(start: milestone.since, now: now)
            let next = progress.next?.id ?? "done"
            let stamp = progress.nextDate?.timeIntervalSince1970 ?? 0
            return "\(milestone.id.uuidString):\(next):\(stamp)"
        }.joined(separator: "|")
    }

    private func reschedule(_ milestones: [TrackedMilestone]) {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        let now = Date()

        for milestone in milestones {
            let progress = MilestoneProgress.make(start: milestone.since, now: now)
            guard let next = progress.next, let date = progress.nextDate, date > now else { continue }
            let content = UNMutableNotificationContent()
            content.title = milestone.displayTitle
            content.body = "Reached \(next.title)."
            content.sound = .default
            let components = Calendar.current.dateComponents(
                [.year, .month, .day, .hour, .minute, .second],
                from: date
            )
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            let request = UNNotificationRequest(
                identifier: notificationKey(milestoneID: milestone.id, milestone: next),
                content: content,
                trigger: trigger
            )
            center.add(request)
        }
    }

    private func currentAchievedKeys(_ milestones: [TrackedMilestone]) -> Set<String> {
        var keys: Set<String> = []
        let now = Date()
        for milestone in milestones {
            for item in MilestoneProgress.make(start: milestone.since, now: now).achieved {
                keys.insert(notificationKey(milestoneID: milestone.id, milestone: item))
            }
        }
        return keys
    }

    private func upcomingKeys(_ milestones: [TrackedMilestone]) -> Set<String> {
        var keys: Set<String> = []
        let now = Date()
        for milestone in milestones {
            if let next = MilestoneProgress.make(start: milestone.since, now: now).next {
                keys.insert(notificationKey(milestoneID: milestone.id, milestone: next))
            }
        }
        return keys
    }

    private func notificationKey(milestoneID: UUID, milestone: Milestone) -> String {
        "\(milestoneID.uuidString):\(milestone.id)"
    }

    private func loadNotified() -> Set<String> {
        Set(defaults.stringArray(forKey: notifiedKey) ?? [])
    }

    private func saveNotified(_ keys: Set<String>) {
        defaults.set(Array(keys).sorted(), forKey: notifiedKey)
    }
}
