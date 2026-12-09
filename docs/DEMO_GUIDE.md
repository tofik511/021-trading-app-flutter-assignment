# Demo Guide

## Application overview

**021 Trading App Flutter Assignment** is a stock trading *simulation*. Ten
stocks tick from a built-in mock market feed; you can build watchlists, place
simulated Buy/Sell market orders, and track holdings with live P&L. Everything
runs on the device and is saved locally. There is no backend or live exchange
data.

## Prerequisites

- Android device or emulator (or the release APK, installed with
  `adb install release/021-trading-app-flutter-assignment.apk`), or
  `flutter run` from source.
- A **fresh install** (or cleared app data) so the wallet starts at the initial
  balance and there are no old orders/holdings.
- Dark system theme is not required; the app uses its own dark theme.

## Initial state

| Item | Value |
|---|---|
| Wallet balance | **₹1,00,000.00** |
| Holdings / orders | none |
| Feed mode | Normal (1 tick / 2 s per stock) |
| Stocks | RELIANCE, TCS, INFY, HDFCBANK, ICICIBANK, SBIN, ITC, LT, BHARTIARTL, AXISBANK |

Prices are simulated, so the exact numbers you see will differ from any
screenshots. Use your own on-screen numbers when checking the arithmetic.

## Demonstration sequence

| # | Step | Expected behavior |
|---|---|---|
| 1 | Launch the app | Dark splash, then **Market Overview**. Bottom tabs: Market, Watchlist, Orders, Holdings. |
| 2 | Watch the Market tab | LTP, change and change % update; rows flash green/red and show direction arrows. |
| 3 | Tap the tune icon (Feed settings) → **Stress**, then back to **Normal** | Summary card changes rate (5 → 62.5 ticks/s). Updates become much faster in Stress and the UI stays responsive. |
| 4 | Watchlist tab → create a watchlist (e.g. "Banks") | New list appears and is selected. |
| 5 | **Add stocks** → Stock Picker | Search by symbol/company, select stocks, **Save (n selected)**. They appear in the list with live prices. |
| 6 | Drag a stock by its handle | Order changes and is kept. |
| 7 | Tap a stock | **Buy/Sell ticket** with live quote, quantity field and estimate. |
| 8 | Buy, e.g. 10 shares | Estimated value follows the live price; **Buy** executes at the price at submission. |
| 9 | Order confirmation | Shows Order ID, status, quantity, execution price, order value and remaining balance. Wallet = ₹1,00,000 − order value. |
| 10 | **View Orders** | Order History lists the BUY, newest first; wallet card shows available cash and invested amount. |
| 11 | **Holdings** tab | Holding with qty, average price, LTP, value, P&L. Summary card shows total P&L, current value, invested, stocks held. |
| 12 | Wait a few seconds | LTP, value and P&L update live; green/red follows sign. |
| 13 | **Buy more** on the same stock | Average price becomes total cost ÷ total quantity (weighted average), not the last price. |
| 14 | **Sell** part of the holding | Quantity falls; **average price stays the same**; a SELL appears in Orders. |
| 15 | Check Orders and Holdings | Wallet = previous balance + sale value; invested amount and holding quantity updated. |
| 16 | Close the app completely and relaunch | Watchlists, wallet, holdings and orders are restored. Prices restart from their initial values; feed mode returns to Normal. |

Optional error checks: try selling more than you hold ("You don't hold enough
shares to sell.") or buying more than the balance ("Not enough balance for this
order.").

## Features to highlight

- Mock feed with normal and stress modes; per-row updates for smooth UI.
- Money handled as integer paise; weighted average cost; partial sell keeps the
  average.
- Orders and wallet saved in a single atomic write.
- Watchlists with picker, drag reorder and persistence.
- Live P&L that updates with the feed.

## Screenshot checklist

Existing in `docs/screenshots/`: `market.png`, `watchlist.png`,
`watchlist-manage.png`, `orders.png` (Order History + wallet), `holdings.png`
(Holdings + P&L summary).

Still to capture from the running app, using the same device size:

| File | Screen |
|---|---|
| `stock-picker.png` | Stock Picker (step 5) |
| `trade-ticket.png` | Buy/Sell ticket (step 7–8) |
| `order-confirmation.png` | Order confirmation (step 9) |

## Known limitations

- Prices are simulated; not real market data.
- Market orders only; no limit orders, fees, taxes or realized P&L report.
- The wallet cannot be topped up or reset from the app (clear app data to reset).
- Feed mode and sort selections are not saved.
- Release APK is signed with debug keys and uses the `com.example` application
  id, so it is not store-ready.
- iOS has not been built or run for this submission.
- Frame rate has not been measured on a device.
