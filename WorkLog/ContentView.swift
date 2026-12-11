import SwiftUI
import UIKit

struct ShareItem: Identifiable {
    let id = UUID()
    let url: URL
}

struct ShareSheet: UIViewControllerRepresentable {
    let url: URL
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [url], applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

struct ContentView: View {
    @StateObject private var store = Store()
    @State private var selectedDate = Date()
    @State private var monthDate = Date()
    @State private var shareItem: ShareItem?
    @State private var selection = 0

    var body: some View {
        TabView(selection: $selection) {
            TodayView(store: store, selectedDate: $selectedDate)
                .tabItem { Label("今日", systemImage: "calendar.badge.clock") }
                .tag(0)
            MonthView(store: store, monthDate: $monthDate, shareItem: $shareItem) { date in
                selectedDate = date
                selection = 0
            }
            .tabItem { Label("月历", systemImage: "calendar") }
            .tag(1)
            SettingsView(store: store, shareItem: $shareItem)
                .tabItem { Label("设置", systemImage: "gearshape") }
                .tag(2)
        }
        .sheet(item: $shareItem) { ShareSheet(url: $0.url) }
        .onAppear {
            NotificationManager.shared.requestAuthorization()
            store.applyReminders()
        }
    }
}

struct SlotEditor: View {
    @Binding var slot: Slot
    let sales: [String]
    let onCustomer: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(slot.period.rawValue)
                    .font(.headline)
                Spacer()
                Picker("", selection: $slot.isOut) {
                    Text("公司").tag(false)
                    Text("外出").tag(true)
                }
                .pickerStyle(.segmented)
                .frame(width: 170)
            }
            if slot.isOut {
                TextField("客户 / 地点", text: $slot.customer)
                    .textFieldStyle(.roundedBorder)
                    .onChange(of: slot.customer) { onCustomer($0) }
                HStack(spacing: 10) {
                    Picker("销售", selection: $slot.sales) {
                        ForEach(sales, id: \.self) { Text($0).tag($0) }
                    }
                    Picker("类型", selection: $slot.kind) {
                        Text("售前").tag("售前")
                        Text("售后").tag("售后")
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 130)
                }
                .font(.subheadline)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14).fill(Color(.secondarySystemBackground)))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(slot.isOut ? Color.red.opacity(0.35) : Color.clear, lineWidth: 1)
        )
    }
}

struct TodayView: View {
    @ObservedObject var store: Store
    @Binding var selectedDate: Date

    var body: some View {
        let key = selectedDate.dayKeyString
        let hasEvening = store.record(for: key).slots.contains { $0.period == .evening }

        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    DatePicker("日期", selection: $selectedDate, displayedComponents: .date)
                        .datePickerStyle(.compact)
                        .padding(.horizontal)

                    ForEach([Period.morning, Period.afternoon], id: \.self) { period in
                        SlotEditor(slot: slotBinding(period, key: key),
                                   sales: store.data.salesPeople) { store.addCustomer($0) }
                    }

                    Toggle("添加晚上记录", isOn: Binding(
                        get: { hasEvening },
                        set: { store.setEvening(key: key, enabled: $0) }
                    ))
                    .padding(.horizontal)

                    if hasEvening {
                        SlotEditor(slot: slotBinding(.evening, key: key),
                                   sales: store.data.salesPeople) { store.addCustomer($0) }
                    }

                    Text("不在公司的记录会自动标红；上午或下午只有一个外出时只写一行，两个不同客户自动拆两行。")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                        .padding(.horizontal)
                }
                .padding(.vertical)
            }
            .navigationTitle("外出记录")
        }
    }

    private func slotBinding(_ period: Period, key: String) -> Binding<Slot> {
        Binding(
            get: {
                store.record(for: key).slots.first { $0.period == period } ?? Slot(period: period)
            },
            set: { store.updateSlot(key: key, period: period, slot: $0) }
        )
    }
}

struct MonthView: View {
    @ObservedObject var store: Store
    @Binding var monthDate: Date
    @Binding var shareItem: ShareItem?
    let goto: (Date) -> Void
    @State private var confirmExport = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 10) {
                DatePicker("月份", selection: $monthDate, displayedComponents: .date)
                    .datePickerStyle(.compact)
                    .labelsHidden()

                // 本月统计
                HStack(spacing: 12) {
                    statCard(value: monthStats.outCount, label: "外出次数")
                    statCard(value: monthStats.officeDays, label: "在公司天数")
                }

                Button(action: { confirmExport = true }) {
                    Label("一键导出本月 XLSX", systemImage: "square.and.arrow.up")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)

                List(dayKeys, id: \.self) { key in
                    Button {
                        goto(dateFromKey(key))
                    } label: {
                        HStack {
                            Text(key)
                            Text(weekdayLabel(key))
                                .font(.caption)
                                .foregroundColor(isWeekend(key) ? .orange : .secondary)
                            Spacer()
                            Text(summary(for: key))
                                .foregroundColor(hasOut(key) ? .red : .secondary)
                                .lineLimit(1)
                        }
                        .contentShape(Rectangle())
                    }
                    .listRowBackground(isWeekend(key) ? Color.yellow.opacity(0.18) : Color.clear)
                }
                .listStyle(.plain)
            }
            .padding(.horizontal)
            .navigationTitle("月历")
            .alert("导出确认", isPresented: $confirmExport) {
                Button("导出") { doExport() }
                Button("取消", role: .cancel) {}
            } message: {
                Text("导出 \(monthLabel) 的工作统计表？")
            }
        }
    }

    private var monthLabel: String {
        let c = Calendar.current
        return "\(c.component(.year, from: monthDate))年\(c.component(.month, from: monthDate))月"
    }

    private func statCard(value: Int, label: String) -> some View {
        VStack(spacing: 2) {
            Text("\(value)").font(.system(size: 26, weight: .bold)).foregroundColor(.blue)
            Text(label).font(.caption).foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(Color(.systemBackground))
        .cornerRadius(12)
    }

    private var monthStats: (outCount: Int, officeDays: Int) {
        var out = 0, office = 0
        for key in dayKeys {
            let slots = record(key)?.slots ?? []
            out += slots.filter { $0.isOut && !($0.customer ?? "").isEmpty }.count
            if !slots.contains(where: { $0.isOut }) { office += 1 }
        }
        return (out, office)
    }

    private func isWeekend(_ key: String) -> Bool {
        guard let d = dateFromKey(key) as Date? else { return false }
        let wd = Calendar.current.component(.weekday, from: d)
        return wd == 1 || wd == 7
    }

    private func weekdayLabel(_ key: String) -> String {
        let names = ["日", "一", "二", "三", "四", "五", "六"]
        guard let d = dateFromKey(key) as Date? else { return "" }
        return "周" + names[Calendar.current.component(.weekday, from: d) - 1]
    }

    private var dayKeys: [String] {
        let c = Calendar.current
        let y = c.component(.year, from: monthDate)
        let m = c.component(.month, from: monthDate)
        var comps = DateComponents()
        comps.year = y
        comps.month = m
        comps.day = 1
        guard let first = c.date(from: comps),
              let count = c.range(of: .day, in: .month, for: first)?.count else { return [] }
        return (1...count).map { dayKey(year: y, month: m, day: $0) }
    }

    private func dateFromKey(_ key: String) -> Date {
        guard let p = keyComponents(key) else { return Date() }
        var c = Calendar.current
        var comps = DateComponents()
        comps.year = p.year
        comps.month = p.month
        comps.day = p.day
        c.timeZone = TimeZone.current
        return c.date(from: comps) ?? Date()
    }

    private func record(_ key: String) -> DayRecord? {
        store.data.days[key]
    }

    private func hasOut(_ key: String) -> Bool {
        record(key)?.slots.contains { $0.isOut } ?? false
    }

    private func summary(for key: String) -> String {
        guard let rec = record(key) else { return "" }
        return rec.slots.map { "\($0.period.rawValue)：\($0.display)" }.joined(separator: "  ")
    }

    private func doExport() {
        let c = Calendar.current
        let y = c.component(.year, from: monthDate)
        let m = c.component(.month, from: monthDate)
        let rows = XLSXWriter.rows(for: store.data, year: y, month: m)
        let data = XLSXWriter.makeXLSX(rows: rows)
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("\(y)年\(m)月工作统计.xlsx")
        try? data.write(to: url)
        shareItem = ShareItem(url: url)
    }
}

struct SettingsView: View {
    @ObservedObject var store: Store
    @Binding var shareItem: ShareItem?
    @State private var newSales = ""
    @State private var showTimePicker = false
    @State private var pickedTime = Date()
    @State private var showReset = false

    var body: some View {
        NavigationStack {
            List {
                Section("每日提醒") {
                    ForEach(store.data.reminders) { r in
                        HStack {
                            Image(systemName: "bell")
                            Text(r.label)
                            Spacer()
                            Button(role: .destructive) {
                                store.removeReminder(id: r.id)
                            } label: {
                                Image(systemName: "trash")
                            }
                        }
                    }
                    Button("添加提醒时间") { showTimePicker = true }
                    Toggle("每月 1 号导出提醒", isOn: Binding(
                        get: { store.data.monthlyReminderEnabled },
                        set: { store.setMonthlyReminder($0) }
                    ))
                }

                Section("销售名称") {
                    ForEach(store.data.salesPeople, id: \.self) { p in
                        Text(p)
                    }
                    .onDelete { store.removeSalesPeople(at: $0) }
                    HStack {
                        TextField("新增销售", text: $newSales)
                        Button("添加") {
                            store.addSalesPerson(newSales)
                            newSales = ""
                        }
                    }
                }

                Section("数据") {
                    Button("导出数据备份 JSON") {
                        guard let raw = try? JSONEncoder().encode(store.data) else { return }
                        let url = FileManager.default.temporaryDirectory
                            .appendingPathComponent("worklog-backup.json")
                        try? raw.write(to: url)
                        shareItem = ShareItem(url: url)
                    }
                    Button("清空全部数据", role: .destructive) { showReset = true }
                }
            }
            .navigationTitle("设置")
            .sheet(isPresented: $showTimePicker) {
                NavigationStack {
                    VStack {
                        DatePicker("提醒时间", selection: $pickedTime, displayedComponents: .hourAndMinute)
                            .datePickerStyle(.wheel)
                        Button("保存") {
                            let c = Calendar.current
                            store.addReminder(hour: c.component(.hour, from: pickedTime),
                                              minute: c.component(.minute, from: pickedTime))
                            showTimePicker = false
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .padding()
                    .navigationTitle("新增提醒")
                }
            }
            .alert("确认清空", isPresented: $showReset) {
                Button("清空", role: .destructive) { store.resetAll() }
                Button("取消", role: .cancel) {}
            } message: {
                Text("所有填写记录会被删除，无法恢复。")
            }
        }
    }
}
