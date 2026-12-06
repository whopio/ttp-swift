# Changelog

All notable changes to WhopTTP, the Whop Tap to Pay SDK, are documented here.

## [1.1.0] - 2026-12-06

- Added `charge(paymentID:)`, which collects a `card_present` payment your server created with `POST /api/v1/payments`, so your server can check the sale before the tap. It refuses a payment that belongs to another account, voids the payment if the card never reached it, and returns `canAttachBuyer` false.
- Depends on WhopTTPCore 1.1.0.

## [1.0.0] - 2026-12-02

- First release, on WhopTTPCore 1.0.0 and Stripe Terminal 6.0.0. `TapToPay(accountID:tokenProvider:)` charges a product variant with `charge(variantID:)` or a custom amount with `charge(_:currency:)`, connecting the iPhone's reader on the first charge. `attachBuyer(email:to:)` sends a receipt to a buyer who gave their email after paying, and `readiness()` reads the account's Tap to Pay status. `TapToPay` is a main-actor `@Observable` controller exposing `phase`, `isBusy` and `lastError`; `cancel()` stops a charge, `environment` defaults to `.production`, and every throwing method throws `TapToPayError`.
- Added `prepare()`, which connects the reader ahead of a sale and, on an iPhone's first connect, asks the merchant to accept Apple's Tap to Pay on iPhone terms. Call it at launch and when the app returns to the foreground.
