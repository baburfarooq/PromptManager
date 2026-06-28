import SwiftUI

/// The floating search palette: type, arrow-key to navigate, Enter to deliver.
struct QuickPaletteView: View {
    @EnvironmentObject var store: PromptStore
    var onClose: () -> Void
    var onDeliver: (String) -> Void

    @State private var query = ""
    @State private var selection = 0
    @State private var fillingPrompt: Prompt?
    @FocusState private var searchFocused: Bool
    @AppStorage("autoPaste") private var autoPaste = false

    private var results: [Prompt] {
        let q = query.trimmingCharacters(in: .whitespaces)
        let sorted = store.prompts.sorted { a, b in
            if a.isFavorite != b.isFavorite { return a.isFavorite }
            return (a.lastUsedAt ?? .distantPast) > (b.lastUsedAt ?? .distantPast)
        }
        guard !q.isEmpty else { return Array(sorted.prefix(50)) }
        return sorted.filter {
            $0.title.localizedCaseInsensitiveContains(q) ||
            $0.content.localizedCaseInsensitiveContains(q) ||
            $0.tags.contains { $0.localizedCaseInsensitiveContains(q) }
        }
    }

    var body: some View {
        Group {
            if let p = fillingPrompt {
                VariableFillView(prompt: p,
                                 onSubmit: { text in finishFill(p, text) },
                                 onCancel: { fillingPrompt = nil })
            } else {
                searchAndList
            }
        }
        .frame(width: 640, height: 420)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14))
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(.primary.opacity(0.08)))
        .onExitCommand {
            if fillingPrompt != nil { fillingPrompt = nil } else { onClose() }
        }
    }

    private var searchAndList: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                TextField("Search prompts…", text: $query)
                    .textFieldStyle(.plain)
                    .font(.title3)
                    .focused($searchFocused)
                    .onSubmit(useSelected)
                    .onChange(of: query) { selection = 0 }
            }
            .padding(.horizontal, 16).padding(.vertical, 14)

            Divider()

            if results.isEmpty {
                Spacer()
                Text(query.isEmpty ? "No prompts yet — add some in the Library."
                                   : "No matches for “\(query)”.")
                    .foregroundStyle(.secondary)
                Spacer()
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 2) {
                            ForEach(Array(results.enumerated()), id: \.element.id) { idx, prompt in
                                PaletteRow(prompt: prompt, isSelected: idx == selection)
                                    .id(idx)
                                    .contentShape(Rectangle())
                                    .onTapGesture { selection = idx; useSelected() }
                            }
                        }
                        .padding(8)
                    }
                    .onChange(of: selection) { proxy.scrollTo(selection, anchor: .center) }
                }
            }

            Divider()

            HStack(spacing: 16) {
                Label("Navigate", systemImage: "arrow.up.arrow.down")
                Label(autoPaste ? "Paste" : "Copy", systemImage: "return")
                Label("Close", systemImage: "escape")
                Spacer()
                Text("\(results.count)").foregroundStyle(.secondary)
            }
            .font(.caption).foregroundStyle(.secondary)
            .padding(.horizontal, 14).padding(.vertical, 8)
        }
        .onAppear { searchFocused = true; selection = 0 }
        .onMoveCommand { direction in
            switch direction {
            case .up:   move(-1)
            case .down: move(1)
            default:    break
            }
        }
    }

    private func move(_ delta: Int) {
        guard !results.isEmpty else { return }
        selection = max(0, min(results.count - 1, selection + delta))
    }

    private func useSelected() {
        guard results.indices.contains(selection) else { return }
        let prompt = results[selection]
        if prompt.variableNames.isEmpty {
            store.markUsed(prompt)
            onDeliver(prompt.content)
        } else {
            fillingPrompt = prompt
        }
    }

    private func finishFill(_ prompt: Prompt, _ text: String) {
        store.markUsed(prompt)
        fillingPrompt = nil
        onDeliver(text)
    }
}

// MARK: - Single result row
struct PaletteRow: View {
    let prompt: Prompt
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: prompt.isFavorite ? "star.fill" : "text.alignleft")
                .foregroundStyle(prompt.isFavorite ? .yellow : .secondary)
                .frame(width: 18)

            VStack(alignment: .leading, spacing: 2) {
                Text(prompt.title).fontWeight(.medium)
                Text(prompt.content)
                    .font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer()

            if !prompt.variableNames.isEmpty {
                Text("\(prompt.variableNames.count) var")
                    .font(.caption2)
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(.quaternary, in: Capsule())
            }
            ForEach(prompt.tags.prefix(2), id: \.self) { tag in
                Text(tag).font(.caption2).foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 10).padding(.vertical, 8)
        .background(isSelected ? Color.accentColor.opacity(0.18) : .clear,
                    in: RoundedRectangle(cornerRadius: 8))
    }
}

// MARK: - Inline variable fill
struct VariableFillView: View {
    let prompt: Prompt
    var onSubmit: (String) -> Void
    var onCancel: () -> Void

    @State private var values: [String: String] = [:]
    @FocusState private var firstFieldFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(prompt.title).font(.headline)
            Text("Fill in the variables").font(.subheadline).foregroundStyle(.secondary)

            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(Array(prompt.variableNames.enumerated()), id: \.element) { idx, name in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(name).font(.caption).foregroundStyle(.secondary)
                            TextField(name, text: binding(for: name), axis: .vertical)
                                .lineLimit(1...4)
                                .textFieldStyle(.roundedBorder)
                                .focused($firstFieldFocused, equals: idx == 0)
                        }
                    }
                }
                .padding(.vertical, 2)
            }

            HStack {
                Spacer()
                Button("Cancel", action: onCancel)
                Button("Copy / Paste") { onSubmit(prompt.filled(with: values)) }
                    .keyboardShortcut(.defaultAction)
                    .buttonStyle(.borderedProminent)
            }
        }
        .padding(20)
        .onAppear { firstFieldFocused = true }
    }

    private func binding(for name: String) -> Binding<String> {
        Binding(get: { values[name] ?? "" }, set: { values[name] = $0 })
    }
}
