import Foundation
import PDFKit

/// Reads a lesson's topics from its PDF: the PDF's own outline (bookmarks) when it has one,
/// otherwise the contents page: lines with an optional number, a title, a dotted leader and a page number.
enum PDFTopics {
    private static let line = try! NSRegularExpression(
        pattern: #"^(?:(\d+(?:\.\d+)*)\.?\s+)?(.+?)\s*(?:[.·…_]\s*){5,}(\d{1,4})$"#)
    private static let numbered = try! NSRegularExpression(pattern: #"^(\d+(?:\.\d+)*)\.?\s+(.+)$"#)

    static func read(_ url: URL) -> [Topic]? {
        guard let doc = PDFDocument(url: url) else { return nil }
        let outline = fromOutline(doc)
        if !outline.isEmpty { return outline }
        return fromContentsPage(doc)
    }

    private static func fromOutline(_ doc: PDFDocument) -> [Topic] {
        guard var start = doc.outlineRoot else { return [] }
        // A single top-level entry usually just repeats the lesson title: start under it.
        if start.numberOfChildren == 1, let only = start.child(at: 0), only.numberOfChildren > 0 { start = only }
        var out: [Topic] = []
        func walk(_ node: PDFOutline, depth: Int) {
            for i in 0..<node.numberOfChildren {
                guard let child = node.child(at: i) else { continue }
                let label = (child.label ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                if !label.isEmpty {
                    var num = "", title = label
                    let r = NSRange(label.startIndex..., in: label)
                    if let m = numbered.firstMatch(in: label, range: r),
                       let n = Range(m.range(at: 1), in: label), let t = Range(m.range(at: 2), in: label) {
                        num = String(label[n]); title = String(label[t])
                    }
                    let page = child.destination?.page.map { doc.index(for: $0) + 1 }
                    out.append(Topic(id: Ids.make(), num: num, title: title, page: page, done: false, prog: false))
                }
                if depth < 1 { walk(child, depth: depth + 1) }
            }
        }
        walk(start, depth: 0)
        return out
    }

    private static func fromContentsPage(_ doc: PDFDocument) -> [Topic] {
        var out: [Topic] = []
        var seen = false
        for index in 0..<min(6, doc.pageCount) {
            guard let page = doc.page(at: index),
                  let all = page.selection(for: page.bounds(for: .mediaBox)) else { continue }
            var found = 0
            for sel in all.selectionsByLine() {
                let text = (sel.string ?? "").replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
                    .trimmingCharacters(in: .whitespaces)
                let r = NSRange(text.startIndex..., in: text)
                guard let m = line.firstMatch(in: text, range: r),
                      let t = Range(m.range(at: 2), in: text), let p = Range(m.range(at: 3), in: text) else { continue }
                let num = Range(m.range(at: 1), in: text).map { String(text[$0]) } ?? ""
                let title = String(text[t]).trimmingCharacters(in: .whitespaces)
                if out.contains(where: { num.isEmpty ? $0.title == title : $0.num == num }) { continue }
                out.append(Topic(id: Ids.make(), num: num, title: title, page: Int(text[p]), done: false, prog: false))
                found += 1
            }
            if found > 0 { seen = true } else if seen { break }
        }
        return out
    }
}
