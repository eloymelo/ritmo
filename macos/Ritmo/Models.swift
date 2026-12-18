import Foundation

// The data files, as documented in docs/data-format.md.
// Optional fields are the ones older files (from the web pilot) may leave out or set to null.

struct Config: Codable {
    var dataDir: String
}

struct Goal: Codable {
    var from: String
    var minutes: Int
}

struct Pomodoro: Codable {
    var focus: Int
    var short: Int
    var long: Int
    var longEvery: Int
}

struct AppSettings: Codable {
    var version: Int?
    var activeConcurso: String
    var goals: [Goal]
    var pomodoro: Pomodoro
    var applied: [String]?
}

struct Topic: Codable {
    var id: String
    var num: String?
    var title: String
    var page: Int?
    var done: Bool?
    var prog: Bool?
}

struct Lesson: Codable, Identifiable {
    var id: String
    var title: String
    var key: String?
    var order: Int
    var file: String?
    var state: Int
    var studiedOn: String?
    var topics: [Topic]?
}

struct Subject: Codable, Identifiable {
    var id: String
    var name: String
    var aliases: [String]?
    var lessons: [Lesson]
}

struct SubjectsFile: Codable {
    var version: Int?
    var subjects: [Subject]
}

struct Session: Codable, Identifiable {
    var id: String
    var date: String
    var start: String?
    var minutes: Int
    var subjectId: String?
    var lessonId: String?
    var label: String?
    var kind: String
    var planned: Int?
}

struct SessionsFile: Codable {
    var version: Int?
    var sessions: [Session]
}

struct ConcSubject: Codable {
    var subjectId: String
    var lessons: [String]
}

struct Cycle: Codable {
    var days: [[String]]
    var pos: Int
    var posDate: String?
}

struct Concurso: Codable {
    var version: Int?
    var id: String
    var name: String
    var folder: String?
    var subjects: [ConcSubject]
    var cycle: Cycle?
}

/// timer.json. Every key is optional when reading, because older files may lack some.
struct TimerState: Codable {
    var phase: String = "idle"          // idle, focus, short, long
    var count: Int = 0                  // focus intervals finished on countDate
    var countDate: String = ""
    var endsAt: Double = 0              // epoch ms
    var remaining: Double = 0           // ms left while paused
    var paused: Bool = false
    var segStart: Double = 0            // epoch ms when the current running stretch began
    var accum: Double = 0               // focus ms counted before the last pause
    var startedAt: Double = 0           // epoch ms when the phase began
    var subjectId: String = ""
    var lessonId: String = ""
    var label: String = ""

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        phase = try c.decodeIfPresent(String.self, forKey: .phase) ?? "idle"
        count = try c.decodeIfPresent(Int.self, forKey: .count) ?? 0
        countDate = try c.decodeIfPresent(String.self, forKey: .countDate) ?? ""
        endsAt = try c.decodeIfPresent(Double.self, forKey: .endsAt) ?? 0
        remaining = try c.decodeIfPresent(Double.self, forKey: .remaining) ?? 0
        paused = try c.decodeIfPresent(Bool.self, forKey: .paused) ?? false
        segStart = try c.decodeIfPresent(Double.self, forKey: .segStart) ?? 0
        accum = try c.decodeIfPresent(Double.self, forKey: .accum) ?? 0
        startedAt = try c.decodeIfPresent(Double.self, forKey: .startedAt) ?? 0
        subjectId = try c.decodeIfPresent(String.self, forKey: .subjectId) ?? ""
        lessonId = try c.decodeIfPresent(String.self, forKey: .lessonId) ?? ""
        label = try c.decodeIfPresent(String.self, forKey: .label) ?? ""
    }
}

/// A subject as used by the active concurso: the subject plus the lesson ids that count there.
struct SubjectRow: Identifiable {
    let cs: ConcSubject
    let subject: Subject
    var id: String { subject.id }
}
