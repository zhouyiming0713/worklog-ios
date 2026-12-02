import Foundation
import UserNotifications

final class NotificationManager {
    static let shared = NotificationManager()
    private init() {}

    func requestAuthorization() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { _, _ in }
    }

    func schedule(reminders: [ReminderTime], monthly: Bool) {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()

        for r in reminders {
            let content = UNMutableNotificationContent()
            content.title = "填写今日外出记录"
            content.body = "上午和下午去哪了？花 10 秒记一下。"
            content.sound = .default
            var comps = DateComponents()
            comps.hour = r.hour
            comps.minute = r.minute
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
            let request = UNNotificationRequest(identifier: "daily." + r.id.uuidString,
                                                content: content,
                                                trigger: trigger)
            center.add(request)
        }

        if monthly {
            let content = UNMutableNotificationContent()
            content.title = "导出上个月的工作统计"
            content.body = "月初了，打开 App 一键导出上个月记录。"
            content.sound = .default
            var comps = DateComponents()
            comps.day = 1
            comps.hour = 9
            comps.minute = 0
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
            let request = UNNotificationRequest(identifier: "monthly.worklog",
                                                content: content,
                                                trigger: trigger)
            center.add(request)
        }
    }
}
