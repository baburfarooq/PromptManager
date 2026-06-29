# Prompt Manager

> A lightweight macOS menu-bar app to store your AI prompts and paste them into any app — Claude, ChatGPT, Gemini, or anywhere else — with a single keystroke.

![Platform](https://img.shields.io/badge/platform-macOS%2014%2B-blue)
![Swift](https://img.shields.io/badge/Swift-5.9-orange)
![UI](https://img.shields.io/badge/UI-SwiftUI-purple)
![License](https://img.shields.io/badge/license-MIT-green)

Prompt Manager lives quietly in your menu bar. Press **⌥Space** anywhere, search your saved prompts, and drop the one you need straight into whatever app you're using. Build reusable templates with fill-in-the-blank variables so you're not rewriting the same prompt every time.

<!-- Add your screenshots to an `assets/` folder in the repo so they render below. -->
![Prompt Library](assets/library.png)
![Menu-bar quick palette](assets/menubar.png)

## Features

- **Global hotkey** — press ⌥Space from any app to open a Spotlight-style search palette
- **Works everywhere** — drops prompts into Claude, ChatGPT, Gemini, email, notes, any text field
- **Template variables** — write prompts with `{{variables}}` and fill them in on the fly
- **Tags & favorites** — organize prompts and keep your go-tos at the top
- **Two delivery modes** — copy to clipboard (no permissions) or auto-paste into the active app
- **Native & lightweight** — pure SwiftUI / AppKit, no Electron, no background bloat
- **Local & private** — prompts are stored as plain JSON on your Mac; nothing leaves your machine
- **Zero dependencies** — builds straight out of Xcode

## How it works

1. Press **⌥Space** anywhere.
2. Type to search → use ↑ / ↓ → press **Enter**.
3. If the prompt has `{{variables}}`, fill them in.
4. It's copied to your clipboard (or auto-pasted) — ready to use.

Manage your library from the menu-bar icon → **Prompt Library** (add, edit, tag, favorite). Edits save automatically.

## Install (build from source)

You'll need a Mac running **macOS 14 or later** with a recent version of **Xcode**.

1. **Clone the repo**
   ```bash
   git clone https://github.com/baburfarooq/PromptManager.git
   cd PromptManager
   ```
2. **Open** `PromptManager.xcodeproj` in Xcode.
3. **Set the deployment target** to **macOS 14.0** (Target → General → Minimum Deployments).
4. **Remove App Sandbox** if present (Target → Signing & Capabilities → delete the App Sandbox capability). *Sandbox blocks pasting into other apps.*
5. **Build & run** (⌘R). A 💬 icon appears in your menu bar — that's it running. There's no main window by design.

### Optional: enable auto-paste

By default, selecting a prompt copies it to your clipboard. To have it typed straight into the app you're in:

- Open **Settings** from the menu-bar icon → toggle **Auto-paste** on.
- Grant access: **System Settings → Privacy & Security → Accessibility → enable PromptManager**.

> Copy mode needs **no permissions**. Only auto-paste requires Accessibility, because it sends a keystroke to another app.

## Usage tips

- The starter prompts show the variable syntax — edit or delete them anytime.
- Mark a prompt as a **favorite** (★) to pin it to the top of the palette.
- Your data lives at `~/Library/Application Support/PromptManager/prompts.json` — easy to back up or sync.

## Roadmap

- [ ] Customizable hotkey
- [ ] Import / export prompt packs (JSON + Markdown)
- [ ] Snippet expansion (type a shortcut anywhere → it expands)
- [ ] iCloud sync
- [ ] Notarized `.dmg` release (and possibly the App Store\*)

\* **App Store note:** auto-paste relies on Accessibility, which isn't permitted under the App Store sandbox. A store build would ship copy-only, while auto-paste would stay in the direct-download version.

## Built with AI

This project was designed and built with AI as a coding partner — from architecture to Swift implementation to debugging. Ideas and contributions are welcome.

## Contributing

Issues and pull requests are welcome. Found a bug or want a feature? Open an issue.

## License

[MIT](LICENSE) — free to use, modify, and distribute.
