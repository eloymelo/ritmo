import Charts
import SwiftUI

private struct DayValue: Identifiable {
    let day: String
    let date: Date
    let value: Double
    var id: String { day }
}

struct HistoryView: View {
    @EnvironmentObject var store: Store
    @State private var period = "week"
    @State private var customFrom = Date()
    @State private var customTo = Date()
    @State private var subject = "all"
    @State private var hours = true
    @State private var addDate = Date()
    @State private var addMinutes = ""
    @State private var addSubject = ""
    @State private var armed: String?

    private var periods: [(String, String)] { [("week", L("This week")), ("lastweek", L("Last week")), ("month", L("This month")),
                           ("lastmonth", L("Last month")), ("30", L("Last 30 days")), ("custom", L("Custom"))] }

    private func intervals(_ s: Session, focus: Int) -> Int {
        s.kind == "timer" ? 1 : Int((Double(s.minutes) / Double(focus)).rounded())
    }

    private func dayValues(_ days: [String], _ list: [Session], focus: Int) -> [DayValue] {
        days.map { d in
            let ss = list.filter { $0.date == d }
            let minutes = ss.reduce(0) { $0 + $1.minutes }
            let count = ss.reduce(0) { $0 + intervals($1, focus: focus) }
            return DayValue(day: d, date: Self.date(d), value: hours ? Double(minutes) / 60 : Double(count))
        }
    }

    var body: some View {
        let r = range
        let from = r.0, to = r.1
        let focus = max(1, store.settings?.pomodoro.focus ?? 40)
        let list = store.sessions.filter { $0.date >= from && $0.date <= to && matches($0) }
        let intervalCount = list.reduce(0) { $0 + intervals($1, focus: focus) }
        let early = list.filter { $0.kind == "timer" && ($0.planned ?? 0) > $0.minutes }.count
        let total = list.reduce(0) { $0 + $1.minutes }
        let days = Self.days(from, to)
        let today = Day.key()
        let goalDays = days.filter { $0 <= today && store.goalFor($0) > 0 && store.minutesOn($0) >= store.goalFor($0) }.count
        let lessons = studiedLessons(from: from, to: to)
        let goalDay = to < today ? to : today
        let goalMinutes = store.goalFor(goalDay)
        let goalValue = hours ? Double(goalMinutes) / 60 : Double(goalMinutes) / Double(focus)
        let values = dayValues(days, list, focus: focus)

        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                filters(from: from, to: to)

                HStack(alignment: .top, spacing: 14) {
                    Stat(value: Fmt.hm(total), label: L("studied in this period"), accent: true)
                    Stat(value: "\(intervalCount)", label: L("work intervals"), accent: true)
                    Stat(value: "\(goalDays)", label: L("days at goal"), accent: true)
                    Stat(value: "\(lessons)", label: L("lessons studied"), accent: true)
                    Stat(value: "\(early)", label: L("stopped early"), accent: true)
                    Stat(value: Fmt.hm(store.allTimeMinutes), label: L(streak == 1 ? "total, all time · streak %ld day" : "total, all time · streak %ld days", streak))
                }

                VStack(alignment: .leading, spacing: 6) {
                    Chart {
                        ForEach(values) { v in
                            BarMark(x: .value("Day", v.date, unit: .day), y: .value(hours ? "Hours" : "Intervals", v.value))
                                .foregroundStyle(Theme.accent)
                                .cornerRadius(3)
                        }
                        if goalValue > 0 {
                            RuleMark(y: .value("Goal", goalValue))
                                .foregroundStyle(Theme.accent.opacity(0.8))
                                .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [6, 5]))
                        }
                    }
                    .chartXAxis {
                        AxisMarks(values: .stride(by: .day, count: max(1, days.count / 10))) { _ in
                            AxisGridLine()
                            AxisValueLabel(format: .dateTime.day().month(.twoDigits).locale(Lang.locale))
                        }
                    }
                    .frame(height: 260)
                    Text(L("Dashed line: daily goal (%@).", Fmt.hm(goalMinutes)) + (hours ? "" : L(" Time added by hand counts as intervals of %ld min.", focus)))
                        .font(.caption).foregroundStyle(Theme.mute)
                }

                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .top, spacing: 32) { perSubject(list, total: total); sessionsList(list) }
                    VStack(alignment: .leading, spacing: 24) { perSubject(list, total: total); sessionsList(list) }
                }
            }
            .padding(24)
        }
    }

    // MARK: Pieces

    private func filters(from: String, to: String) -> some View {
        HStack(alignment: .bottom, spacing: 14) {
            Picker(L("Period"), selection: $period) { ForEach(periods, id: \.0) { Text($0.1).tag($0.0) } }.frame(maxWidth: 220)
            if period == "custom" {
                DatePicker(L("From"), selection: $customFrom, displayedComponents: .date)
                DatePicker(L("To"), selection: $customTo, displayedComponents: .date)
            } else {
                Text("\(Self.short(from)) – \(Self.short(to))").foregroundStyle(Theme.mute)
            }
            Picker(L("Subject"), selection: $subject) {
                Text(L("All subjects")).tag("all")
                ForEach(filterSubjects) { Text($0.name).tag($0.id) }
                Text(L("No subject")).tag("none")
            }
            .frame(maxWidth: 280)
            Picker(L("Chart in"), selection: $hours) { Text(L("Hours")).tag(true); Text(L("Intervals")).tag(false) }
                .pickerStyle(.segmented).frame(maxWidth: 220)
        }
    }

    private func perSubject(_ list: [Session], total: Int) -> some View {
        var per: [String: Int] = [:]
        for s in list { per[s.subjectId ?? "", default: 0] += s.minutes }
        let rows = per.sorted { $0.value > $1.value }
        return VStack(alignment: .leading, spacing: 8) {
            SectionTitle(L("Time per subject"))
            if rows.isEmpty { Text(L("Nothing logged in this period.")).foregroundStyle(Theme.mute) }
            ForEach(rows, id: \.key) { row in
                let id = row.key, minutes = row.value
                HStack(spacing: 12) {
                    Text(store.subjects.first { $0.id == id }?.name ?? L("No subject")).frame(maxWidth: .infinity, alignment: .leading)
                    Bar(fraction: total > 0 ? Double(minutes) / Double(total) : 0).frame(width: 140)
                    Text(Fmt.hm(minutes)).monospacedDigit().frame(width: 70, alignment: .trailing)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func sessionsList(_ list: [Session]) -> some View {
        let recent = list.sorted { ($0.start ?? $0.date) > ($1.start ?? $1.date) }
        return VStack(alignment: .leading, spacing: 8) {
            SectionTitle(L("Sessions"))
            HStack(alignment: .bottom, spacing: 10) {
                DatePicker(L("Date"), selection: $addDate, in: ...Date(), displayedComponents: .date).labelsHidden()
                TextField(L("Minutes"), text: $addMinutes).frame(width: 80)
                Picker(L("Subject"), selection: $addSubject) {
                    Text(L("No subject")).tag("")
                    ForEach(store.concSubjects) { Text($0.subject.name).tag($0.subject.id) }
                }
                .labelsHidden()
                Button(L("Add time")) {
                    if let m = Int(addMinutes.trimmingCharacters(in: .whitespaces)), m > 0 {
                        store.addManualSession(date: addDate, minutes: m, subjectId: addSubject)
                        addMinutes = ""
                    }
                }
                .buttonStyle(.borderedProminent).tint(Theme.accent)
            }
            if recent.isEmpty { Text(L("No sessions in this period.")).foregroundStyle(Theme.mute) }
            ForEach(recent) { s in
                HStack(spacing: 10) {
                    Text(Self.short(s.date)).frame(width: 64, alignment: .leading)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(store.subjects.first { $0.id == s.subjectId }?.name ?? ((s.label ?? "").isEmpty ? L("No subject") : s.label!))
                        if let lid = s.lessonId, let l = store.lesson(lid) {
                            Text("\(l.order). \(l.title)").font(.caption).foregroundStyle(Theme.mute)
                        }
                    }
                    Spacer()
                    Text(Fmt.hm(s.minutes)).monospacedDigit()
                    Button(armed == s.id ? L("Confirm") : L("Delete")) {
                        if armed == s.id { store.deleteSession(s.id); armed = nil } else { armed = s.id }
                    }
                    .controlSize(.small)
                }
                .padding(.vertical, 4)
                Divider().overlay(Theme.line)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Numbers

    private func studiedLessons(from: String, to: String) -> Int {
        var n = 0
        for s in store.subjects where subject == "all" || s.id == subject {
            for l in s.lessons where l.state > 0 {
                let d = l.studiedOn ?? ""
                if d >= from && d <= to { n += 1 }
            }
        }
        return n
    }

    /// The active concurso's subjects, plus any other subject with time logged.
    private var filterSubjects: [Subject] {
        let inConcurso = store.concSubjects.map(\.subject)
        let ids = Set(inConcurso.map(\.id))
        let logged = Set(store.sessions.compactMap(\.subjectId))
        return inConcurso + store.subjects.filter { !ids.contains($0.id) && logged.contains($0.id) }
    }

    private func matches(_ s: Session) -> Bool {
        subject == "all" || (subject == "none" ? s.subjectId == nil : s.subjectId == subject)
    }

    private var streak: Int {
        var day = Date(), n = 0
        if store.minutesOn(Day.key(day)) < max(1, store.goalFor(Day.key(day))) { day = Self.add(day, -1) }
        for _ in 0..<3650 {
            let k = Day.key(day), g = store.goalFor(k)
            guard g > 0, store.minutesOn(k) >= g else { break }
            n += 1
            day = Self.add(day, -1)
        }
        return n
    }

    /// Weeks start on Sunday.
    private var range: (String, String) {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let sunday = Self.add(today, -(cal.component(.weekday, from: today) - 1))
        let monthStart = cal.date(from: cal.dateComponents([.year, .month], from: today)) ?? today
        switch period {
        case "lastweek": return (Day.key(Self.add(sunday, -7)), Day.key(Self.add(sunday, -1)))
        case "month": return (Day.key(monthStart), Day.key(cal.date(byAdding: DateComponents(month: 1, day: -1), to: monthStart) ?? today))
        case "lastmonth": return (Day.key(cal.date(byAdding: .month, value: -1, to: monthStart) ?? today), Day.key(Self.add(monthStart, -1)))
        case "30": return (Day.key(Self.add(today, -29)), Day.key(today))
        case "custom": return (Day.key(min(customFrom, customTo)), Day.key(max(customFrom, customTo)))
        default: return (Day.key(sunday), Day.key(Self.add(sunday, 6)))
        }
    }

    static func add(_ d: Date, _ days: Int) -> Date { Calendar.current.date(byAdding: .day, value: days, to: d) ?? d }

    static func date(_ key: String) -> Date {
        let p = key.split(separator: "-").compactMap { Int($0) }
        guard p.count == 3 else { return Date() }
        return Calendar.current.date(from: DateComponents(year: p[0], month: p[1], day: p[2])) ?? Date()
    }

    static func days(_ from: String, _ to: String) -> [String] {
        var out: [String] = []
        var d = date(from)
        let end = date(to)
        while d <= end && out.count < 400 { out.append(Day.key(d)); d = add(d, 1) }
        return out
    }

    static func short(_ key: String) -> String {
        Fmt.dayMonth(date(key))
    }
}
