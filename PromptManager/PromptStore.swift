import Foundation
import SwiftUI
import Combine 

/// Owns all prompts and persists them to ~/Library/Application Support/PromptManager/prompts.json
@MainActor
final class PromptStore: ObservableObject {
    @Published var prompts: [Prompt] = []

    private let fileURL: URL

    init() {
        let fm = FileManager.default
        let dir = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("PromptManager", isDirectory: true)
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        self.fileURL = dir.appendingPathComponent("prompts.json")
        load()
        if prompts.isEmpty { seedDefaults() }
    }

    // MARK: Derived
    var allTags: [String] { Set(prompts.flatMap { $0.tags }).sorted() }

    // MARK: CRUD
    func add(_ prompt: Prompt) {
        prompts.append(prompt)
        save()
    }

    func update(_ prompt: Prompt) {
        guard let i = prompts.firstIndex(where: { $0.id == prompt.id }) else { return }
        var p = prompt
        p.updatedAt = Date()
        prompts[i] = p
        save()
    }

    func delete(_ prompt: Prompt) {
        prompts.removeAll { $0.id == prompt.id }
        save()
    }

    func toggleFavorite(_ prompt: Prompt) {
        guard let i = prompts.firstIndex(where: { $0.id == prompt.id }) else { return }
        prompts[i].isFavorite.toggle()
        save()
    }

    func markUsed(_ prompt: Prompt) {
        guard let i = prompts.firstIndex(where: { $0.id == prompt.id }) else { return }
        prompts[i].lastUsedAt = Date()
        prompts[i].useCount += 1
        save()
    }

    // MARK: Persistence
    func save() {
        do {
            let data = try JSONEncoder().encode(prompts)
            try data.write(to: fileURL, options: [.atomic])
        } catch { print("PromptStore save error:", error) }
    }

    func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode([Prompt].self, from: data) else { return }
        prompts = decoded
    }

    private func seedDefaults() {
        prompts = [
            Prompt(title: "Summarize",
                   content: "Summarize the following in {{count}} bullet points, focusing on {{focus}}:\n\n{{text}}",
                   tags: ["writing"]),
            Prompt(title: "Explain simply",
                   content: "Explain {{topic}} in plain language a beginner could understand, with one concrete example.",
                   tags: ["learning"]),
            Prompt(title: "Code review",
                   content: "Review this code for bugs, performance, and readability. Give concrete fixes:\n\n```\n{{code}}\n```",
                   tags: ["coding"]),
            Prompt(title: "Rewrite professionally",
                   content: "Rewrite the following to be clear, concise, and professional. Keep my meaning:\n\n{{text}}",
                   tags: ["writing"], isFavorite: true),
        ]
        save()
    }
}
