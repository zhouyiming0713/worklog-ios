import Foundation
import SwiftUI

final class Store: ObservableObject {
    @Published var data: AppData {
        didSet { save() }
    }

    private let fileURL: URL

    init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        fileURL = docs.appendingPathComponent("worklog.json")
        if let raw = try? Data(contentsOf: fileURL),
           let decoded = try? JSONDecoder().decode(AppData.self, from: raw) {
            data = decoded
        } else {
            data = AppData()
        }
    }

    private func save() {
        guard let raw = try? JSONEncoder().encode(data) else { return }
        try? raw.write(to: fileURL, options: .atomic)
    }

    func record(for key: String) -> DayRecord {
        if let existing = data.days[key] { return existing }
        return DayRecord(key: key, slots: [
            Slot(period: .morning),
            Slot(period: .afternoon)
        ])
    }

    func updateSlot(key: String, period: Period, slot: Slot) {
        var rec = record(for: key)
        if let idx = rec.slots.firstIndex(where: { $0.period == period }) {
            rec.slots[idx] = slot
        } else {
            rec.slots.append(slot)
        }
        rec.slots.sort { $0.period.rawValue < $1.period.rawValue }
        data.days[key] = rec
        if slot.isOut { addCustomer(slot.trimmedCustomer) }
        applyReminders()
    }

    func setEvening(key: String, enabled: Bool) {
        var rec = record(for: key)
        if enabled {
            if !rec.slots.contains(where: { $0.period == .evening }) {
                rec.slots.append(Slot(period: .evening))
            }
        } else {
            rec.slots.removeAll { $0.period == .evening }
        }
        data.days[key] = rec
    }

    func addSalesPerson(_ name: String) {
        let n = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !n.isEmpty, !data.salesPeople.contains(n) else { return }
        data.salesPeople.append(n)
    }

    func removeSalesPeople(at offsets: IndexSet) {
        data.salesPeople.remove(atOffsets: offsets)
    }

    func addCustomer(_ name: String) {
        let n = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !n.isEmpty, !data.customerHistory.contains(n) else { return }
        data.customerHistory.insert(n, at: 0)
        if data.customerHistory.count > 120 {
            data.customerHistory = Array(data.customerHistory.prefix(120))
        }
    }

    func addReminder(hour: Int, minute: Int) {
        data.reminders.append(ReminderTime(hour: hour, minute: minute))
        data.reminders.sort { $0.label < $1.label }
        applyReminders()
    }

    func removeReminder(id: UUID) {
        data.reminders.removeAll { $0.id == id }
        applyReminders()
    }

    func setMonthlyReminder(_ enabled: Bool) {
        data.monthlyReminderEnabled = enabled
        applyReminders()
    }

    func applyReminders() {
        NotificationManager.shared.schedule(reminders: data.reminders,
                                            monthly: data.monthlyReminderEnabled)
    }

    func resetAll() {
        data = AppData()
    }
}
