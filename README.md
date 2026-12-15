# WhopTTP

Accept Tap to Pay on iPhone payments through Whop.

## Install

```swift
.package(url: "https://github.com/whopio/ttp-swift.git", from: "1.3.1")
```

Requires iOS 18 and Apple's Tap to Pay on iPhone entitlement (`com.apple.developer.proximity-reader.payment.acceptance`).

Your app's Info.plist also needs both of these keys, or the app crashes:

- `NSBluetoothAlwaysUsageDescription`, for example "Bluetooth is used to connect to card readers."
- `NSLocationWhenInUseUsageDescription`, for example "Location is used to accept card payments." Ask for When In Use location permission before the first charge.

## Setup

1. Request the Tap to Pay on iPhone entitlement on [Apple's developer page](https://developer.apple.com/tap-to-pay/), then add `com.apple.developer.proximity-reader.payment.acceptance` set to `true` to your app's entitlements file.
2. Add the two Info.plist keys above.
3. Add an endpoint on your server that creates a short-lived access token for the selling account (`biz_…`) with `POST /api/v1/access_tokens` and `scoped_actions` `payment:charge` and `payment:basic:read`. The app fetches the token from it; see [Token provider](#token-provider).
4. Create `TapToPay(accountID:)` with that account, and call `try await tapToPay.prepare()` when the payment screen appears and whenever the app returns to the foreground. Apple's App Review checks for this, and the first call on an iPhone is where the merchant accepts Apple's Tap to Pay on iPhone terms. `TTPExample` does it when the scene becomes active:

   ```swift
   .onChange(of: scenePhase, initial: true) { _, phase in
       guard phase == .active else { return }
       Task { try? await tapToPay.prepare() }
   }
   ```
5. Right after the merchant accepts the terms, show Apple's guide to taking a payment with `TapToPay.presentContent()`, and keep it reachable from your settings. Apple's App Review checks for this too. `hasAcceptedTerms()` tells you beforehand whether `prepare()` will show the terms:

   ```swift
   let acceptedTerms = try await tapToPay.hasAcceptedTerms()
   try await tapToPay.prepare()
   if !acceptedTerms { try await TapToPay.presentContent() }
   ```
6. Present `TapToPayCheckout`; see [Getting started](#getting-started).

If `readiness()` returns `.needsOnboarding`, the account must turn on Tap to Pay before it can charge. Your server turns it on with `PATCH /api/v1/accounts/{account_id}/preferences` and `{"card_present_enabled": true}`. The API key must have `payout:account:update` on the account. Keep that permission on your server. The token that the device gets stays scoped to `payment:charge` and `payment:basic:read`.

The full guide is at [docs.whop.com/tap-to-pay/getting-started](https://docs.whop.com/tap-to-pay/getting-started), with [Authentication](https://docs.whop.com/tap-to-pay/authentication), [Test in sandbox](https://docs.whop.com/tap-to-pay/testing) and the [Go live](https://docs.whop.com/tap-to-pay/go-live) checklist.

## Token provider

`TapToPay(accountID:tokenProvider:)` calls `tokenProvider` for a Whop token, and again only when Whop rejects the last one. The token needs `payment:charge` and `payment:basic:read` on the account that sells, the same account you pass as `accountID`.

Never ship a Whop API key in your app. Your server keeps the key and mints a short-lived token scoped to those two actions for each device:

```js
// Node 18+. WHOP_API_KEY never leaves your server.
export async function mintTapToPayToken(accountId) {
  const response = await fetch("https://api.whop.com/api/v1/access_tokens", {
    method: "POST",
    headers: { Authorization: `Bearer ${process.env.WHOP_API_KEY}`, "Content-Type": "application/json" },
    body: JSON.stringify({
      account_id: accountId,
      scoped_actions: ["payment:charge", "payment:basic:read"],
      expires_at: new Date(Date.now() + 15 * 60_000).toISOString(),
    }),
  });
  if (!response.ok) throw new Error(`Whop returned ${response.status}: ${await response.text()}`);
  return (await response.json()).token;
}
```

The app fetches it from your server:

```swift
let tapToPay = TapToPay(accountID: "biz_…") { try await yourServer.accessToken() }
```

`environment` defaults to `.production`; `TapToPay(accountID: "biz_…", environment: .sandbox) { … }` selects sandbox. A token minted for one environment is rejected by the other.

To cut a device off, stop minting tokens for it; the last one expires on its own. For sandbox, use `https://sandbox-api.whop.com/api/v1` and a sandbox key.

## Getting started

`TapToPayCheckout` is the checkout to use. Present it full screen once the final amount is settled. It opens Apple's Tap to Pay screen as soon as it appears, shows the reader's progress, the result and an emailed receipt, and carries Whop's footer with the buyer terms on every screen. It calls `onFinish` once with the outcome:

```swift
import SwiftUI
import WhopTTP

struct RegisterView: View {
    @State private var tapToPay = TapToPay(accountID: "biz_…") { try await yourServer.accessToken() }
    @State private var isCharging = false

    var body: some View {
        Button("Charge") { isCharging = true }
            .disabled(!tapToPay.isSupported)
            .fullScreenCover(isPresented: $isCharging) {
                TapToPayCheckout(tapToPay, sale: .variant(id: "plan_…")) { outcome in
                    isCharging = false
                    if case let .paid(payment) = outcome { print("Paid \(payment.id)") }
                }
            }
    }
}
```

- `sale` is `.variant(id:)`, `.amount(_:currency:)` for a custom amount with no product, or `.payment(id:)` for a payment your server created with `POST /api/v1/payments`. Pass the price you know with `.variant(id:price:)` or `.payment(id:total:)` so it shows before the tap.
- `onFinish` gets `.paid(payment)`, `.cancelled` when the seller cancelled before the card was read, or `.failed(error)` once the seller closes the failure screen; offer another way to pay then.
- `Appearance(accentColor:merchantLogo:)` colors the main button and shows your logo on the card. The card names the business as Apple's Tap to Pay screen does.
- `email` names the buyer before the tap, so the payment goes to them and the checkout offers no receipt. A payment your server created already has its buyer.
- It looks like Apple's Tap to Pay screen, with the business name and the amount in the same place, so nothing moves when Apple's screen opens and closes.
- It runs one charge at a time, so a second tap on Try again can't charge the card twice.

### From code

A UIKit app, or any code, presents the same checkout with one call. `checkout` presents it full screen over the view controller you pass, or over the key window's top view controller, and returns once the seller is done and it has dismissed:

```swift
switch await tapToPay.checkout(.variant(id: "plan_…"), from: self) {
case let .paid(payment): showReceipt(for: payment)
case .cancelled: break
case let .failed(error): showError(error)
}
```

- It takes the same `sale`, `email`, `metadata` and `appearance` as `TapToPayCheckout`.
- One checkout shows at a time. A second call while one shows returns `.failed` with `.busy`, and a call with no view controller to present from returns `.failed` with `.unknown`.
- Cancelling the calling `Task` stops the sale and returns `.cancelled`. A sale that's already paid still returns `.paid`.

## Advanced: your own screens (deprecated)

Version 1.3 deprecates calling `charge` from your own screens, and version 2.0 removes it. Use `checkout(_:)` or `TapToPayCheckout`; until 2.0, the `charge` methods keep working with the rules below.

Each `charge` call moves to `checkout` in one line, and the Whop checkout then shows the reader, the result and the receipt:

| 1.2 call, deprecated in 1.3 | 1.3 call |
| --- | --- |
| `charge(variantID: "plan_…", email: email, metadata: metadata)` | `checkout(.variant(id: "plan_…"), email: email, metadata: metadata)` |
| `charge(5, currency: "usd", email: email, metadata: metadata)` | `checkout(.amount(5, currency: "usd"), email: email, metadata: metadata)` |
| `charge(paymentID: "pay_…")` | `checkout(.payment(id: "pay_…"))` |

> **Changed in 1.3.0:** version 1.3 deprecates the three `charge` methods, and version 2.0 removes them. Use `checkout(_:)` or `TapToPayCheckout`; the table above maps each call. Until then, a `charge` from your own screens throws `.brandingNotShown` unless `WhopTapToPayFooter` is visible: not hidden, transparent or clipped out of a scroll view. The fix is one line: add `WhopTapToPayFooter()` to the screen that charges. `TapToPayCheckout` always passes. The docs cover this in [Build your own screens (deprecated)](https://docs.whop.com/tap-to-pay/accept-payments#build-your-own-screens-deprecated).

To build your own Tap to Pay screens, call `charge` on `TapToPay` directly. Two things are required:

- **Whop's footer must be on screen when you charge.** Place `WhopTapToPayFooter()` on the screen that charges, visible: in a window, not hidden, not transparent and not scrolled off screen. Without it, `charge` throws `TapToPayError` with code `.brandingNotShown` before any sale is created. `TapToPayCheckout` shows the footer itself, so it never throws this.
- **Your screens follow Apple's Tap to Pay on iPhone guidelines**: open Apple's screen as soon as the charge starts, show progress while the payment authorizes, offer a receipt, and offer another way to pay after a failure.

This view sells one product variant with its own screen:

```swift
import SwiftUI
import WhopTTP

struct ChargeView: View {
    @State private var tapToPay = TapToPay(accountID: "biz_…") { try await yourServer.accessToken() }
    @State private var payment: TapToPayPayment?
    @State private var email = ""

    var body: some View {
        VStack {
            Text(status)
            Button("Charge") { Task { await charge() } }
                .disabled(!tapToPay.isSupported || tapToPay.isBusy)
            Button("Cancel", role: .cancel) { tapToPay.cancel() }
                .disabled(!tapToPay.isBusy)
            if let payment, payment.canAttachBuyer {
                TextField("Buyer email", text: $email)
                Button("Send receipt") { Task { try? await tapToPay.attachBuyer(email: email, to: payment) } }
            }
            WhopTapToPayFooter()
        }
    }

    private var status: String {
        switch tapToPay.phase {
        case .idle: payment.map { "Paid \($0.id)" } ?? tapToPay.lastError?.message ?? "Ready"
        case .connecting: "Connecting…"
        case let .updatingReader(progress): "Updating reader \(Int(progress * 100))%"
        case .waitingForCard: "Hold a card near the iPhone"
        case .processing: "Processing…"
        }
    }

    private func charge() async {
        do {
            payment = try await tapToPay.charge(variantID: "plan_…")
        } catch {
            print(error.code, error.message)
        }
    }
}
```

- `charge(_:currency:)` charges a custom amount with no product. Both `charge` methods take an optional buyer `email` and `metadata`.
- `charge(paymentID:)` collects a payment your server created with `POST /api/v1/payments` and `payment_method` `{"type": "card_present", "card_present": {"platform": "ios"}}`, so your server can check the merchant and amount before the tap. The payment must belong to the account you passed as `accountID`. Your server sets the buyer, so the result's `canAttachBuyer` is false.
- `prepare()` connects the reader ahead of a sale. Call it at launch and when the app returns to the foreground: the first connect on an iPhone asks the merchant to accept Apple's Tap to Pay on iPhone terms, and later charges start sooner. Without it, the first `charge` connects the reader and takes longer.
- `readiness()` says whether the account can take Tap to Pay yet.
- `isAuthorizing` is true while Whop confirms a card the reader has read, once Apple's Tap to Pay screen has closed. Show your own progress then.
- `payment.card` gives the card's `brandName` and `last4` for a receipt.
- `hasAcceptedTerms()` says whether the merchant has accepted Apple's Tap to Pay on iPhone terms for this account on this iPhone, so you know whether `prepare()` will show them. Call it once `readiness()` is `.active`. It throws `.busy` while a `prepare` or `charge` runs.
- `TapToPay.presentContent(_:from:)` shows Apple's Tap to Pay merchant education, how to tap by default. It needs no account. Pass a view controller from UIKit, or leave it out to present over the key window, as a SwiftUI app does. To pass another topic, `import ProximityReader`.
- `phase`, `isBusy` and `lastError` update on the main actor. `lastError` holds the last `prepare` or `charge` failure.
- Every throwing method throws `TapToPayError`, so a `catch` needs no cast.
- `cancel()`, or cancelling the `Task` that called `prepare` or `charge`, stops it, and voids a sale the card never reached.
- `attachBuyer(email:to:)` hands the purchase to the buyer with that email and sends them its receipt. It works once, on a payment charged without an email.

## Example app

`TTPExample` charges a product variant with `TapToPayCheckout`. It has no server: on first launch it asks for an API key, an account ID (`biz_…`) and a product variant ID, keeps them in the Keychain, and passes the key straight to `tokenProvider`. Use a sandbox API key holding `payment:charge` and `payment:basic:read`, for local testing only. Settings in the app's toolbar edits or clears them and switches between sandbox and production. It shows Apple's guide right after the merchant first accepts the terms, and again from its How to tap button.
