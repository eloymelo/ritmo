import SwiftUI

/// GitHub-style grid of study days on Today: one column per week (Sunday on top), as many weeks as fit,
/// coloured by how much of that day's goal was met. Hover a day for its time.
struct StudyHeatmap: View {
    @EnvironmentObject var store: Store

    private let cell: CGFloat = 12
    private let gap: CGFloat = 3
    private let labelWidth: CGFloat = 30
    private let monthHeight: CGFloat = 14

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(L("Study days")).font(.system(size: 18, weight: .semibold, design: .serif))
                Spacer()
                legend
            }
            GeometryReader { geo in
                grid(weeks: max(1, min(53, Int((geo.size.width - labelWidth) / (cell + gap)))))
            }
            .frame(height: monthHeight + 7 * cell + 7 * gap)
        }
    }

    private var legend: some View {
        HStack(spacing: gap) {
            Text(L("Less")).padding(.trailing, 3)
            ForEach(0..<5, id: \.self) { level in square(Self.color(level)) }
            Text(L("More")).padding(.leading, 3)
        }
        .font(.caption)
        .foregroundStyle(Theme.mute)
    }

    private func grid(weeks: Int) -> some View {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let thisSunday = cal.date(byAdding: .day, value: -(cal.component(.weekday, from: today) - 1), to: today) ?? today
        let firstSunday = cal.date(byAdding: .day, value: -7 * (weeks - 1), to: thisSunday) ?? thisSunday
        let sundays = (0..<weeks).map { cal.date(byAdding: .day, value: 7 * $0, to: firstSunday) ?? firstSunday }
        let minutes = store.minutesByDay
        let todayKey = Day.key(today)

        return HStack(alignment: .top, spacing: gap) {
            // Mon, Wed and Fri, like GitHub.
            VStack(alignment: .leading, spacing: gap) {
                Color.clear.frame(width: labelWidth - gap, height: monthHeight)
                ForEach(0..<7, id: \.self) { row in
                    Text(row % 2 == 1 ? Self.weekdayNames[row] : "")
                        .font(.system(size: 9))
                        .foregroundStyle(Theme.mute)
                        .frame(width: labelWidth - gap, height: cell, alignment: .leading)
                }
            }
            ForEach(sundays.indices, id: \.self) { w in
                VStack(spacing: gap) {
                    Text(monthLabel(sundays, w))
                        .font(.system(size: 9))
                        .foregroundStyle(Theme.mute)
                        .fixedSize()
                        .frame(width: cell, height: monthHeight, alignment: .leading)
                    ForEach(0..<7, id: \.self) { row in
                        let date = cal.date(byAdding: .day, value: row, to: sundays[w]) ?? sundays[w]
                        if date > today {
                            Color.clear.frame(width: cell, height: cell)
                        } else {
                            let key = Day.key(date)
                            let m = key == todayKey ? store.todayMinutes : (minutes[key] ?? 0)
                            dayCell(date: date, minutes: m, goal: store.goalFor(key))
                        }
                    }
                }
            }
        }
    }

    private func dayCell(date: Date, minutes: Int, goal: Int) -> some View {
        let day = Fmt.dayMonth(date)
        let tip = minutes == 0 ? L("%@: nothing logged", day)
            : goal > 0 ? L("%@: %@ of %@", day, Fmt.hm(minutes), Fmt.hm(goal))
            : L("%@: %@", day, Fmt.hm(minutes))
        return square(Self.color(Self.level(minutes: minutes, goal: goal))).help(tip)
    }

    private func square(_ color: Color) -> some View {
        RoundedRectangle(cornerRadius: 3).fill(color).frame(width: cell, height: cell)
    }

    /// The month's name above the first week that starts in it. The first column only gets one
    /// if the month runs on for a few more weeks, so two names don't overlap.
    private func monthLabel(_ sundays: [Date], _ w: Int) -> String {
        let cal = Calendar.current
        let month = cal.component(.month, from: sundays[w])
        if w > 0 {
            guard month != cal.component(.month, from: sundays[w - 1]) else { return "" }
        } else if sundays.count > 2, month != cal.component(.month, from: sundays[2]) {
            return ""
        }
        return sundays[w].formatted(.dateTime.month(.abbreviated).locale(Lang.locale))
    }

    /// 0 nothing, then up to a third, two thirds, under the goal, and goal met.
    static func level(minutes: Int, goal: Int) -> Int {
        guard minutes > 0 else { return 0 }
        guard goal > 0 else { return 4 }
        let r = Double(minutes) / Double(goal)
        return r < 1.0 / 3 ? 1 : r < 2.0 / 3 ? 2 : r < 1 ? 3 : 4
    }

    static func color(_ level: Int) -> Color {
        level == 0 ? Theme.line : Theme.accent.opacity([0.3, 0.55, 0.8, 1][min(3, level - 1)])
    }

    /// Short weekday names starting on Sunday, in the interface language.
    static var weekdayNames: [String] {
        var cal = Calendar(identifier: .gregorian)
        cal.locale = Lang.locale
        return cal.shortWeekdaySymbols
    }
}
