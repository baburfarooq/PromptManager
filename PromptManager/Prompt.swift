import Foundation

/// A single reusable prompt. Content can contain {{variables}} that get
/// filled in before the prompt is copied/pasted into another app.
struct Prompt: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var title: String
    var content: String
    var tags: [String] = []
    var isFavorite: Bool = false
    var createdAt: Date = Date()
    var updatedAt: Date = Date()
    var lastUsedAt: Date? = nil
    var useCount: Int = 0

    /// Names of {{variables}} in first-seen order, de-duplicated.
    var variableNames: [String] {
        let pattern = #"\{\{\s*([a-zA-Z0-9_\- ]+?)\s*\}\}"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let range = NSRange(content.startIndex..., in: content)
        var seen = Set<String>()
        var result: [String] = []
        regex.enumerateMatches(in: content, range: range) { match, _, _ in
            guard let match = match,
                  let r = Range(match.range(at: 1), in: content) else { return }
            let name = String(content[r]).trimmingCharacters(in: .whitespaces)
            if !name.isEmpty, seen.insert(name).inserted {
                result.append(name)
            }
        }
        return result
    }

    /// Returns content with every {{variable}} replaced by the supplied value.
    func filled(with values: [String: String]) -> String {
        var output = content
        for name in variableNames {
            let value = values[name] ?? ""
            let escapedName = NSRegularExpression.escapedPattern(for: name)
            let pattern = "\\{\\{\\s*\(escapedName)\\s*\\}\\}"
            guard let regex = try? NSRegularExpression(pattern: pattern) else { continue }
            let range = NSRange(output.startIndex..., in: output)
            let template = NSRegularExpression.escapedTemplate(for: value)
            output = regex.stringByReplacingMatches(in: output, range: range, withTemplate: template)
        }
        return output
    }
}
