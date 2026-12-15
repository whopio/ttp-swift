# Changelog

All notable changes to WhopTTP, the Whop Tap to Pay SDK, are documented here.

## [1.3.1] - 2026-12-14

- Fixed: switching over `TapToPayCheckout.Outcome` or `TapToPay.Phase` no longer warns, and no longer fails in Swift 6 mode. The docs' readiness snippets now include `@unknown default`.
- `TapToPayCheckout` hands off to and from Apple's Tap to Pay screen without a visible seam. The background, card, merchant icon and type match Apple's screen, the card keeps one frame in every state, and the amount shows as soon as the sale is created, before the tap.
- Simpler checkout copy: Cancel is a round button, Card read folds into Authorizing, lines that repeated the title or the buttons are gone, and Use another way to pay is now Close.
- Progress is a thin ring in the result badge's place, and the card that paid shows under Payment received. The receipt sheet is a compact system sheet sized to its content, and a failed send shows a short toast.
- Depends on WhopTTPCore 1.3.1.

## [1.3.0] - 2026-12-13

- **Deprecated:** version 1.3 deprecates the three public `charge` methods, `charge(variantID:email:metadata:)`, `charge(_:currency:email:metadata:)` and `charge(paymentID:)`, with the message "Use checkout(_:) or TapToPayCheckout. Charging from your own screens is removed in 2.0." Version 2.0 removes them.
- **Breaking for your own screens:** `charge` now throws `.brandingNotShown` unless `WhopTapToPayFooter` is visible on screen, not hidden, transparent or clipped out of a scroll view. The fix is one line: add `WhopTapToPayFooter()` to the screen that charges. `TapToPayCheckout` always passes. See "Advanced: your own screens (deprecated)" in the README and [Build your own screens (deprecated)](https://docs.whop.com/tap-to-pay/accept-payments#build-your-own-screens-deprecated).
- Added `TapToPayCheckout`, a drop-in full-screen checkout. It opens Apple's Tap to Pay screen when it appears and looks like it: the business name and the amount sit on a card in the same place, so nothing moves when Apple's screen opens and closes. It shows the reader's progress and an authorizing state. It ends with the card and an email receipt sheet, or with Try again and a way to pay another way. Whop's footer is on every screen. `Appearance` takes an optional accent color and a merchant logo. `onFinish` returns `.paid`, `.cancelled` or `.failed`.
- `TapToPayCheckout` takes an optional `email`, the buyer known before the tap. The payment goes to them, and the checkout offers no receipt.
- Added `TapToPay.checkout(_:email:metadata:appearance:from:)`, which presents the checkout from code, for example from a view controller, and returns its outcome once it has closed. Each deprecated `charge` call moves to it in one line.
- The checkout runs one charge at a time, so a second tap on Try again can't charge the card twice.
- Apple's Tap to Pay screen and the checkout's card show the business name that Whop sends for the account.
- The checkout and the footer show in English, German, Spanish or French, following the view's locale. Where the checkout repeats Apple's Tap to Pay screen, it uses Apple's words in that language.
- Added `WhopTapToPayFooter`, Whop's branding and buyer terms for the Tap to Pay screens you build yourself.
- `payment.card` gives the card's `brandName` and `last4` for a receipt, and `isAuthorizing` is true while Whop confirms a card once Apple's Tap to Pay screen has closed.
- Fixed: `charge(_:currency:)` sends the amount in the currency's whole minor units, the ones Whop charges in. An amount written as a literal, such as `19.99`, was sent as 19.98999… and was likely refused. A fraction smaller than the minor unit is dropped, never rounded up.
- Depends on WhopTTPCore 1.3.0.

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
