import SwiftUI

struct TodayView: View {
    @EnvironmentObject var store: Store

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider().overlay(Theme.line)
            if let error = store.loadError {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Ritmo can't load your data").font(.system(size: 28, weight: .semibold, design: .serif))
                    Text(error).foregroundStyle(Theme.mute).textSelection(.enabled)
                    Button("Try again") { store.reload() }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .padding(28)
            } else {
                ScrollView {
                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .top, spacing: 28) {
                            ClockPanel().frame(minWidth: 420, maxWidth: 520)
                            SidePanel().frame(minWidth: 300)
                        }
                        VStack(spacing: 24) {
                            ClockPanel()
                            SidePanel()
                        }
                    }
                    .padding(24)
                }
            }
        }
        .background(Theme.bg)
        .foregroundStyle(Theme.ink)
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline, spacing: 16) {
            Text("Ritmo").font(.system(size: 24, weight: .semibold, design: .serif)).italic().foregroundStyle(Theme.accent)
            Text("Today").font(.system(size: 16, design: .serif)).italic()
            Spacer()
            Text(store.concurso?.name ?? "").font(.callout).foregroundStyle(Theme.mute)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 12)
    }
}

private struct ClockPanel: View {
    @EnvironmentObject var store: Store

    var body: some View {
        let t = store.timer
        VStack(spacing: 16) {
            ring
                .frame(width: 330, height: 330)
                .contentShape(Circle())
                .onTapGesture { store.toggle() }
                .contextMenu { timerButtons(menu: true) }
                .help("Click to start or pause · right-click for more · Space")

            if !t.label.isEmpty && Norm.norm(t.label) != Norm.norm(selectedRow?.subject.name ?? "") {
                Text(t.label).font(.callout).foregroundStyle(Theme.mute)
            }

            HStack(spacing: 12) {
                Picker("Subject", selection: Binding(get: { store.timer.subjectId }, set: { store.selectSubject($0) })) {
                    Text("No subject").tag("")
                    ForEach(store.concSubjects) { row in Text(row.subject.name).tag(row.subject.id) }
                }
                Picker("Lesson", selection: Binding(get: { store.timer.lessonId }, set: { store.selectLesson($0) })) {
                    Text("No specific lesson").tag("")
                    if let row = selectedRow {
                        ForEach(store.lessons(of: row)) { l in
                            Text("\(l.state > 0 ? "✓ " : "")\(l.order). \(l.title)").tag(l.id)
                        }
                    }
                }
                .disabled(selectedRow == nil)
            }
            .disabled(t.phase == "focus")

            HStack(spacing: 10) { timerButtons(menu: false) }
        }
        .padding(22)
        .frame(maxWidth: .infinity)
        .background(Theme.panel, in: RoundedRectangle(cornerRadius: 18))
    }

    private var selectedRow: SubjectRow? { store.concSubjects.first { $0.id == store.timer.subjectId } }

    private var ring: some View {
        let goal = store.goalToday, today = store.todayMinutes
        let goalFrac = goal > 0 ? min(1, Double(today) / Double(goal)) : 0
        let phaseFrac = store.timer.phase == "idle" ? 0 : min(1, max(0, 1 - store.remainingMs / store.phaseLengthMs))
        return ZStack {
            Circle().stroke(Theme.line, lineWidth: 10)
            Circle().trim(from: 0, to: goalFrac)
                .stroke(Theme.accent, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .opacity(goalFrac > 0 ? 1 : 0)
            Circle().inset(by: 20).stroke(Theme.line, lineWidth: 3)
            Circle().inset(by: 20).trim(from: 0, to: phaseFrac)
                .stroke(Theme.mute, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .opacity(phaseFrac > 0 ? 1 : 0)
            VStack(spacing: 6) {
                Text(phaseLabel).font(.callout).foregroundStyle(Theme.mute)
                Text(Fmt.mmss(store.remainingMs))
                    .font(.system(size: 66, weight: .semibold, design: .serif))
                    .monospacedDigit()
                Text("\(Fmt.hm(today)) of \(Fmt.hm(goal)) today").font(.system(size: 17, design: .serif))
            }
        }
    }

    private var phaseLabel: String {
        let t = store.timer
        switch t.phase {
        case "focus": return t.paused ? "Focus paused" : "Focus"
        case "short": return t.paused ? "Break paused" : "Short break"
        case "long": return t.paused ? "Break paused" : "Long break"
        default:
            let done = store.intervalsToday, target = store.targetIntervals
            return done >= target ? "Ready · \(done) intervals today, goal met" : "Ready · interval \(done + 1) of \(target) today"
        }
    }

    @ViewBuilder
    private func timerButtons(menu: Bool) -> some View {
        let t = store.timer
        if t.phase == "idle" {
            Button("Start focus") { store.start() }.buttonStyle(.borderedProminent).tint(Theme.accent)
        } else {
            if t.paused {
                Button("Resume") { store.resume() }.buttonStyle(.borderedProminent).tint(Theme.accent)
            } else {
                Button("Pause") { store.pause() }
            }
            if t.phase == "focus" {
                Button("Stop and log") { store.stop() }
            } else {
                Button("Skip break") { store.skipBreak() }
            }
        }
    }
}

private struct SidePanel: View {
    @EnvironmentObject var store: Store

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            HStack(alignment: .top, spacing: 16) {
                stat(store.goalToday > 0 ? "\(Int(Double(store.todayMinutes) / Double(store.goalToday) * 100))%" : "–", "of today's goal")
                let e = store.editalProgress
                stat(e.total > 0 ? "\(Int((Double(e.done) / Double(e.total) * 100).rounded()))%" : "–", "edital, first pass")
                stat(Fmt.hm(store.allTimeMinutes), "studied in total")
            }
            if let cycle = store.cycleToday {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 8) {
                        Text("D\(cycle.day + 1) today").font(.system(size: 22, weight: .semibold, design: .serif))
                        Button { store.shiftCycle(-1) } label: { Image(systemName: "chevron.left") }.help("Previous cycle day")
                        Button { store.shiftCycle(1) } label: { Image(systemName: "chevron.right") }.help("Next cycle day")
                    }
                    .padding(.bottom, 6)
                    if cycle.items.isEmpty {
                        Text("Nothing set for this day.").foregroundStyle(Theme.mute).padding(.top, 8)
                    }
                    ForEach(Array(cycle.items.enumerated()), id: \.offset) { _, label in
                        cycleItem(label)
                    }
                }
            }
            let e = store.editalProgress
            Text("\(e.done) of \(e.total) lessons studied").font(.callout).foregroundStyle(Theme.mute)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(.system(size: 28, weight: .semibold, design: .serif)).lineLimit(1).minimumScaleFactor(0.6)
            Text(label).font(.caption).foregroundStyle(Theme.mute)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func cycleItem(_ label: String) -> some View {
        let row = store.linkLabel(label)
        return VStack(spacing: 0) {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(label).fontWeight(.semibold)
                    if let row {
                        let p = store.progress(row)
                        let next = store.nextLesson(row)
                        Text("\(p.done)/\(p.total) lessons" + (next.map { " · next: \($0.order). \($0.title)" } ?? " · first pass done"))
                            .font(.caption).foregroundStyle(Theme.mute).lineLimit(1)
                        ProgressView(value: p.total > 0 ? Double(p.done) / Double(p.total) : 0).tint(Theme.accent)
                    } else {
                        Text("Not linked to a subject").font(.caption).foregroundStyle(Theme.mute)
                    }
                }
                Spacer(minLength: 8)
                Button("Study this") { store.study(label: label) }.disabled(store.timer.phase == "focus")
            }
            .padding(.vertical, 10)
            Divider().overlay(Theme.line)
        }
    }
}
