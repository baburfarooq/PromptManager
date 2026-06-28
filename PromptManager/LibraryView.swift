import SwiftUI

/// The full management window: list on the left, editor on the right.
struct LibraryView: View {
    @EnvironmentObject var store: PromptStore
    @State private var selectedID: Prompt.ID?
    @State private var query = ""
    @State private var tagFilter: String?

    private var visible: [Prompt] {
        store.prompts
            .filter { p in
                (tagFilter == nil || p.tags.contains(tagFilter!)) &&
                (query.isEmpty ||
                 p.title.localizedCaseInsensitiveContains(query) ||
                 p.content.localizedCaseInsensitiveContains(query))
            }
            .sorted { a, b in
                if a.isFavorite != b.isFavorite { return a.isFavorite }
                return a.updatedAt > b.updatedAt
            }
    }

    var body: some View {
        NavigationSplitView {
            List(selection: $selectedID) {
                ForEach(visible) { prompt in
                    rowView(prompt).tag(prompt.id)
                        .contextMenu {
                            Button(prompt.isFavorite ? "Unfavorite" : "Favorite") { store.toggleFavorite(prompt) }
                            Button("Duplicate") {
                                var c = prompt; c.id = UUID(); c.title += " copy"
                                c.createdAt = Date(); c.updatedAt = Date(); c.lastUsedAt = nil; c.useCount = 0
                                store.add(c)
                            }
                            Divider()
                            Button("Delete", role: .destructive) { store.delete(prompt) }
                        }
                }
            }
            .frame(minWidth: 270)
            .toolbar {
                ToolbarItem {
                    Menu {
                        Button("All tags") { tagFilter = nil }
                        if !store.allTags.isEmpty { Divider() }
                        ForEach(store.allTags, id: \.self) { t in Button(t) { tagFilter = t } }
                    } label: { Label(tagFilter ?? "All", systemImage: "tag") }
                }
                ToolbarItem {
                    Button(action: newPrompt) { Label("New", systemImage: "plus") }
                        .keyboardShortcut("n")
                }
            }
        } detail: {
            if let id = selectedID, let prompt = store.prompts.first(where: { $0.id == id }) {
                PromptEditor(prompt: prompt)
                    .environmentObject(store)
                    .id(prompt.id)
            } else {
                ContentUnavailableView("Select a prompt", systemImage: "text.bubble",
                                       description: Text("Or press ⌘N to create a new one."))
            }
        }
        .searchable(text: $query, placement: .sidebar, prompt: "Search prompts")
        .frame(minWidth: 840, minHeight: 540)
    }

    private func rowView(_ prompt: Prompt) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 6) {
                if prompt.isFavorite {
                    Image(systemName: "star.fill").foregroundStyle(.yellow).font(.caption)
                }
                Text(prompt.title).fontWeight(.medium)
            }
            Text(prompt.content).font(.caption).foregroundStyle(.secondary).lineLimit(2)
            if !prompt.tags.isEmpty {
                HStack(spacing: 6) {
                    ForEach(prompt.tags, id: \.self) { Text($0).font(.caption2).foregroundStyle(.tertiary) }
                }
            }
        }
        .padding(.vertical, 2)
    }

    private func newPrompt() {
        let p = Prompt(title: "Untitled prompt", content: "")
        store.add(p)
        selectedID = p.id
    }
}

// MARK: - Editor (persists live on edit)
struct PromptEditor: View {
    @EnvironmentObject var store: PromptStore
    @State var prompt: Prompt
    @State private var tagInput = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                TextField("Title", text: $prompt.title)
                    .font(.title2.bold()).textFieldStyle(.plain)

                tagEditor

                Text("PROMPT").font(.caption2).foregroundStyle(.secondary).tracking(0.5)
                TextEditor(text: $prompt.content)
                    .font(.body.monospaced())
                    .frame(minHeight: 260)
                    .scrollContentBackground(.hidden)
                    .padding(8)
                    .background(.quaternary.opacity(0.35), in: RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(.quaternary))

                if !prompt.variableNames.isEmpty {
                    HStack(spacing: 6) {
                        Image(systemName: "curlybraces")
                        (Text("Variables: ").foregroundStyle(.secondary)
                         + Text(prompt.variableNames.joined(separator: ", ")).fontWeight(.medium))
                    }
                    .font(.caption)
                }

                HStack {
                    Button {
                        prompt.isFavorite.toggle()
                    } label: {
                        Label(prompt.isFavorite ? "Favorited" : "Favorite",
                              systemImage: prompt.isFavorite ? "star.fill" : "star")
                    }
                    Spacer()
                    Button { PasteService.copy(prompt.content) } label: {
                        Label("Copy", systemImage: "doc.on.doc")
                    }
                    Button(role: .destructive) { store.delete(prompt) } label: {
                        Label("Delete", systemImage: "trash")
                    }
                }
                .padding(.top, 4)
            }
            .padding(24)
        }
        .onChange(of: prompt) { store.update(prompt) }   // autosave
    }

    private var tagEditor: some View {
        HStack(spacing: 6) {
            ForEach(prompt.tags, id: \.self) { tag in
                HStack(spacing: 4) {
                    Text(tag)
                    Button { prompt.tags.removeAll { $0 == tag } } label: {
                        Image(systemName: "xmark.circle.fill")
                    }.buttonStyle(.plain)
                }
                .font(.caption)
                .padding(.horizontal, 8).padding(.vertical, 3)
                .background(.quaternary, in: Capsule())
            }
            TextField("add tag", text: $tagInput)
                .textFieldStyle(.plain).frame(width: 90)
                .onSubmit {
                    let t = tagInput.trimmingCharacters(in: .whitespaces)
                    if !t.isEmpty && !prompt.tags.contains(t) { prompt.tags.append(t) }
                    tagInput = ""
                }
        }
    }
}
