import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// A thin progress bar with no dot at zero.
struct Bar: View {
    var fraction: Double
    var height: CGFloat = 6

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.line)
                if fraction > 0 {
                    Capsule().fill(Theme.accent).frame(width: max(height, geo.size.width * min(1, fraction)))
                }
            }
        }
        .frame(height: height)
    }
}

struct SectionTitle: View {
    var text: String
    init(_ text: String) { self.text = text }
    var body: some View { Text(text).font(.system(size: 22, weight: .semibold, design: .serif)) }
}

struct Stat: View {
    var value: String
    var label: String
    var accent = false

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(.system(size: 30, weight: .semibold, design: .serif)).lineLimit(1).minimumScaleFactor(0.6)
                .foregroundStyle(accent ? Theme.accent : Theme.ink)
            Text(label).font(.caption).foregroundStyle(Theme.mute)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Opens a file or folder picker and returns the chosen URLs.
@MainActor
enum Picker2 {
    static func pdfs(multiple: Bool) -> [URL] {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.pdf]
        panel.allowsMultipleSelection = multiple
        panel.canChooseDirectories = false
        return panel.runModal() == .OK ? panel.urls : []
    }

    static func folder(prompt: String) -> URL? {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.prompt = prompt
        return panel.runModal() == .OK ? panel.url : nil
    }
}

/// A number you can type or step: "Focus [40] ⌃⌄ min". Typed digits count at once, no Enter needed.
struct NumberField: View {
    var label: String
    @Binding var value: Int
    var range: ClosedRange<Int>
    var step = 1
    var unit = ""
    @State private var text = ""

    init(label: String, value: Binding<Int>, range: ClosedRange<Int>, step: Int = 1, unit: String = "") {
        self.label = label
        self._value = value
        self.range = range
        self.step = step
        self.unit = unit
    }

    var body: some View {
        HStack(spacing: 6) {
            Text(label)
            TextField(label, text: $text)
                .labelsHidden()
                .multilineTextAlignment(.trailing)
                .frame(width: 52)
                .onChange(of: text) { _, new in
                    let digits = new.filter(\.isNumber)
                    if digits != new { text = digits }
                    if let n = Int(digits) { value = n }
                }
            Stepper(label, value: $value, in: range, step: step).labelsHidden()
            if !unit.isEmpty { Text(unit).foregroundStyle(Theme.mute) }
        }
        .onAppear { text = "\(value)" }
        .onChange(of: value) { _, new in if Int(text) != new { text = "\(new)" } }
    }
}
