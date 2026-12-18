import AppKit
import SwiftUI

private var stateNames: [String] { [L("Not started"), L("Studied"), L("Reviewed")] }

struct EditalView: View {
    @EnvironmentObject var store: Store
    @State private var openSubjects: Set<String> = []
    @State private var openTopics: Set<String> = []
    @State private var armed: String?
    @State private var renaming: String?
    @State private var renameText = ""
    @State private var renamingLesson: String?
    @State private var lessonTitle = ""
    @State private var addingTopicsFor: String?
    @State private var topicText = ""
    @State private var lessonText: [String: String] = [:]
    @State private var newSubject = ""
    @State private var newSubjectLessons = ""
    @State private var scanMessage = ""
    @State private var scanning = false

    var body: some View {
        let e = store.editalProgress
        let pct = e.total > 0 ? Int((Double(e.done) / Double(e.total) * 100).rounded()) : 0
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .center, spacing: 18) {
                    Text("\(pct)%").font(.system(size: 56, weight: .semibold, design: .serif)).foregroundStyle(Theme.accent)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L("First pass of the edital")).font(.system(size: 26, weight: .semibold, design: .serif))
                        Text(L("%ld of %ld lessons studied", e.done, e.total)).foregroundStyle(Theme.mute)
                    }
                    Bar(fraction: e.total > 0 ? Double(e.done) / Double(e.total) : 0, height: 10)
                }
                HStack(spacing: 12) {
                    Button(L("Find topics in the PDFs")) { scan() }.disabled(scanning)
                    Text(scanMessage).font(.caption).foregroundStyle(Theme.mute)
                }
                Text(L("Click a lesson's state to change it, or its name to open the PDF. Topics come from each PDF's bookmarks or contents page."))
                    .font(.caption).foregroundStyle(Theme.mute)

                ForEach(store.concSubjects) { row in
                    subjectBlock(row)
                    Divider().overlay(Theme.line)
                }

                addSubjectForm.padding(.top, 10)
            }
            .padding(24)
        }
    }

    // MARK: Subjects

    private func subjectBlock(_ row: SubjectRow) -> some View {
        let p = store.progress(row)
        let isOpen = Binding(get: { openSubjects.contains(row.id) },
                             set: { if $0 { openSubjects.insert(row.id) } else { openSubjects.remove(row.id) } })
        return DisclosureGroup(isExpanded: isOpen) {
            VStack(alignment: .leading, spacing: 8) {
                ForEach(store.lessons(of: row)) { l in lessonRow(l) }

                HStack(spacing: 8) {
                    Button(L("Add PDFs as lessons")) {
                        let urls = Picker2.pdfs(multiple: true)
                        if !urls.isEmpty { store.addPDFs(subjectId: row.id, urls: urls) }
                    }
                    Button(L("Rename")) { renaming = row.id; renameText = row.subject.name }
                    Button(armed == row.id ? L("Confirm: remove from this concurso") : L("Remove subject")) {
                        if armed == row.id { store.removeSubjectFromConcurso(row.id); armed = nil } else { armed = row.id }
                    }
                }
                .controlSize(.small)
                .padding(.top, 6)

                if renaming == row.id {
                    HStack {
                        TextField(L("Subject name"), text: $renameText).onSubmit { saveRename(row.id) }
                        Button(L("Save name")) { saveRename(row.id) }
                        Button(L("Cancel")) { renaming = nil }
                    }
                }

                HStack(alignment: .top) {
                    TextField(L("Add lessons without a PDF, one per line"),
                              text: Binding(get: { lessonText[row.id] ?? "" }, set: { lessonText[row.id] = $0 }), axis: .vertical)
                        .lineLimit(1...4)
                    Button(L("Add")) {
                        let titles = lines(lessonText[row.id] ?? "")
                        if !titles.isEmpty { store.addLessons(subjectId: row.id, titles: titles); lessonText[row.id] = "" }
                    }
                }
            }
            .padding(.vertical, 8)
        } label: {
            HStack(spacing: 14) {
                Text(row.subject.name).font(.system(size: 18, weight: .semibold, design: .serif))
                Spacer(minLength: 12)
                Bar(fraction: p.total > 0 ? Double(p.done) / Double(p.total) : 0).frame(maxWidth: 280)
                Text("\(p.done)/\(p.total) · \(p.total > 0 ? Int((Double(p.done) / Double(p.total) * 100).rounded()) : 0)%")
                    .monospacedDigit().frame(width: 96, alignment: .trailing)
            }
            .contentShape(Rectangle())
            .onTapGesture { isOpen.wrappedValue.toggle() }
        }
        .padding(.vertical, 4)
    }

    private func saveLessonTitle(_ id: String) {
        store.renameLesson(id, to: lessonTitle)
        renamingLesson = nil
    }

    private func saveRename(_ id: String) {
        let name = renameText.trimmingCharacters(in: .whitespaces)
        if !name.isEmpty { store.renameSubject(id, to: name) }
        renaming = nil
    }

    // MARK: Lessons

    private func lessonRow(_ l: Lesson) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 10) {
                Button(stateNames[min(2, max(0, l.state))]) { store.cycleLessonState(l.id) }
                    .buttonStyle(StateButtonStyle(state: l.state))
                if renamingLesson == l.id {
                    Text("\(l.order).")
                    TextField(L("Lesson title"), text: $lessonTitle).onSubmit { saveLessonTitle(l.id) }
                    Button(L("Save")) { saveLessonTitle(l.id) }.controlSize(.small)
                    Button(L("Cancel")) { renamingLesson = nil }.controlSize(.small)
                } else {
                    Button("\(l.order). \(l.title)") {
                        if let f = l.file { NSWorkspace.shared.open(Paths.expand(f)) }
                    }
                    .buttonStyle(.plain)
                    .disabled(l.file == nil)
                    .help(l.file == nil ? L("No PDF attached") : L("Open the PDF"))
                }
                Spacer(minLength: 8)
                Group {
                    Button(L("Rename")) { renamingLesson = l.id; lessonTitle = l.title }
                    if (l.topics ?? []).isEmpty {
                        Button(L("Add topics")) { addingTopicsFor = l.id; topicText = "" }
                    }
                    Button(l.file == nil ? L("Attach PDF") : L("Replace PDF")) {
                        if let url = Picker2.pdfs(multiple: false).first { store.attachPDF(lesson: l.id, url: url) }
                    }
                    Button(armed == l.id ? L("Confirm remove") : L("Remove")) {
                        if armed == l.id { store.removeLesson(l.id); armed = nil } else { armed = l.id }
                    }
                }
                .controlSize(.small)
            }
            if let ts = l.topics, !ts.isEmpty { topicsBlock(l, ts) }
            if addingTopicsFor == l.id && (l.topics ?? []).isEmpty { addTopicsForm(l) }
        }
        .padding(.leading, 4)
    }

    // MARK: Topics

    private func topicsBlock(_ l: Lesson, _ ts: [Topic]) -> some View {
        let done = ts.filter { $0.done == true }.count
        let prog = ts.filter { $0.done != true && $0.prog == true }.count
        let isOpen = Binding(get: { openTopics.contains(l.id) },
                             set: { if $0 { openTopics.insert(l.id) } else { openTopics.remove(l.id) } })
        return DisclosureGroup(isExpanded: isOpen) {
            VStack(alignment: .leading, spacing: 4) {
                ForEach(ts, id: \.id) { t in
                    let st = t.done == true ? 2 : t.prog == true ? 1 : 0
                    HStack(spacing: 8) {
                        TopicBox(state: st)
                            .onTapGesture { store.cycleTopic(lesson: l.id, topic: t.id) }
                            .help(L(["Not started", "In progress", "Done"][st]) + L(" · click to change"))
                        Text([t.num ?? "", t.title].filter { !$0.isEmpty }.joined(separator: " "))
                        if let page = t.page { Text(L("p. %ld", page)).foregroundStyle(Theme.mute) }
                        if st == 1 { Text(L("· in progress")).foregroundStyle(Theme.mute) }
                        Spacer()
                        Button { store.removeTopic(lesson: l.id, topic: t.id) } label: { Image(systemName: "xmark") }
                            .buttonStyle(.plain).foregroundStyle(Theme.mute).help(L("Remove topic"))
                    }
                    .font(.callout)
                }
                addTopicsForm(l)
            }
            .padding(.vertical, 4)
        } label: {
            Text(L(ts.count == 1 ? "%ld of %ld topic" : "%ld of %ld topics", done, ts.count) + (prog > 0 ? L(" · %ld in progress", prog) : ""))
                .font(.caption).foregroundStyle(Theme.mute)
                .contentShape(Rectangle())
                .onTapGesture { isOpen.wrappedValue.toggle() }
        }
        .padding(.leading, 120)
    }

    private func addTopicsForm(_ l: Lesson) -> some View {
        HStack(alignment: .top) {
            TextField(L("Add topics, one per line"), text: $topicText, axis: .vertical).lineLimit(1...6)
            Button(L("Add topics")) {
                let ls = lines(topicText)
                if !ls.isEmpty { store.addTopics(lesson: l.id, lines: ls); openTopics.insert(l.id) }
                topicText = ""; addingTopicsFor = nil
            }
        }
        .padding(.leading, (l.topics ?? []).isEmpty ? 120 : 0)
    }

    // MARK: New subject

    private var addSubjectForm: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitle(L("New subject"))
            HStack(alignment: .top) {
                TextField(L("Subject name"), text: $newSubject)
                TextField(L("Lessons, one per line"), text: $newSubjectLessons, axis: .vertical).lineLimit(1...6)
                Button(L("Add subject")) {
                    let name = newSubject.trimmingCharacters(in: .whitespaces)
                    guard !name.isEmpty else { return }
                    store.addSubject(name: name, titles: lines(newSubjectLessons))
                    newSubject = ""; newSubjectLessons = ""
                }
                .buttonStyle(.borderedProminent).tint(Theme.accent)
            }
        }
    }

    // MARK: Helpers

    private func lines(_ text: String) -> [String] {
        text.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    }

    private func scan() {
        let ids = store.lessonsWithoutTopics
        guard !ids.isEmpty else { scanMessage = L("Every PDF already has topics."); return }
        scanning = true
        Task {
            let r = await store.readTopics(for: ids) { i, n, title in scanMessage = L("Reading %ld of %ld: %@", i, n, title) }
            scanning = false
            scanMessage = L("Topics found in %ld of %ld PDFs", r.found, ids.count) + (r.failed > 0 ? L("; %ld couldn't be read.", r.failed) : ".")
        }
    }
}

/// The lesson state pill: plain, filled with the accent (studied) or green (reviewed).
private struct StateButtonStyle: ButtonStyle {
    var state: Int
    func makeBody(configuration: Configuration) -> some View {
        let fill: Color = state == 1 ? Theme.accent : state == 2 ? Color(nsColor: Theme.dynamic(0x53703f, 0xa3c784)) : .clear
        return configuration.label
            .font(.caption)
            .frame(width: 96, height: 24)
            .foregroundStyle(state == 0 ? Theme.ink : .white)
            .background(RoundedRectangle(cornerRadius: 6).fill(fill))
            .overlay(RoundedRectangle(cornerRadius: 6).stroke(state == 0 ? Theme.line : .clear))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

/// Empty, half-filled (in progress) or ticked (done).
private struct TopicBox: View {
    var state: Int
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 4).stroke(state == 0 ? Theme.mute : Theme.accent, lineWidth: 1.5)
            if state == 1 {
                HStack(spacing: 0) { Theme.accent; Color.clear }.clipShape(RoundedRectangle(cornerRadius: 4))
            }
            if state == 2 {
                RoundedRectangle(cornerRadius: 4).fill(Theme.accent)
                Image(systemName: "checkmark").font(.system(size: 10, weight: .bold)).foregroundStyle(.white)
            }
        }
        .frame(width: 16, height: 16)
        .contentShape(Rectangle())
    }
}
