import SwiftUI

enum Tab: String, CaseIterable, Identifiable {
    case today = "Today", edital = "Edital", history = "History", settings = "Settings"
    var id: String { rawValue }
    var title: String { L(rawValue) }
}

struct ContentView: View {
    @EnvironmentObject var store: Store
    @State private var tab: Tab = .today

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: 18) {
                Text("Ritmo").font(.system(size: 24, weight: .semibold, design: .serif)).italic().foregroundStyle(Theme.accent)
                if !store.needsSetup {
                    ForEach(Array(Tab.allCases.enumerated()), id: \.element) { i, t in
                        Button { tab = t } label: {
                            Text(t.title)
                                .font(.system(size: 16, design: .serif))
                                .italic(tab == t)
                                .foregroundStyle(tab == t ? Theme.accent : Theme.ink)
                                .underline(tab == t)
                        }
                        .buttonStyle(.plain)
                        .keyboardShortcut(KeyEquivalent(Character("\(i + 1)")), modifiers: .command)
                    }
                }
                Spacer()
                Text(store.concurso?.name ?? "").font(.callout).foregroundStyle(Theme.mute)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            Divider().overlay(Theme.line)

            if store.needsSetup {
                SetupView()
            } else if let error = store.loadError {
                VStack(alignment: .leading, spacing: 12) {
                    Text(L("Ritmo can't load your data")).font(.system(size: 28, weight: .semibold, design: .serif))
                    Text(error).foregroundStyle(Theme.mute).textSelection(.enabled)
                    HStack {
                        Button(L("Try again")) { store.reload() }
                        Button(L("Choose data folder…")) { if let url = Picker2.folder(prompt: L("Use this folder")) { store.setDataDir(url) } }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .padding(28)
            } else {
                switch tab {
                case .today: TodayView()
                case .edital: EditalView()
                case .history: HistoryView()
                case .settings: SettingsView()
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Theme.bg)
        .foregroundStyle(Theme.ink)
    }
}
