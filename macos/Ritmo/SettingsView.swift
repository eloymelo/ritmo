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
    @State private var language = Lang.chosen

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
                languageSection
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
            SectionTitle(L("Daily goal"))
            HStack(spacing: 12) {
                NumberField(label: L("Hours"), value: $goalHours, range: 0...16, unit: "h")
                NumberField(label: L("Minutes"), value: $goalMinutes, range: 0...59, step: 5, unit: "min")
                Button(L("Save goal")) {
                    goalHours = min(max(goalHours, 0), 16); goalMinutes = min(max(goalMinutes, 0), 59)
                    store.setGoal(minutes: goalHours * 60 + goalMinutes)
                    flash(L("Daily goal saved: %@ from today.", Fmt.hm(goalHours * 60 + goalMinutes)))
                }
                .buttonStyle(.borderedProminent).tint(Theme.accent)
            }
            Text(L("Earlier days keep the goal they had: ") + (store.settings?.goals ?? []).map { "\(HistoryView.short($0.from)): \(Fmt.hm($0.minutes))" }.joined(separator: " · "))
                .font(.caption).foregroundStyle(Theme.mute)
        }
    }

    private var timerSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(L("Timer"))
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 18) { timerFields }
                VStack(alignment: .leading, spacing: 8) { timerFields }
            }
            Button(L("Save timer")) {
                focus = min(max(focus, 1), 180); shortBreak = min(max(shortBreak, 1), 60)
                longBreak = min(max(longBreak, 1), 120); longEvery = min(max(longEvery, 1), 12)
                store.setPomodoro(Pomodoro(focus: focus, short: shortBreak, long: longBreak, longEvery: longEvery))
                flash(L("Timer saved."))
            }
        }
    }

    @ViewBuilder private var timerFields: some View {
        NumberField(label: L("Focus"), value: $focus, range: 1...180, unit: "min")
        NumberField(label: L("Short break"), value: $shortBreak, range: 1...60, unit: "min")
        NumberField(label: L("Long break"), value: $longBreak, range: 1...120, unit: "min")
        NumberField(label: L("Long break after"), value: $longEvery, range: 1...12, unit: L("intervals"))
    }

    private var cycleSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitle(L("Study cycle of %@", store.concurso?.name ?? ""))
            Text(L("One line per day, items separated by commas. Items that match a subject's name link to it. The cycle moves to the next day after a day with study."))
                .font(.caption).foregroundStyle(Theme.mute)
            ForEach(0..<7, id: \.self) { i in
                HStack {
                    Text("D\(i + 1)").font(.system(.body, design: .serif)).frame(width: 34, alignment: .leading)
                    TextField("", text: $cycle[i])
                }
            }
            Button(L("Save cycle")) {
                store.setCycle(days: cycle.map { $0.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty } })
                flash(L("Cycle saved."))
            }
        }
    }

    private var concursoSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(L("Concursos"))
            HStack {
                Picker(L("Active concurso"), selection: $chosenConcurso) {
                    ForEach(concursos) { Text($0.name).tag($0.id) }
                }
                .frame(maxWidth: 420)
                Button(L("Switch")) { store.switchConcurso(chosenConcurso); loadFields() }
                    .disabled(chosenConcurso == store.concurso?.id)
            }
            HStack {
                Button(L("Import a course folder…")) {
                    guard let url = Picker2.folder(prompt: L("Scan this folder")) else { return }
                    do {
                        plan = try store.scanCourse(url)
                        importFolder = url
                        importName = url.lastPathComponent
                        if plan.isEmpty { flash(L("No subfolders with PDFs in that folder.")) }
                    } catch { flash(L("Can't read that folder: %@", error.localizedDescription)) }
                }
                Text(L("One subfolder per subject, numbered PDFs inside.")).font(.caption).foregroundStyle(Theme.mute)
            }
            if !plan.isEmpty { importPlan }
        }
    }

    private var importPlan: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L("Found %ld subjects and %ld lessons. Check the names; match a subject to one you already have to keep its progress. Lessons with the same title keep their state.", plan.count, plan.reduce(0) { $0 + $1.lessons.count }))
                .font(.callout)
            Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 6) {
                GridRow {
                    Text(L("Folder")).font(.caption).foregroundStyle(Theme.mute)
                    Text(L("Lessons")).font(.caption).foregroundStyle(Theme.mute)
                    Text(L("Name")).font(.caption).foregroundStyle(Theme.mute)
                    Text(L("Keep progress of")).font(.caption).foregroundStyle(Theme.mute)
                }
                ForEach(plan.indices, id: \.self) { i in
                    GridRow {
                        Text(plan[i].folder).font(.caption)
                        Text("\(plan[i].lessons.count)").monospacedDigit()
                        TextField(L("Name"), text: $plan[i].name)
                        Picker("", selection: $plan[i].match) {
                            Text(L("New subject")).tag("")
                            ForEach(store.subjects) { Text($0.name).tag($0.id) }
                        }
                        .labelsHidden()
                    }
                }
            }
            HStack {
                Picker(L("Import into"), selection: $importIntoCurrent) {
                    Text(L("A new concurso")).tag(false)
                    if let c = store.concurso { Text(L("The current concurso (%@)", c.name)).tag(true) }
                }
                .frame(maxWidth: 420)
                if !importIntoCurrent { TextField(L("Concurso name"), text: $importName).frame(maxWidth: 300) }
            }
            HStack {
                Button(L("Import")) {
                    guard let folder = importFolder else { return }
                    store.applyImport(plan, name: importName.isEmpty ? folder.lastPathComponent : importName, folder: folder, intoCurrent: importIntoCurrent)
                    plan = []
                    loadFields()
                    flash(L("Imported. Use Find topics in the PDFs in Edital to read their topics."))
                }
                .buttonStyle(.borderedProminent).tint(Theme.accent)
                Button(L("Cancel")) { plan = [] }
            }
        }
        .padding(14)
        .background(Theme.panel, in: RoundedRectangle(cornerRadius: 12))
    }

    private var unusedSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitle(L("Subjects no concurso uses"))
            Text(L("Removing a subject from a concurso keeps it here, so its progress comes back if you add it again. Delete one for good if you don't need it. Its logged time stays in History, without the subject's name."))
                .font(.caption).foregroundStyle(Theme.mute)
            ForEach(unused) { s in
                HStack(spacing: 12) {
                    Text(s.name)
                    Text(L("%ld lessons · %@ logged", s.lessons.count, Fmt.hm(store.minutesLogged(subject: s.id)))).font(.caption).foregroundStyle(Theme.mute)
                    Spacer()
                    Button(armedDelete == s.id ? L("Confirm: delete for good") : L("Delete")) {
                        if armedDelete == s.id {
                            store.deleteSubjectForGood(s.id); armedDelete = nil; unused = store.unusedSubjects()
                            flash(L("Deleted %@.", s.name))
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
            SectionTitle(L("Alerts"))
            Text(L("At the end of each focus and each break Ritmo shows a macOS notification with the system sound."))
                .font(.callout)
            HStack {
                Button(L("Send a test notification")) { Notifier.post(L("This is how Ritmo tells you an interval or a break is over.")) }
                Button(L("Open notification settings")) {
                    if let url = URL(string: "x-apple.systempreferences:com.apple.Notifications-Settings.extension") { NSWorkspace.shared.open(url) }
                }
            }
        }
    }

    private var languageSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(L("Language"))
            HStack(spacing: 12) {
                Picker(L("Language"), selection: $language) {
                    ForEach(Lang.choices, id: \.code) { c in Text(c.code.isEmpty ? L(c.name) : c.name).tag(c.code) }
                }
                .labelsHidden()
                .frame(maxWidth: 220)
                .onChange(of: language) { _, new in Lang.choose(new) }
                if language != Lang.atLaunch {
                    Button(L("Restart Ritmo")) { Lang.relaunch() }
                        .buttonStyle(.borderedProminent).tint(Theme.accent)
                }
            }
            Text(language != Lang.atLaunch
                 ? L("Ritmo shows the new language after a restart. A running timer keeps going.")
                 : L("System follows the language of your Mac. Your subjects, lessons and topics stay as you wrote them."))
                .font(.caption).foregroundStyle(Theme.mute)
        }
    }

    private var dataSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(L("Data"))
            Text(L("Saved as JSON in %@", Store.tilde(store.dataDir))).font(.callout).textSelection(.enabled)
            HStack {
                Button(L("Show in Finder")) { NSWorkspace.shared.activateFileViewerSelecting([store.file("settings.json")]) }
                Button(L("Use another folder…")) {
                    if let url = Picker2.folder(prompt: L("Use this folder")) { store.setDataDir(url); loadFields() }
                }
            }
            Text(L("Changing the folder points Ritmo at another folder; files are not moved.")).font(.caption).foregroundStyle(Theme.mute)
        }
    }
}
