import AppKit
import SwiftUI

enum Paths {
    static let config = "~/Library/Application Support/Ritmo/config.json"
    /// Where data goes by default: the app's own folder in Application Support, as Apple recommends for
    /// files the app manages. Choose a folder in iCloud Drive to use Ritmo on more than one Mac.
    static let defaultData = "~/Library/Application Support/Ritmo"
    /// The default before 0.4.0, still read when there's no config.json and data is there.
    static let legacyData = "~/Library/Mobile Documents/com~apple~CloudDocs/Ritmo"

    /// The data folder to use when config.json doesn't name one.
    static var fallbackData: URL {
        let legacy = expand(legacyData)
        let hasLegacy = FileManager.default.fileExists(atPath: legacy.appendingPathComponent("settings.json").path)
        return hasLegacy ? legacy : expand(defaultData)
    }

    static func expand(_ path: String) -> URL {
        if path.hasPrefix("~/") {
            return FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(String(path.dropFirst(2)))
        }
        return URL(fileURLWithPath: path)
    }
}

enum Day {
    /// Local calendar day as YYYY-MM-DD.
    static func key(_ date: Date = Date()) -> String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }
}

/// Interface text. The English text is the key; the translations live in
/// <language>.lproj/Localizable.strings. Placeholders are printf style: %@ for text, %ld for whole numbers.
func L(_ key: String, _ args: CVarArg...) -> String {
    let text = Bundle.main.localizedString(forKey: key, value: key, table: nil)
    return args.isEmpty ? text : String(format: text, locale: Lang.locale, arguments: args)
}

/// The interface language. "System" follows macOS; English or Português overrides it for Ritmo only,
/// the same setting as System Settings → General → Language & Region → Applications.
enum Lang {
    static let choices: [(code: String, name: String)] = [("", "System"), ("en", "English"), ("pt-BR", "Português")]

    /// The language Ritmo is showing now.
    static var isPT: Bool { (Bundle.main.preferredLocalizations.first ?? "en").hasPrefix("pt") }
    /// Dates and numbers in the interface language, keeping the Mac's region (date order) for English.
    static var locale: Locale {
        isPT ? Locale(identifier: "pt_BR") : Locale(languageCode: .english, languageRegion: Locale.current.region)
    }

    /// "" when following the system, otherwise the chosen language code.
    static var chosen: String {
        let domain = UserDefaults.standard.persistentDomain(forName: Bundle.main.bundleIdentifier ?? "")
        return (domain?["AppleLanguages"] as? [String])?.first ?? ""
    }

    /// What was chosen when Ritmo started, to know whether a restart is needed.
    static let atLaunch = chosen

    static func choose(_ code: String) {
        if code.isEmpty {
            UserDefaults.standard.removeObject(forKey: "AppleLanguages")
        } else {
            UserDefaults.standard.set([code], forKey: "AppleLanguages")
        }
    }

    /// Quits and opens Ritmo again a second later. The timer keeps running, since its state is saved.
    @MainActor static func relaunch() {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/bin/sh")
        task.arguments = ["-c", "sleep 1; /usr/bin/open \"$0\"", Bundle.main.bundlePath]
        try? task.run()
        NSApp.terminate(nil)
    }
}

enum Fmt {
    /// 59 min, 1h, 1h 20m (1h 20min in Portuguese).
    static func hm(_ minutes: Int) -> String {
        if minutes < 60 { return "\(minutes) min" }
        let h = minutes / 60, r = minutes % 60
        return r == 0 ? "\(h)h" : "\(h)h \(r)" + (Lang.isPT ? "min" : "m")
    }

    /// 18 Dec, or 18 de dez. in Portuguese.
    static func dayMonth(_ date: Date) -> String {
        date.formatted(.dateTime.day().month(.abbreviated).locale(Lang.locale))
    }

    /// 39:53, rounding up so the clock never shows 00:00 while time is left.
    static func mmss(_ ms: Double) -> String {
        let s = max(0, Int((ms / 1000).rounded(.up)))
        return String(format: "%02d:%02d", s / 60, s % 60)
    }

    static let iso: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()
}

enum Ids {
    static func make() -> String {
        let chars = Array("abcdefghijklmnopqrstuvwxyz0123456789")
        return String((0..<12).map { _ in chars.randomElement()! })
    }
}

enum Norm {
    static let small: Set<String> = ["e", "de", "do", "da", "dos", "das", "a", "o", "em", "para"]

    /// Same rule as the web pilot used, so old data matches: no accents, lower case, only a-z and 0-9, the word "bb" dropped.
    static func norm(_ s: String) -> String {
        let folded = s.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "en_US_POSIX")).lowercased()
        var out = ""
        for ch in folded.unicodeScalars {
            if ch.isASCII && CharacterSet.alphanumerics.contains(ch) { out.unicodeScalars.append(ch) } else { out.append(" ") }
        }
        return out.split(separator: " ").map(String.init).filter { $0 != "bb" }.joined(separator: " ")
    }

    /// Puts accents back on common words of folder names: "Matematica Financeira" → "Matemática Financeira".
    static let accents: [String: String] = [
        "portugues": "Português", "matematica": "Matemática", "informatica": "Informática", "ingles": "Inglês",
        "redacao": "Redação", "negociacao": "Negociação", "bancarios": "Bancários", "etica": "Ética", "codigo": "Código",
        "protecao": "Proteção", "pcd": "PcD", "legislacao": "Legislação", "especificos": "Específicos",
        "conhecimentos": "Conhecimentos", "saude": "Saúde", "historia": "História", "geografia": "Geografia",
        "logico": "Lógico", "raciocinio": "Raciocínio", "nocoes": "Noções", "administracao": "Administração",
        "publica": "Pública", "constitucional": "Constitucional", "politicas": "Políticas"]

    static func pretty(_ folder: String) -> String {
        let trimmed = folder.replacingOccurrences(of: #"\s+BB\s*$"#, with: "", options: [.regularExpression, .caseInsensitive])
        return trimmed.split(separator: " ").enumerated().map { i, w in
            let n = norm(String(w))
            if let a = accents[n] { return a }
            if i > 0 && small.contains(n) { return n }
            return String(w)
        }.joined(separator: " ")
    }

    static func words(_ s: String) -> [String] {
        norm(s).split(separator: " ").map(String.init).filter { !small.contains($0) }
    }
}

extension NSColor {
    convenience init(hex: UInt32) {
        self.init(srgbRed: CGFloat((hex >> 16) & 0xff) / 255, green: CGFloat((hex >> 8) & 0xff) / 255, blue: CGFloat(hex & 0xff) / 255, alpha: 1)
    }
}

/// The paper palette of eloymelo.com, light and dark.
enum Theme {
    static func dynamic(_ light: UInt32, _ dark: UInt32) -> NSColor {
        NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? NSColor(hex: dark) : NSColor(hex: light)
        }
    }

    static let accentNS = dynamic(0xa2432b, 0xe48d6f)
    static let runningNS = NSColor(hex: 0xe0704c)

    static let bg = Color(nsColor: dynamic(0xfaf7f2, 0x191714))
    static let panel = Color(nsColor: dynamic(0xf1ebe1, 0x24211c))
    static let ink = Color(nsColor: dynamic(0x2a2420, 0xeee7dc))
    static let mute = Color(nsColor: dynamic(0x786b60, 0xa89e91))
    static let line = Color(nsColor: dynamic(0xe0d6c7, 0x3a342c))
    static let accent = Color(nsColor: accentNS)
}
