import Foundation

extension Store {
    /// True when the folder already holds Ritmo data.
    static func hasData(_ url: URL) -> Bool {
        FileManager.default.fileExists(atPath: url.appendingPathComponent("settings.json").path)
    }

    /// First run: writes a new data folder, points config.json at it, then creates the first concurso,
    /// from a scanned course folder when there is one. Files already in the folder are kept.
    func createData(at url: URL, goalMinutes: Int, concursoName: String, courseFolder: URL?, plan: [ImportSubject]) {
        dataDir = url
        let fm = FileManager.default
        let pomodoro = Pomodoro(focus: 40, short: 5, long: 15, longEvery: 4)
        write(AppSettings(version: 1, activeConcurso: "", goals: [Goal(from: Day.key(), minutes: goalMinutes)],
                          pomodoro: pomodoro, applied: nil), "settings.json")
        if !fm.fileExists(atPath: file("subjects.json").path) { write(SubjectsFile(version: 1, subjects: []), "subjects.json") }
        if !fm.fileExists(atPath: file("sessions.json").path) { write(SessionsFile(version: 1, sessions: []), "sessions.json") }

        setDataDir(url)   // writes config.json and reads the new folder
        guard !needsSetup else { return }   // settings.json couldn't be written

        let trimmed = concursoName.trimmingCharacters(in: .whitespacesAndNewlines)
        if let folder = courseFolder, !plan.isEmpty {
            applyImport(plan, name: trimmed.isEmpty ? folder.lastPathComponent : trimmed, folder: folder, intoCurrent: false)
        } else {
            let c = makeConcurso(name: trimmed.isEmpty ? L("My concurso") : trimmed, folder: nil)
            concurso = c
            settings?.activeConcurso = c.id
            saveConcurso()
            saveSettings()
        }
    }
}
