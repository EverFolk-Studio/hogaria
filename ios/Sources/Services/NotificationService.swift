import Foundation
import UserNotifications

enum NotificationService {
    static let enabledKey = "billingRemindersEnabled"
    static let daysBeforeKey = "billingReminderDaysBefore"
    private static let identifierPrefix = "hogaria.bill."

    static var isEnabled: Bool {
        UserDefaults.standard.bool(forKey: enabledKey)
    }

    static var daysBefore: Int {
        let val = UserDefaults.standard.integer(forKey: daysBeforeKey)
        return val > 0 ? val : 2
    }

    @MainActor
    static func setEnabled(_ enabled: Bool, expenses: [FixedExpense]) async -> Bool {
        if !enabled {
            UserDefaults.standard.set(false, forKey: enabledKey)
            await clearScheduledReminders()
            return false
        }

        let center = UNUserNotificationCenter.current()
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        UserDefaults.standard.set(granted, forKey: enabledKey)
        if granted {
            await scheduleReminders(for: expenses, daysBefore: daysBefore)
        } else {
            await clearScheduledReminders()
        }
        return granted
    }

    @MainActor
    static func rescheduleIfEnabled(expenses: [FixedExpense]) async {
        guard isEnabled else { return }
        await scheduleReminders(for: expenses, daysBefore: daysBefore)
    }

    private static func clearScheduledReminders() async {
        let center = UNUserNotificationCenter.current()
        let pending = await center.pendingNotificationRequests()
        let ids = pending.map(\.identifier).filter { $0.hasPrefix(identifierPrefix) }
        if !ids.isEmpty {
            center.removePendingNotificationRequests(withIdentifiers: ids)
        }
    }

    private static func scheduleReminders(for expenses: [FixedExpense], daysBefore: Int) async {
        await clearScheduledReminders()
        let center = UNUserNotificationCenter.current()
        let cal = Calendar.current
        let iso = DateFormatter()
        iso.dateFormat = "yyyy-MM-dd"
        let now = Date()

        for bill in expenses where bill.isActive {
            guard let dueDate = iso.date(from: bill.nextBillingDate),
                  let fireDay = cal.date(byAdding: .day, value: -daysBefore, to: dueDate) else {
                continue
            }
            var comps = cal.dateComponents([.year, .month, .day], from: fireDay)
            comps.hour = 9
            comps.minute = 30
            guard let fireDate = cal.date(from: comps), fireDate > now else {
                continue
            }

            let content = UNMutableNotificationContent()
            content.title = "Próximo cobro: \(bill.name)"
            let whenText = daysBefore == 1 ? "mañana" : "en \(daysBefore) días"
            content.body = "\(AppFormatters.formatEUR(bill.amount)) se cobrará \(whenText) (\(AppFormatters.displayDate(bill.nextBillingDate)))."
            content.sound = .default

            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            let request = UNNotificationRequest(
                identifier: "\(identifierPrefix)\(bill.id)",
                content: content,
                trigger: trigger
            )
            try? await center.add(request)
        }
    }
}
