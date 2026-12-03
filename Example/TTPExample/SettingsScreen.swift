import SwiftUI
import WhopTTP

struct SettingsScreen: View {
    @Binding var settings: ExampleSettings
    @State private var draft: ExampleSettings
    @State private var error: String?
    @Environment(\.dismiss) private var dismiss

    init(settings: Binding<ExampleSettings>) {
        _settings = settings
        _draft = State(initialValue: settings.wrappedValue)
    }

    var body: some View {
        Form {
            Section {
                SecureField(text: $draft.apiKey) { Text("API key") }
                TextField(text: $draft.accountID) { Text("Account ID (biz_…)") }
                TextField(text: $draft.variantID) { Text("Variant ID") }
            } footer: {
                Text("A sandbox API key holding payment:charge and payment:basic:read, for local testing only. Never ship an API key in an app: a real app gets a short-lived scoped token from its own server.")
            }
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            Picker("Environment", selection: $draft.environment) {
                ForEach(TapToPayEnvironment.allCases, id: \.self) { Text($0.rawValue).tag($0) }
            }
            if settings.isComplete {
                Button("Clear saved settings", role: .destructive) { save(ExampleSettings()) }
            }
            if let error {
                Text(error).foregroundStyle(.red)
            }
        }
        .navigationTitle("Settings")
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { save(draft.trimmed) }
                    .disabled(!draft.trimmed.isComplete)
            }
        }
    }

    private func save(_ new: ExampleSettings) {
        do {
            try new.save()
            settings = new
            dismiss()
        } catch {
            self.error = error.localizedDescription
        }
    }
}
