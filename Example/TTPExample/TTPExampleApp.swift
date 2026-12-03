import SwiftUI

@main
struct TTPExampleApp: App {
    @State private var settings = ExampleSettings.load()

    var body: some Scene {
        WindowGroup {
            if settings.isComplete {
                ChargeScreen(settings: $settings)
                    .id(settings)
            } else {
                NavigationStack { SettingsScreen(settings: $settings) }
            }
        }
    }
}
