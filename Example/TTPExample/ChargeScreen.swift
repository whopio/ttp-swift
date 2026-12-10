import CoreLocation
import SwiftUI
import WhopTTP

struct ChargeScreen: View {
    @Binding var settings: ExampleSettings
    @Environment(\.scenePhase) private var scenePhase
    @State private var tapToPay: TapToPay
    @State private var location = CLLocationManager()
    @State private var payment: TapToPayPayment?
    @State private var email = ""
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
                    Text(status)
                    Button("Charge \(settings.variantID)") { Task { await charge() } }
                        .disabled(!tapToPay.isSupported || tapToPay.isBusy)
                    Button("Cancel", role: .cancel) { tapToPay.cancel() }
                        .disabled(!tapToPay.isBusy)
                    Button("Check readiness") { Task { await checkReadiness() } }
                    Button("How to tap") { Task { await showEducation() } }
                } footer: {
                    if !tapToPay.isSupported {
                        Text("This device can't take Tap to Pay.")
                    }
                }
                if let payment, payment.canAttachBuyer {
                    Section("Receipt") {
                        TextField(text: $email) { Text("Buyer email") }
                            .textContentType(.emailAddress)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                        Button("Send receipt") { Task { await sendReceipt(for: payment) } }
                            .disabled(email.isEmpty)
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

    private var status: String {
        switch tapToPay.phase {
        case .idle: message ?? "Ready"
        case .connecting: "Connecting…"
        case let .updatingReader(progress): "Updating reader \(progress.formatted(.percent.precision(.fractionLength(0))))"
        case .waitingForCard: "Hold a card near the iPhone"
        case .processing: "Processing…"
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

    private func charge() async {
        do throws(TapToPayError) {
            let payment = try await tapToPay.charge(variantID: settings.variantID)
            self.payment = payment
            message = "Paid \(payment.id)" + (payment.total.map { ", \($0.amount) \($0.currency.uppercased())" } ?? "")
        } catch {
            message = error.message
        }
    }

    private func sendReceipt(for payment: TapToPayPayment) async {
        do throws(TapToPayError) {
            try await tapToPay.attachBuyer(email: email, to: payment)
            self.payment = nil
            message = "Receipt sent to \(email)"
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
