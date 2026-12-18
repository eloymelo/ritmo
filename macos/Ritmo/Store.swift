import Foundation
import Combine

/// Reads and writes the data folder and runs the timer. Same rules as the web version (docs/data-format.md).
@MainActor
final class Store: ObservableObject {
    @Published var settings: AppSettings?
    @Published var subjects: [Subject] = []
    @Published var sessions: [Session] = []
    @Published var concurso: Concurso?
    @Published var timer = TimerState()
    @Published var now = Date()
    @Published var loadError: String?
    /// True when the data folder has no settings.json yet: the first-run setup shows instead of the app.
    @Published var needsSetup = false

    var dataDir = Paths.expand(Paths.defaultData)
    var onTick: (() -> Void)?
    private var ticker: Timer?
    private var lastDay = Day.key()

    init() {
        reload(includeTimer: true)
        let t = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        RunLoop.main.add(t, forMode: .common)   // keeps ticking while a menu is open
        ticker = t
    }

    // MARK: Files

    func file(_ name: String) -> URL { dataDir.appendingPathComponent(name) }

    func read<T: Decodable>(_ url: URL, _ type: T.Type) throws -> T? {
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        return try JSONDecoder().decode(T.self, from: Data(contentsOf: url))
    }

    func write<T: Encodable>(_ value: T, _ name: String) {
        let url = file(name)
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            let enc = JSONEncoder()
            enc.outputFormatting = [.prettyPrinted, .withoutEscapingSlashes]
            var data = try enc.encode(value)
            data.append(0x0a)
            try data.write(to: url, options: .atomic)   // temp file, then rename
        } catch {
            NSLog("Ritmo: couldn't save \(name): \(error)")
        }
    }

    /// Reads everything again. The timer is read only at launch: while the app runs, it owns timer.json.
    func reload(includeTimer: Bool = false) {
        do {
            let cfg = try? read(Paths.expand(Paths.config), Config.self)
            dataDir = Paths.expand(cfg?.dataDir ?? Paths.defaultData)
            guard let s = try read(file("settings.json"), AppSettings.self) else {
                settings = nil
                concurso = nil
                loadError = nil
                needsSetup = true
                return
            }
            needsSetup = false
            settings = s
            subjects = try read(file("subjects.json"), SubjectsFile.self)?.subjects ?? []
            sessions = try read(file("sessions.json"), SessionsFile.self)?.sessions ?? []
            if s.activeConcurso.isEmpty { concurso = nil } else { concurso = try read(file("concursos/\(s.activeConcurso).json"), Concurso.self) }
            loadError = nil
        } catch {
            needsSetup = false
            loadError = L("Ritmo couldn't read its data in %@: %@", dataDir.path, "\(error)")
            return
        }
        if includeTimer, let t = try? read(file("timer.json"), TimerState.self) {
            timer = t
            if isRunning && nowMs >= timer.endsAt { complete() }
        }
        advanceCycle()
    }

    func saveTimer() { write(timer, "timer.json") }

    func saveConcurso() {
        guard let c = concurso else { return }
        write(c, "concursos/\(c.id).json")
    }

    // MARK: Numbers

    var nowMs: Double { Date().timeIntervalSince1970 * 1000 }
    var isRunning: Bool { timer.phase != "idle" && !timer.paused }

    func goalFor(_ day: String) -> Int {
        var g = 0
        for e in settings?.goals ?? [] where e.from <= day { g = e.minutes }
        return g
    }

    /// Logged minutes per day (YYYY-MM-DD).
    var minutesByDay: [String: Int] {
        sessions.reduce(into: [:]) { $0[$1.date, default: 0] += $1.minutes }
    }

    func minutesOn(_ day: String) -> Int {
        sessions.reduce(0) { $0 + ($1.date == day ? $1.minutes : 0) }
    }

    /// Focus minutes of the interval in progress, not yet logged.
    var liveMinutes: Int {
        guard timer.phase == "focus" else { return 0 }
        let ms = timer.accum + (timer.paused ? 0 : nowMs - timer.segStart)
        return Int(ms / 60000)
    }

    var todayMinutes: Int { minutesOn(Day.key()) + liveMinutes }
    var goalToday: Int { goalFor(Day.key()) }
    var allTimeMinutes: Int { sessions.reduce(0) { $0 + $1.minutes } }

    var remainingMs: Double {
        guard let p = settings?.pomodoro else { return 0 }
        if timer.phase == "idle" { return Double(p.focus) * 60000 }
        if timer.paused { return timer.remaining }
        return timer.endsAt - nowMs
    }

    var phaseLengthMs: Double {
        guard let p = settings?.pomodoro else { return 1 }
        let m = timer.phase == "focus" ? p.focus : timer.phase == "long" ? p.long : p.short
        return Double(max(1, m)) * 60000
    }

    var intervalsToday: Int { timer.countDate == Day.key() ? timer.count : 0 }
    var targetIntervals: Int {
        guard let p = settings?.pomodoro, p.focus > 0 else { return 1 }
        return max(1, Int((Double(goalToday) / Double(p.focus)).rounded(.up)))
    }

    // MARK: Subjects

    var concSubjects: [SubjectRow] {
        guard let c = concurso else { return [] }
        return c.subjects.compactMap { cs in subjects.first { $0.id == cs.subjectId }.map { SubjectRow(cs: cs, subject: $0) } }
    }

    func lesson(_ id: String) -> Lesson? {
        for s in subjects { if let l = s.lessons.first(where: { $0.id == id }) { return l } }
        return nil
    }

    func lessons(of row: SubjectRow) -> [Lesson] { row.cs.lessons.compactMap { lesson($0) } }

    func progress(_ row: SubjectRow) -> (done: Int, total: Int) {
        let ls = lessons(of: row)
        return (ls.filter { $0.state >= 1 }.count, ls.count)
    }

    var editalProgress: (done: Int, total: Int) {
        var done = 0, total = 0
        for row in concSubjects { let p = progress(row); done += p.done; total += p.total }
        return (done, total)
    }

    func nextLesson(_ row: SubjectRow) -> Lesson? { lessons(of: row).first { $0.state == 0 } }

    /// Links a cycle label to a subject: by name or alias, or by the start of each word ("Conhec. Bancários").
    func linkLabel(_ label: String) -> SubjectRow? {
        let stripped = label.replacingOccurrences(of: #"\(.*?\)"#, with: "", options: .regularExpression)
        let n = Norm.norm(stripped)
        guard !n.isEmpty else { return nil }
        let rows = concSubjects
        if let hit = rows.first(where: { Norm.norm($0.subject.name) == n || ($0.subject.aliases ?? []).contains { Norm.norm($0) == n } }) { return hit }
        let lt = Norm.words(stripped)
        return rows.first { row in
            let st = Norm.words(row.subject.name)
            return st.count == lt.count && zip(lt, st).allSatisfy { $1.hasPrefix($0) }
        }
    }

    // MARK: Cycle

    var cycleToday: (day: Int, items: [String])? {
        guard let cy = concurso?.cycle, !cy.days.isEmpty else { return nil }
        let pos = min(max(0, cy.pos), cy.days.count - 1)
        return (pos, cy.days[pos])
    }

    /// Moves to the next cycle day after a day with study; a day off doesn't move it.
    func advanceCycle() {
        guard var c = concurso, var cy = c.cycle, !cy.days.isEmpty else { return }
        let today = Day.key()
        if let pd = cy.posDate {
            guard pd < today else { return }
            if minutesOn(pd) > 0 { cy.pos = (cy.pos + 1) % cy.days.count }
        }
        cy.posDate = today
        c.cycle = cy
        concurso = c
        saveConcurso()
    }

    func shiftCycle(_ by: Int) {
        guard var c = concurso, var cy = c.cycle, !cy.days.isEmpty else { return }
        cy.pos = ((cy.pos + by) % cy.days.count + cy.days.count) % cy.days.count
        cy.posDate = Day.key()
        c.cycle = cy
        concurso = c
        saveConcurso()
    }

    // MARK: Choosing what to study

    func selectSubject(_ id: String) {
        guard timer.phase != "focus" else { return }
        timer.subjectId = id
        timer.label = ""
        timer.lessonId = concSubjects.first { $0.id == id }.flatMap { nextLesson($0)?.id } ?? ""
        saveTimer()
    }

    func selectLesson(_ id: String) {
        guard timer.phase != "focus" else { return }
        timer.lessonId = id
        saveTimer()
    }

    func study(label: String) {
        guard timer.phase != "focus" else { return }
        let row = linkLabel(label)
        timer.label = label
        timer.subjectId = row?.id ?? ""
        timer.lessonId = row.flatMap { nextLesson($0)?.id } ?? ""
        saveTimer()
    }

    // MARK: Timer

    private func startPhase(_ phase: String) {
        guard let p = settings?.pomodoro else { return }
        let n = nowMs
        if phase == "focus" && timer.countDate != Day.key() { timer.count = 0; timer.countDate = Day.key() }
        let mins = phase == "focus" ? p.focus : phase == "long" ? p.long : p.short
        timer.phase = phase
        timer.endsAt = n + Double(mins) * 60000
        timer.remaining = 0
        timer.paused = false
        timer.segStart = n
        timer.accum = 0
        timer.startedAt = n
    }

    func start() {
        guard settings != nil, timer.phase != "focus" else { return }
        startPhase("focus")
        saveTimer()
    }

    func pause() {
        guard timer.phase != "idle", !timer.paused else { return }
        let n = nowMs
        timer.remaining = timer.endsAt - n
        if timer.phase == "focus" { timer.accum += n - timer.segStart }
        timer.paused = true
        saveTimer()
    }

    func resume() {
        guard timer.paused else { return }
        let n = nowMs
        timer.endsAt = n + timer.remaining
        timer.segStart = n
        timer.paused = false
        saveTimer()
    }

    /// Ends the focus interval early and logs the time so far.
    func stop() {
        guard timer.phase == "focus" else { return }
        logFocus(ms: timer.accum + (timer.paused ? 0 : nowMs - timer.segStart))
        timer.phase = "idle"
        timer.paused = false
        saveTimer()
    }

    func skipBreak() {
        guard timer.phase == "short" || timer.phase == "long" else { return }
        timer.phase = "idle"
        timer.paused = false
        saveTimer()
    }

    /// Left click on the ring, or Space.
    func toggle() {
        if timer.phase == "idle" { start() } else if timer.paused { resume() } else { pause() }
    }

    private func complete() {
        if timer.phase == "focus" {
            logFocus(ms: timer.accum + (timer.endsAt - timer.segStart))
            timer.count += 1
            let p = settings?.pomodoro ?? Pomodoro(focus: 40, short: 5, long: 15, longEvery: 4)
            let long = timer.count % max(1, p.longEvery) == 0
            startPhase(long ? "long" : "short")
            Notifier.post(L("Focus done. Take a %ld min break. Today: %@ of %@.", long ? p.long : p.short, Fmt.hm(minutesOn(Day.key())), Fmt.hm(goalToday)))
        } else {
            timer.phase = "idle"
            Notifier.post(L("Break over. Time for the next focus."))
        }
        saveTimer()
    }

    private func logFocus(ms: Double) {
        let minutes = Int((ms / 60000).rounded())
        guard minutes >= 1 else { return }
        // Read the file again first, so time added elsewhere since launch isn't lost.
        if let fresh = try? read(file("sessions.json"), SessionsFile.self) { sessions = fresh.sessions }
        let start = Date(timeIntervalSince1970: timer.startedAt / 1000)
        sessions.append(Session(
            id: Ids.make(), date: Day.key(start), start: Fmt.iso.string(from: start), minutes: minutes,
            subjectId: timer.subjectId.isEmpty ? nil : timer.subjectId,
            lessonId: timer.lessonId.isEmpty ? nil : timer.lessonId,
            label: timer.label, kind: "timer", planned: settings?.pomodoro.focus))
        write(SessionsFile(version: 1, sessions: sessions), "sessions.json")
    }

    private func tick() {
        now = Date()
        if isRunning && nowMs >= timer.endsAt { complete() }
        let today = Day.key()
        if today != lastDay { lastDay = today; advanceCycle() }
        onTick?()
    }
}
