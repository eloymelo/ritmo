import AppKit
import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var store: Store
    @State private var goalHours = 4
    @State private var goalMinutes = 0
    @State private var focus = 40
    @State private var shortBreak = 5
    @State private var longBreak = 15
    @State private var longEvery = 4
    @State private var cycle: [String] = Array(repeating: "", count: 7)
    @State private var chosenConcurso = ""
    @State private var concursos: [ConcursoEntry] = []
    @State private var importFolder: URL?
    @State private var plan: [ImportSubject] = []
    @State private var importName = ""
    @State private var importIntoCurrent = false
    @State private var message = ""
    @State private var unused: [Subject] = []
    @State private var armedDelete: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 30) {
                if !message.isEmpty { Text(message).padding(10).background(Theme.panel, in: RoundedRectangle(cornerRadius: 8)) }
                goalSection
                timerSection
                if store.concurso != nil { cycleSection }
                concursoSection
                if !unused.isEmpty { unusedSection }
                alertsSection
                dataSection
            }
            .frame(maxWidth: 820, alignment: .leading)
            .padding(24)
        }
        .onAppear(perform: loadFields)
    }

    private func loadFields() {
        let g = store.goalToday
        goalHours = g / 60; goalMinutes = g % 60
        if let p = store.settings?.pomodoro { focus = p.focus; shortBreak = p.short; longBreak = p.long; longEvery = p.longEvery }
        let days = store.concurso?.cycle?.days ?? []
        cycle = (0..<7).map { $0 < days.count ? days[$0].joined(separator: ", ") : "" }
        concursos = store.concursoList()
        unused = store.unusedSubjects()
        chosenConcurso = store.concurso?.id ?? ""
    }

    private func flash(_ text: String) {
        message = text
        Task { try? await Task.sleep(for: .seconds(4)); if message == text { message = "" } }
    }

    // MARK: Sections

    private var goalSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle("Daily goal")
            HStack(spacing: 12) {
                NumberField(label: "Hours", value: $goalHours, range: 0...16, unit: "h")
                NumberField(label: "Minutes", value: $goalMinutes, range: 0...59, step: 5, unit: "min")
                Button("Save goal") {
                    goalHours = min(max(goalHours, 0), 16); goalMinutes = min(max(goalMinutes, 0), 59)
                    store.setGoal(minutes: goalHours * 60 + goalMinutes)
                    flash("Daily goal saved: \(Fmt.hm(goalHours * 60 + goalMinutes)) from today.")
                }
                .buttonStyle(.borderedProminent).tint(Theme.accent)
            }
            Text("Earlier days keep the goal they had: " + (store.settings?.goals ?? []).map { "\(HistoryView.short($0.from)): \(Fmt.hm($0.minutes))" }.joined(separator: " · "))
                .font(.caption).foregroundStyle(Theme.mute)
        }
    }

    private var timerSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle("Timer")
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 18) { timerFields }
                VStack(alignment: .leading, spacing: 8) { timerFields }
            }
            Button("Save timer") {
                focus = min(max(focus, 1), 180); shortBreak = min(max(shortBreak, 1), 60)
                longBreak = min(max(longBreak, 1), 120); longEvery = min(max(longEvery, 1), 12)
                store.setPomodoro(Pomodoro(focus: focus, short: shortBreak, long: longBreak, longEvery: longEvery))
                flash("Timer saved.")
            }
        }
    }

    @ViewBuilder private var timerFields: some View {
        NumberField(label: "Focus", value: $focus, range: 1...180, unit: "min")
        NumberField(label: "Short break", value: $shortBreak, range: 1...60, unit: "min")
        NumberField(label: "Long break", value: $longBreak, range: 1...120, unit: "min")
        NumberField(label: "Long break after", value: $longEvery, range: 1...12, unit: "intervals")
    }

    private var cycleSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitle("Study cycle of \(store.concurso?.name ?? "")")
            Text("One line per day, items separated by commas. Items that match a subject's name link to it. The cycle moves to the next day after a day with study.")
                .font(.caption).foregroundStyle(Theme.mute)
            ForEach(0..<7, id: \.self) { i in
                HStack {
                    Text("D\(i + 1)").font(.system(.body, design: .serif)).frame(width: 34, alignment: .leading)
                    TextField("", text: $cycle[i])
                }
            }
            Button("Save cycle") {
                store.setCycle(days: cycle.map { $0.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty } })
                flash("Cycle saved.")
            }
        }
    }

    private var concursoSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle("Concursos")
            HStack {
                Picker("Active concurso", selection: $chosenConcurso) {
                    ForEach(concursos) { Text($0.name).tag($0.id) }
                }
                .frame(maxWidth: 420)
                Button("Switch") { store.switchConcurso(chosenConcurso); loadFields() }
                    .disabled(chosenConcurso == store.concurso?.id)
            }
            HStack {
                Button("Import a course folder…") {
                    guard let url = Picker2.folder(prompt: "Scan this folder") else { return }
                    do {
                        plan = try store.scanCourse(url)
                        importFolder = url
                        importName = url.lastPathComponent
                        if plan.isEmpty { flash("No subfolders with PDFs in that folder.") }
                    } catch { flash("Can't read that folder: \(error.localizedDescription)") }
                }
                Text("One subfolder per subject, numbered PDFs inside.").font(.caption).foregroundStyle(Theme.mute)
            }
            if !plan.isEmpty { importPlan }
        }
    }

    private var importPlan: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Found \(plan.count) subjects and \(plan.reduce(0) { $0 + $1.lessons.count }) lessons. Check the names; match a subject to one you already have to keep its progress. Lessons with the same title keep their state.")
                .font(.callout)
            Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 6) {
                GridRow {
                    Text("Folder").font(.caption).foregroundStyle(Theme.mute)
                    Text("Lessons").font(.caption).foregroundStyle(Theme.mute)
                    Text("Name").font(.caption).foregroundStyle(Theme.mute)
                    Text("Keep progress of").font(.caption).foregroundStyle(Theme.mute)
                }
                ForEach(plan.indices, id: \.self) { i in
                    GridRow {
                        Text(plan[i].folder).font(.caption)
                        Text("\(plan[i].lessons.count)").monospacedDigit()
                        TextField("Name", text: $plan[i].name)
                        Picker("", selection: $plan[i].match) {
                            Text("New subject").tag("")
                            ForEach(store.subjects) { Text($0.name).tag($0.id) }
                        }
                        .labelsHidden()
                    }
                }
            }
            HStack {
                Picker("Import into", selection: $importIntoCurrent) {
                    Text("A new concurso").tag(false)
                    if let c = store.concurso { Text("The current concurso (\(c.name))").tag(true) }
                }
                .frame(maxWidth: 420)
                if !importIntoCurrent { TextField("Concurso name", text: $importName).frame(maxWidth: 300) }
            }
            HStack {
                Button("Import") {
                    guard let folder = importFolder else { return }
                    store.applyImport(plan, name: importName.isEmpty ? folder.lastPathComponent : importName, folder: folder, intoCurrent: importIntoCurrent)
                    plan = []
                    loadFields()
                    flash("Imported. Use Find topics in the PDFs in Edital to read their topics.")
                }
                .buttonStyle(.borderedProminent).tint(Theme.accent)
                Button("Cancel") { plan = [] }
            }
        }
        .padding(14)
        .background(Theme.panel, in: RoundedRectangle(cornerRadius: 12))
    }

    private var unusedSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitle("Subjects no concurso uses")
            Text("Removing a subject from a concurso keeps it here, so its progress comes back if you add it again. Delete one for good if you don't need it. Its logged time stays in History, without the subject's name.")
                .font(.caption).foregroundStyle(Theme.mute)
            ForEach(unused) { s in
                HStack(spacing: 12) {
                    Text(s.name)
                    Text("\(s.lessons.count) lessons · \(Fmt.hm(store.minutesLogged(subject: s.id))) logged").font(.caption).foregroundStyle(Theme.mute)
                    Spacer()
                    Button(armedDelete == s.id ? "Confirm: delete for good" : "Delete") {
                        if armedDelete == s.id {
                            store.deleteSubjectForGood(s.id); armedDelete = nil; unused = store.unusedSubjects()
                            flash("Deleted \(s.name).")
                        } else { armedDelete = s.id }
                    }
                    .controlSize(.small)
                }
                Divider().overlay(Theme.line)
            }
        }
    }

    private var alertsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle("Alerts")
            Text("At the end of each focus and each break Ritmo shows a macOS notification with the system sound.")
                .font(.callout)
            HStack {
                Button("Send a test notification") { Notifier.post("This is how Ritmo tells you an interval or a break is over.") }
                Button("Open notification settings") {
                    if let url = URL(string: "x-apple.systempreferences:com.apple.Notifications-Settings.extension") { NSWorkspace.shared.open(url) }
                }
            }
        }
    }

    private var dataSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle("Data")
            Text("Saved as JSON in \(Store.tilde(store.dataDir))").font(.callout).textSelection(.enabled)
            HStack {
                Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting([store.file("settings.json")]) }
                Button("Use another folder…") {
                    if let url = Picker2.folder(prompt: "Use this folder") { store.setDataDir(url); loadFields() }
                }
            }
            Text("Changing the folder points Ritmo at another folder; files are not moved.").font(.caption).foregroundStyle(Theme.mute)
        }
    }
}
