import AppKit
import Foundation

/// A subject found in a course folder, before it's imported.
struct ImportSubject: Identifiable {
    struct PDF { var order: Int; var title: String; var file: String }
    let id = UUID()
    var folder: String
    var name: String
    var lessons: [PDF]
    var match: String          // id of an existing subject to merge into, or "" for a new one
}

struct ConcursoEntry: Identifiable { let id: String; let name: String }

extension Store {
    // MARK: Saving

    func saveSubjects() { write(SubjectsFile(version: 1, subjects: subjects), "subjects.json") }
    func saveSettings() { if let s = settings { write(s, "settings.json") } }

    /// Re-reads sessions.json before a change, so nothing logged elsewhere since launch is lost.
    private func refreshSessions() {
        if let fresh = try? read(file("sessions.json"), SessionsFile.self) { sessions = fresh.sessions }
    }

    static func tilde(_ url: URL) -> String { (url.path as NSString).abbreviatingWithTildeInPath }

    private func editLesson(_ id: String, _ change: (inout Lesson) -> Void) {
        for si in subjects.indices {
            if let li = subjects[si].lessons.firstIndex(where: { $0.id == id }) {
                change(&subjects[si].lessons[li])
                return
            }
        }
    }

    private func concIndex(of subjectId: String) -> Int? { concurso?.subjects.firstIndex { $0.subjectId == subjectId } }

    // MARK: Lessons and topics

    /// Not started → studied → reviewed → not started.
    func cycleLessonState(_ id: String) {
        editLesson(id) { l in
            l.state = (l.state + 1) % 3
            l.studiedOn = l.state > 0 ? (l.studiedOn ?? Day.key()) : nil
        }
        saveSubjects()
    }

    /// Not started → in progress → done. All topics done marks the lesson studied.
    func cycleTopic(lesson id: String, topic tid: String) {
        editLesson(id) { l in
            guard var ts = l.topics, let i = ts.firstIndex(where: { $0.id == tid }) else { return }
            let st = ((ts[i].done == true ? 2 : ts[i].prog == true ? 1 : 0) + 1) % 3
            ts[i].prog = st == 1
            ts[i].done = st == 2
            l.topics = ts
            if ts.allSatisfy({ $0.done == true }) && l.state == 0 { l.state = 1; l.studiedOn = Day.key() }
        }
        saveSubjects()
    }

    /// Changes the title shown. The lesson's key keeps the file's title, so a later import still recognises it.
    func renameLesson(_ id: String, to title: String) {
        let t = title.trimmingCharacters(in: .whitespaces)
        guard !t.isEmpty else { return }
        editLesson(id) { $0.title = t }
        saveSubjects()
    }

    func addTopics(lesson id: String, lines: [String]) {
        let re = try? NSRegularExpression(pattern: #"^(\d+(?:\.\d+)*)\.?\s+(.*)$"#)
        let new = lines.map { line -> Topic in
            let r = NSRange(line.startIndex..., in: line)
            if let m = re?.firstMatch(in: line, range: r), let n = Range(m.range(at: 1), in: line), let t = Range(m.range(at: 2), in: line) {
                return Topic(id: Ids.make(), num: String(line[n]), title: String(line[t]), page: nil, done: false, prog: false)
            }
            return Topic(id: Ids.make(), num: "", title: line, page: nil, done: false, prog: false)
        }
        editLesson(id) { l in l.topics = (l.topics ?? []) + new }
        saveSubjects()
    }

    func removeTopic(lesson id: String, topic tid: String) {
        editLesson(id) { l in l.topics?.removeAll { $0.id == tid } }
        saveSubjects()
    }

    func addLessons(subjectId: String, titles: [String]) {
        guard let si = subjects.firstIndex(where: { $0.id == subjectId }), let ci = concIndex(of: subjectId) else { return }
        var order = subjects[si].lessons.map(\.order).max() ?? 0
        for t in titles {
            if let existing = subjects[si].lessons.first(where: { Norm.norm($0.title) == Norm.norm(t) && !concurso!.subjects[ci].lessons.contains($0.id) }) {
                concurso!.subjects[ci].lessons.append(existing.id)
                continue
            }
            order += 1
            let l = Lesson(id: Ids.make(), title: t, key: "\(order) \(Norm.norm(t))", order: order, file: nil, state: 0, studiedOn: nil, topics: nil)
            subjects[si].lessons.append(l)
            concurso!.subjects[ci].lessons.append(l.id)
        }
        saveSubjects(); saveConcurso()
    }

    /// A subject with the same name comes back with its progress and hours.
    func addSubject(name: String, titles: [String]) {
        guard concurso != nil else { return }
        let sid: String
        if let s = subjects.first(where: { Norm.norm($0.name) == Norm.norm(name) }) { sid = s.id } else {
            sid = Ids.make()
            subjects.append(Subject(id: sid, name: name, aliases: [], lessons: []))
        }
        if concIndex(of: sid) == nil { concurso!.subjects.append(ConcSubject(subjectId: sid, lessons: [])) }
        saveSubjects(); saveConcurso()
        if !titles.isEmpty { addLessons(subjectId: sid, titles: titles) }
    }

    func renameSubject(_ id: String, to name: String) {
        guard let si = subjects.firstIndex(where: { $0.id == id }), !name.isEmpty else { return }
        if !(subjects[si].aliases ?? []).contains(subjects[si].name) { subjects[si].aliases = (subjects[si].aliases ?? []) + [subjects[si].name] }
        subjects[si].name = name
        saveSubjects()
    }

    /// Lesson ids used by concursos other than the active one.
    func lessonIdsInOtherConcursos() -> Set<String> {
        var ids = Set<String>()
        for entry in concursoList() where entry.id != concurso?.id {
            if let c = try? read(file("concursos/\(entry.id).json"), Concurso.self) { for cs in c.subjects { ids.formUnion(cs.lessons) } }
        }
        return ids
    }

    /// Removes a lesson from this concurso, and from the subject unless another concurso uses it. Logged time stays.
    func removeLesson(_ id: String) {
        guard concurso != nil else { return }
        for i in concurso!.subjects.indices { concurso!.subjects[i].lessons.removeAll { $0 == id } }
        if !lessonIdsInOtherConcursos().contains(id) {
            for si in subjects.indices { subjects[si].lessons.removeAll { $0.id == id } }
        }
        saveSubjects(); saveConcurso()
    }

    /// Subjects that no concurso uses any more (kept so their progress can come back).
    func unusedSubjects() -> [Subject] {
        var used = Set<String>()
        for entry in concursoList() {
            let c: Concurso? = entry.id == concurso?.id ? concurso : ((try? read(file("concursos/\(entry.id).json"), Concurso.self)) ?? nil)
            for cs in c?.subjects ?? [] { used.insert(cs.subjectId) }
        }
        return subjects.filter { !used.contains($0.id) }
    }

    /// Deletes a subject no concurso uses, with its lessons and topics. Logged time stays in History, without the subject.
    func deleteSubjectForGood(_ id: String) {
        guard unusedSubjects().contains(where: { $0.id == id }) else { return }
        subjects.removeAll { $0.id == id }
        saveSubjects()
    }

    func minutesLogged(subject id: String) -> Int {
        sessions.reduce(0) { $0 + ($1.subjectId == id ? $1.minutes : 0) }
    }

    /// Takes the subject out of this concurso. Its lessons, progress and hours are kept.
    func removeSubjectFromConcurso(_ id: String) {
        concurso?.subjects.removeAll { $0.subjectId == id }
        saveConcurso()
    }

    // MARK: PDFs

    func attachPDF(lesson id: String, url: URL) {
        editLesson(id) { l in l.file = Store.tilde(url); l.topics = nil }
        saveSubjects()
        Task { await readTopics(for: [id]) }
    }

    func addPDFs(subjectId: String, urls: [URL]) {
        guard let si = subjects.firstIndex(where: { $0.id == subjectId }), let ci = concIndex(of: subjectId) else { return }
        var order = subjects[si].lessons.map(\.order).max() ?? 0
        var added: [String] = []
        for url in urls.sorted(by: { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }) {
            let parsed = Store.parsePDFName(url.lastPathComponent)
            let o = parsed.order ?? (order + 1)
            order = max(order, o)
            let l = Lesson(id: Ids.make(), title: parsed.title, key: "\(o) \(Norm.norm(parsed.title))", order: o,
                           file: Store.tilde(url), state: 0, studiedOn: nil, topics: nil)
            subjects[si].lessons.append(l)
            concurso!.subjects[ci].lessons.append(l.id)
            added.append(l.id)
        }
        let orderOf = Dictionary(uniqueKeysWithValues: subjects[si].lessons.map { ($0.id, $0.order) })
        concurso!.subjects[ci].lessons.sort { (orderOf[$0] ?? 0) < (orderOf[$1] ?? 0) }
        saveSubjects(); saveConcurso()
        Task { await readTopics(for: added) }
    }

    static func parsePDFName(_ name: String) -> (order: Int?, title: String) {
        let re = try? NSRegularExpression(pattern: #"^\s*(\d+)\s*[.\-)]?\s*(.*?)\.pdf$"#, options: [.caseInsensitive])
        let r = NSRange(name.startIndex..., in: name)
        if let m = re?.firstMatch(in: name, range: r), let o = Range(m.range(at: 1), in: name), let t = Range(m.range(at: 2), in: name) {
            let title = String(name[t]).trimmingCharacters(in: .whitespaces)
            return (Int(name[o]), title.isEmpty ? name : title)
        }
        return (nil, name.replacingOccurrences(of: #"\.pdf$"#, with: "", options: [.regularExpression, .caseInsensitive]))
    }

    /// Reads topics for the given lessons in the background. Returns how many found topics and how many failed.
    @discardableResult
    func readTopics(for ids: [String], progress: ((Int, Int, String) -> Void)? = nil) async -> (found: Int, failed: Int) {
        var found = 0, failed = 0
        for (i, id) in ids.enumerated() {
            guard let l = lesson(id), let path = l.file else { continue }
            progress?(i + 1, ids.count, l.title)
            let url = Paths.expand(path)
            let topics = await Task.detached(priority: .userInitiated) { PDFTopics.read(url) }.value
            if let topics {
                editLesson(id) { $0.topics = topics }
                if !topics.isEmpty { found += 1 }
            } else { failed += 1 }
            if i % 10 == 9 { saveSubjects() }
        }
        saveSubjects()
        return (found, failed)
    }

    /// Lessons of this concurso that have a PDF but no topics yet.
    var lessonsWithoutTopics: [String] {
        concSubjects.flatMap { lessons(of: $0) }.filter { $0.file != nil && ($0.topics ?? []).isEmpty }.map(\.id)
    }

    // MARK: Sessions

    func addManualSession(date: Date, minutes: Int, subjectId: String) {
        guard minutes > 0 else { return }
        refreshSessions()
        sessions.append(Session(id: Ids.make(), date: Day.key(date), start: nil, minutes: minutes,
                                subjectId: subjectId.isEmpty ? nil : subjectId, lessonId: nil, label: "", kind: "manual", planned: nil))
        write(SessionsFile(version: 1, sessions: sessions), "sessions.json")
    }

    func deleteSession(_ id: String) {
        refreshSessions()
        sessions.removeAll { $0.id == id }
        write(SessionsFile(version: 1, sessions: sessions), "sessions.json")
    }

    // MARK: Settings

    /// The goal from today on; earlier days keep theirs.
    func setGoal(minutes: Int) {
        guard minutes > 0, settings != nil else { return }
        let k = Day.key()
        settings!.goals.removeAll { $0.from == k }
        settings!.goals.append(Goal(from: k, minutes: minutes))
        settings!.goals.sort { $0.from < $1.from }
        saveSettings()
    }

    func setPomodoro(_ p: Pomodoro) {
        guard p.focus > 0, p.short > 0, p.long > 0, p.longEvery > 0 else { return }
        settings?.pomodoro = p
        saveSettings()
    }

    func setCycle(days: [[String]]) {
        guard concurso != nil else { return }
        var cy = concurso!.cycle ?? Cycle(days: [], pos: 0, posDate: Day.key())
        cy.days = days
        cy.pos = min(cy.pos, max(0, days.count - 1))
        concurso!.cycle = cy
        saveConcurso()
    }

    func concursoList() -> [ConcursoEntry] {
        let dir = file("concursos")
        let files = (try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)) ?? []
        return files.filter { $0.pathExtension == "json" }.compactMap { url in
            let c: Concurso? = (try? read(url, Concurso.self)) ?? nil
            return c.map { ConcursoEntry(id: $0.id, name: $0.name) }
        }.sorted { $0.name < $1.name }
    }

    func switchConcurso(_ id: String) {
        guard id != concurso?.id, let c = try? read(file("concursos/\(id).json"), Concurso.self) else { return }
        concurso = c
        settings?.activeConcurso = id
        saveSettings()
        if timer.phase != "focus" { timer.subjectId = ""; timer.lessonId = ""; timer.label = ""; saveTimer() }
        advanceCycle()
    }

    /// Points Ritmo at another data folder. Files are not moved.
    func setDataDir(_ url: URL) {
        let cfgURL = Paths.expand(Paths.config)
        try? FileManager.default.createDirectory(at: cfgURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        if let data = try? JSONEncoder().encode(Config(dataDir: Store.tilde(url))) { try? data.write(to: cfgURL, options: .atomic) }
        reload()
    }

    /// A new, empty concurso with an id made from its name that no other concurso uses. Not saved yet.
    func makeConcurso(name: String, folder: URL?) -> Concurso {
        let base = Norm.norm(name).replacingOccurrences(of: " ", with: "-")
        let taken = Set(concursoList().map(\.id))
        var id = base.isEmpty ? "concurso" : base, n = 2
        while taken.contains(id) { id = "\(base.isEmpty ? "concurso" : base)-\(n)"; n += 1 }
        return Concurso(version: 1, id: id, name: name, folder: folder.map { Store.tilde($0) }, subjects: [],
                        cycle: Cycle(days: Array(repeating: [], count: 7), pos: 0, posDate: Day.key()))
    }

    // MARK: Import

    func scanCourse(_ root: URL) throws -> [ImportSubject] {
        let fm = FileManager.default
        let dirs = try fm.contentsOfDirectory(at: root, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles])
            .filter { (try? $0.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true }
            .sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
        var out: [ImportSubject] = []
        for dir in dirs {
            let pdfs = ((try? fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])) ?? [])
                .filter { $0.pathExtension.lowercased() == "pdf" }
            let lessons = pdfs.map { url -> ImportSubject.PDF in
                let p = Store.parsePDFName(url.lastPathComponent)
                return ImportSubject.PDF(order: p.order ?? 0, title: p.title, file: Store.tilde(url))
            }.sorted { $0.order != $1.order ? $0.order < $1.order : $0.title < $1.title }
            guard !lessons.isEmpty else { continue }
            let folder = dir.lastPathComponent
            let name = Norm.pretty(folder)
            let match = subjects.first { Norm.norm($0.name) == Norm.norm(name) || ($0.aliases ?? []).contains { Norm.norm($0) == Norm.norm(folder) } }?.id ?? ""
            out.append(ImportSubject(folder: folder, name: name, lessons: lessons, match: match))
        }
        return out
    }

    /// Imports the scanned subjects into a new concurso, or into the active one. Lessons with the same order and title keep their progress.
    func applyImport(_ plan: [ImportSubject], name: String, folder: URL, intoCurrent: Bool) {
        var conc: Concurso
        if intoCurrent, let c = concurso { conc = c } else { conc = makeConcurso(name: name, folder: folder) }
        for ps in plan {
            let si: Int
            if !ps.match.isEmpty, let i = subjects.firstIndex(where: { $0.id == ps.match }) {
                si = i
                if !(subjects[i].aliases ?? []).contains(ps.folder) { subjects[i].aliases = (subjects[i].aliases ?? []) + [ps.folder] }
            } else {
                subjects.append(Subject(id: Ids.make(), name: ps.name, aliases: [ps.folder], lessons: []))
                si = subjects.count - 1
            }
            let sid = subjects[si].id
            let ci: Int
            if let i = conc.subjects.firstIndex(where: { $0.subjectId == sid }) { ci = i } else {
                conc.subjects.append(ConcSubject(subjectId: sid, lessons: []))
                ci = conc.subjects.count - 1
            }
            for pdf in ps.lessons {
                let key = "\(pdf.order) \(Norm.norm(pdf.title))"
                var lid: String? = subjects[si].lessons.first { $0.key == key }?.id
                if lid == nil {
                    let same = subjects[si].lessons.filter { Norm.norm($0.title) == Norm.norm(pdf.title) && !conc.subjects[ci].lessons.contains($0.id) }
                    if same.count == 1 && ps.lessons.filter({ Norm.norm($0.title) == Norm.norm(pdf.title) }).count == 1 { lid = same[0].id }
                }
                if let id = lid, let li = subjects[si].lessons.firstIndex(where: { $0.id == id }) {
                    if subjects[si].lessons[li].file == nil { subjects[si].lessons[li].file = pdf.file }
                } else {
                    let l = Lesson(id: Ids.make(), title: pdf.title, key: key, order: pdf.order, file: pdf.file, state: 0, studiedOn: nil, topics: nil)
                    subjects[si].lessons.append(l)
                    lid = l.id
                }
                if let id = lid, !conc.subjects[ci].lessons.contains(id) { conc.subjects[ci].lessons.append(id) }
            }
        }
        concurso = conc
        settings?.activeConcurso = conc.id
        saveSubjects(); saveConcurso(); saveSettings()
    }
}
