import SwiftUI

/// First run: where the data lives, the daily goal and the first concurso.
/// Shown instead of the app while the data folder has no settings.json.
struct SetupView: View {
    @EnvironmentObject var store: Store
    @State private var folder = Paths.expand(Paths.defaultData)
    @State private var configured = false   // config.json points at a folder that has no data
    @State private var hours = 4
    @State private var minutes = 0
    @State private var name = ""
    @State private var course: URL?
    @State private var plan: [ImportSubject] = []
    @State private var message = ""

    private var existing: Bool { Store.hasData(folder) }
    private var lessonCount: Int { plan.reduce(0) { $0 + $1.lessons.count } }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(L("Welcome to Ritmo")).font(.system(size: 32, weight: .semibold, design: .serif))
                    Text(L("Three things to start: where Ritmo keeps your data, your daily goal and your first concurso. You can change all of them later in Settings."))
                        .foregroundStyle(Theme.mute)
                        .fixedSize(horizontal: false, vertical: true)
                }

                step(1, L("Data folder")) {
                    HStack(spacing: 12) {
                        Text(Store.tilde(folder)).lineLimit(1).truncationMode(.middle).textSelection(.enabled)
                        Spacer()
                        Button(L("Change…")) {
                            if let url = Picker2.folder(prompt: L("Use this folder")) { folder = url; configured = false; message = "" }
                        }
                    }
                    Text(folderNote).font(.caption).foregroundStyle(existing ? Theme.accent : Theme.mute)
                        .fixedSize(horizontal: false, vertical: true)
                    if configured && !existing {
                        Button(L("Check again")) { store.reload() }
                    }
                }

                if !existing {
                    step(2, L("Daily goal")) {
                        HStack(spacing: 20) {
                            NumberField(label: L("Hours"), value: $hours, range: 0...16)
                            NumberField(label: L("Minutes"), value: $minutes, range: 0...55, step: 5)
                        }
                        Text(L("Only focus time counts toward the goal.")).font(.caption).foregroundStyle(Theme.mute)
                    }

                    step(3, L("First concurso")) {
                        TextField(L("Concurso name"), text: $name)
                            .textFieldStyle(.roundedBorder)
                            .frame(maxWidth: 380)
                        HStack(spacing: 10) {
                            Button(course == nil ? L("Import a course folder…") : L("Choose another folder…")) { pickCourse() }
                            if course != nil {
                                Button(L("Don't import")) { course = nil; plan = [] }
                            }
                        }
                        if let c = course {
                            Text(L("%@: %ld subjects and %ld lessons", c.lastPathComponent, plan.count, lessonCount))
                                .font(.callout)
                        }
                        Text(L("Optional. One subfolder per subject, numbered PDFs inside. Without it, add subjects in Edital."))
                            .font(.caption).foregroundStyle(Theme.mute)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                if !message.isEmpty {
                    Text(message).foregroundStyle(Theme.accent).fixedSize(horizontal: false, vertical: true)
                }

                Button(existing ? L("Open this data") : L("Start using Ritmo")) { finish() }
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.accent)
                    .controlSize(.large)
                    .disabled(!existing && hours * 60 + minutes == 0)
            }
            .frame(maxWidth: 620, alignment: .leading)
            .padding(36)
            .frame(maxWidth: .infinity)
        }
        .onAppear {
            // Ritmo was set up before, but its folder has no data now (moved, or still downloading from iCloud).
            if FileManager.default.fileExists(atPath: Paths.expand(Paths.config).path) {
                folder = store.dataDir
                configured = true
            }
        }
    }

    private var folderNote: String {
        if existing { return L("This folder already has Ritmo data. Ritmo will open it as it is.") }
        if configured {
            return L("Ritmo was set to use this folder but found no data in it. If it's in iCloud Drive and still downloading, wait and click Check again. Otherwise, set up a new folder below.")
        }
        return L("Ritmo keeps everything here as plain JSON files, in its own folder in your Library, which Time Machine backs up. To use Ritmo on more than one Mac, choose a folder in iCloud Drive instead.")
    }

    private func step<Content: View>(_ n: Int, _ title: String, @ViewBuilder _ content: () -> Content) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Text("\(n)")
                .font(.system(size: 22, weight: .semibold, design: .serif))
                .foregroundStyle(Theme.accent)
                .frame(width: 22, alignment: .leading)
            VStack(alignment: .leading, spacing: 10) {
                SectionTitle(title)
                content()
            }
        }
    }

    private func pickCourse() {
        guard let url = Picker2.folder(prompt: L("Scan this folder")) else { return }
        do {
            let found = try store.scanCourse(url)
            if found.isEmpty { message = L("No subfolders with PDFs in that folder."); return }
            course = url
            plan = found
            message = ""
            if name.isEmpty { name = url.lastPathComponent }
        } catch {
            message = L("Can't read that folder: %@", error.localizedDescription)
        }
    }

    private func finish() {
        if existing { store.setDataDir(folder); return }
        store.createData(at: folder, goalMinutes: hours * 60 + minutes, concursoName: name, courseFolder: course, plan: plan)
        if store.needsSetup { message = L("Ritmo couldn't write to %@. Choose another folder.", Store.tilde(folder)) }
    }
}
