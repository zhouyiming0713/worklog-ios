import Foundation

enum Period: String, Codable, CaseIterable, Identifiable, Equatable {
    case morning = "上午"
    case afternoon = "下午"
    case evening = "晚上"
    var id: String { rawValue }
}

struct Slot: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var period: Period
    var isOut: Bool = false
    var customer: String = ""
    var sales: String = ""
    var kind: String = "售前"

    var trimmedCustomer: String {
        customer.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var display: String {
        if !isOut { return "公司" }
        return trimmedCustomer.isEmpty ? "外出" : trimmedCustomer
    }
}

struct DayRecord: Codable, Identifiable, Equatable {
    var id: String { key }
    var key: String
    var slots: [Slot]
}

struct ReminderTime: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var hour: Int
    var minute: Int
    var label: String { String(format: "%02d:%02d", hour, minute) }
}

struct AppData: Codable, Equatable {
    var days: [String: DayRecord] = [:]
    var salesPeople: [String] = ["侯彦廷", "韩坦", "郑晶宇", "刘川", "邢剑舞"]
    var customerHistory: [String] = []
    var reminders: [ReminderTime] = [
        ReminderTime(hour: 12, minute: 0),
        ReminderTime(hour: 18, minute: 0)
    ]
    var monthlyReminderEnabled: Bool = true
}

func dayKey(year: Int, month: Int, day: Int) -> String {
    String(format: "%04d-%02d-%02d", year, month, day)
}

func keyComponents(_ key: String) -> (year: Int, month: Int, day: Int)? {
    let parts = key.split(separator: "-").compactMap { Int($0) }
    guard parts.count == 3 else { return nil }
    return (parts[0], parts[1], parts[2])
}

extension Date {
    var dayKeyString: String {
        let c = Calendar.current
        return dayKey(year: c.component(.year, from: self),
                      month: c.component(.month, from: self),
                      day: c.component(.day, from: self))
    }
}
