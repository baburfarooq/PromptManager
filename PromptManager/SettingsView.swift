import SwiftUI

struct SettingsView: View {
    @AppStorage("autoPaste") private var autoPaste = false
    @State private var hasAX = PasteService.hasAccessibilityPermission

    var body: some View {
        Form {
            Section("Sharing") {
                Toggle("Auto-paste into the active app on Enter", isOn: $autoPaste)
                Text("On: selecting a prompt types it straight into whatever app is in front (Claude, ChatGPT, Gemini, any text field). Off: it's copied to the clipboard for you to paste with ⌘V.")
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section("Permissions") {
                HStack {
                    Image(systemName: hasAX ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                        .foregroundStyle(hasAX ? .green : .orange)
                    Text(hasAX ? "Accessibility access granted"
                               : "Accessibility access needed for auto-paste")
                    Spacer()
                    if !hasAX {
                        Button("Grant…") {
                            PasteService.requestAccessibilityPermission()
                            hasAX = PasteService.hasAccessibilityPermission
                        }
                    }
                }
                Text("Copying to the clipboard needs no permission. Auto-paste needs Accessibility because it sends a keystroke to another app.")
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section("Shortcut") {
                LabeledContent("Open quick palette", value: "⌥ Space")
            }
        }
        .formStyle(.grouped)
        .frame(width: 470, height: 340)
        .onAppear { hasAX = PasteService.hasAccessibilityPermission }
    }
}
