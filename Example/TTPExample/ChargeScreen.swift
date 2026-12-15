import CoreLocation
import SwiftUI
import WhopTTP

struct ChargeScreen: View {
    @Binding var settings: ExampleSettings
    @Environment(\.scenePhase) private var scenePhase
    @State private var tapToPay: TapToPay
    @State private var location = CLLocationManager()
    @State private var message: String?
    @State private var isEditingSettings = false

    init(settings: Binding<ExampleSettings>) {
        _settings = settings
        let apiKey = settings.wrappedValue.apiKey
        _tapToPay = State(initialValue: TapToPay(
            accountID: settings.wrappedValue.accountID,
            environment: settings.wrappedValue.environment
        ) { apiKey })
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text(message ?? "Ready")
                    Button("Charge \(settings.variantID)") { Task { await charge() } }
                        .disabled(!tapToPay.isSupported)
                    Button("Check readiness") { Task { await checkReadiness() } }
                    Button("How to tap") { Task { await showEducation() } }
                } footer: {
                    if !tapToPay.isSupported {
                        Text("This device can't take Tap to Pay.")
                    }
                }
            }
            .navigationTitle("Tap to Pay")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Settings") { isEditingSettings = true }
                        .disabled(tapToPay.isBusy)
                }
            }
            .sheet(isPresented: $isEditingSettings) {
                NavigationStack { SettingsScreen(settings: $settings) }
            }
            .onChange(of: scenePhase, initial: true) { _, phase in
                guard phase == .active else { return }
                location.requestWhenInUseAuthorization()
                // not tied to the scene, so the location or terms prompt making it inactive doesn't cancel the connect
                Task { await prepare() }
            }
        }
    }

    private func charge() async {
        message = switch await tapToPay.checkout(.variant(id: settings.variantID)) {
        case let .paid(payment): "Paid \(payment.id)"
        case .cancelled: nil
        case let .failed(error): error.message
        }
    }

    private func prepare() async {
        guard tapToPay.isSupported, !tapToPay.isBusy else { return }
        message = nil
        do throws(TapToPayError) {
            let acceptedTerms = try await tapToPay.hasAcceptedTerms()
            try await tapToPay.prepare()
            // Apple asks for its guide right after the merchant accepts the terms
            if !acceptedTerms { try await TapToPay.presentContent() }
        } catch {
            // busy: a prepare or charge already holds the reader, such as one from the screen this one replaced
            if error.code != .busy { message = error.message }
        }
    }

    private func showEducation() async {
        do throws(TapToPayError) {
            try await TapToPay.presentContent()
        } catch {
            message = error.message
        }
    }

    private func checkReadiness() async {
        do throws(TapToPayError) {
            let readiness = try await tapToPay.readiness()
            message = "Readiness: \(readiness.status.rawValue)"
        } catch {
            message = error.message
        }
    }
}
