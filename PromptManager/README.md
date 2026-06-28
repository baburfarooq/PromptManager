# Prompt Manager — macOS menu-bar app

A lightweight, native (SwiftUI) menu-bar app to store reusable prompts and fire them into **any** app — Claude, ChatGPT, Gemini, an email field, anywhere — via a global hotkey. Two delivery modes: copy to clipboard (default, zero permissions) or auto-paste into the front app.

---

## Why these choices

| Decision | Reason |
|---|---|
| **Native SwiftUI/AppKit (not Electron)** | A menu-bar utility should be tiny, instant, and integrate with macOS (global hotkey, clipboard, accessibility). ~50 MB Electron overhead is wrong for this. |
| **Clipboard is the universal channel** | Every app accepts paste. No per-app integrations to maintain. Works with Claude/ChatGPT/Gemini today and anything tomorrow. |
| **Auto-paste is opt-in** | Posting a keystroke into another app needs Accessibility permission. The core (palette + copy) works with **no permissions at all**. |
| **Carbon global hotkey** | `RegisterEventHotKey` is system-wide and needs no permission, unlike `NSEvent` global monitors. |
| **Zero third-party dependencies** | Drops straight into a fresh Xcode project — nothing to resolve. |
| **`{{variables}}`** | Real prompt management means templating. Fill-in happens inline before delivery. |

---

## Build & run (5 minutes)

1. **Xcode → File → New → Project → macOS → App.**
   - Product Name: `PromptManager`
   - Interface: **SwiftUI**, Language: **Swift**
   - Minimum Deployment: **macOS 14.0**
2. **Delete** the template's `ContentView.swift` and the generated `…App.swift`.
3. **Drag in all the `.swift` files** from this folder (check "Copy items if needed"):
   `Prompt.swift`, `PromptStore.swift`, `HotKeyManager.swift`, `PasteService.swift`,
   `PromptManagerApp.swift`, `QuickPaletteView.swift`, `LibraryView.swift`, `SettingsView.swift`.
4. **Info.plist:** add one key so it lives in the menu bar (no Dock icon):
   - `Application is agent (UIElement)` → **YES**  (raw key: `LSUIElement` = `true`)
5. **Signing & Capabilities:** make sure **App Sandbox is NOT added** (it blocks cross-app paste and global events). The default macOS app template has no sandbox — leave it that way. Hardened Runtime is fine.
6. **Run (⌘R).** A 💬 icon appears in the menu bar.
7. *(Optional, for auto-paste)* On first auto-paste, grant **System Settings → Privacy & Security → Accessibility → PromptManager**. Copy-only mode needs nothing.

---

## How to use

- **⌥Space** (Option-Space) opens the palette anywhere.
- Type to filter → **↑/↓** to move → **Enter** to deliver → **Esc** to close.
- Prompts with `{{variables}}` show an inline fill-in step before delivery.
- **Copy mode (default):** prompt lands on your clipboard; paste with ⌘V.
- **Auto-paste mode** (Settings): prompt is typed straight into the app you were in.
- **Library** (menu-bar icon → Prompt Library, or ⌘L) to add/edit/tag/favorite. Edits autosave.
- Data lives at `~/Library/Application Support/PromptManager/prompts.json` (easy to back up).

---

## Roadmap — what to build next

**Phase 1 (this build):** palette, hotkey, copy/auto-paste, variables, library, tags, favorites, JSON store. ✅

**Phase 2 — quick wins**
- User-customizable hotkey (swap Carbon for the `KeyboardShortcuts` package, or a recorder UI).
- Per-prompt default hotkeys / numeric quick-pick (⌘1–9 in the palette).
- Import/export (JSON, and Markdown for sharing prompt packs).
- Debounced autosave + iCloud/Documents sync.

**Phase 3 — power features**
- Snippet expansion (type `;sum` anywhere → expands) via a text-watcher.
- Folders + smart lists (most-used, recent), usage stats (`useCount` is already tracked).
- Prompt chaining / multi-step templates; per-model variants.
- Optional direct API send (paste vs. "run in Claude/ChatGPT") behind app-specific connectors.

**Phase 4 — distribution**
- App icon + notarization for sharing. Note: auto-paste relies on Accessibility, which is **incompatible with the App Sandbox**, so Mac App Store distribution would require dropping auto-paste (keep copy-only) or shipping outside the store (Developer ID + notarization).

---

## File map

| File | Responsibility |
|---|---|
| `Prompt.swift` | Model + `{{variable}}` parse/fill |
| `PromptStore.swift` | State + JSON persistence + CRUD |
| `HotKeyManager.swift` | System-wide ⌥Space hotkey (Carbon) |
| `PasteService.swift` | Clipboard + simulated ⌘V + permission checks |
| `PromptManagerApp.swift` | App entry, status item, floating panel, library window |
| `QuickPaletteView.swift` | Spotlight-style palette + variable fill |
| `LibraryView.swift` | Management window + live editor |
| `SettingsView.swift` | Auto-paste toggle, permissions, shortcut |
