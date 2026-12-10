# Changelog

All notable changes to WhopTTP, the Whop Tap to Pay SDK, are documented here.

## [1.2.0] - 2026-12-10

- Added `hasAcceptedTerms()`, which says whether the merchant has accepted Apple's Tap to Pay on iPhone terms for this account on this iPhone, so you know whether `prepare()` will show them. Like `prepare()`, it needs `readiness()` to be `.active`.
- Added `TapToPay.presentContent(_:from:)`, which shows Apple's Tap to Pay merchant education. It shows how to tap (`.payment(.howToTap)`) unless you pass another topic. Show it right after the merchant accepts the terms, and keep it reachable from your settings. Leave out the view controller to present over the key window.
- Depends on WhopTTPCore 1.2.0.

## [1.1.0] - 2026-12-06

- Added `charge(paymentID:)`, which collects a `card_present` payment your server created with `POST /api/v1/payments`, so your server can check the sale before the tap. It refuses a payment that belongs to another account, voids the payment if the card never reached it, and returns `canAttachBuyer` false.
- Depends on WhopTTPCore 1.1.0.

## [1.0.0] - 2026-12-02

- First release, on WhopTTPCore 1.0.0. `TapToPay(accountID:tokenProvider:)` charges a product variant with `charge(variantID:)` or a custom amount with `charge(_:currency:)`, connecting the iPhone's reader on the first charge. `attachBuyer(email:to:)` sends a receipt to a buyer who gave their email after paying, and `readiness()` reads the account's Tap to Pay status. `TapToPay` is a main-actor `@Observable` controller exposing `phase`, `isBusy` and `lastError`; `cancel()` stops a charge, `environment` defaults to `.production`, and every throwing method throws `TapToPayError`.
- Added `prepare()`, which connects the reader ahead of a sale and, on an iPhone's first connect, asks the merchant to accept Apple's Tap to Pay on iPhone terms. Call it at launch and when the app returns to the foreground.
