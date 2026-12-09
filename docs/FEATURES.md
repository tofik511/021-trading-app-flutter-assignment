# Features

Everything below is implemented in the app. Prices come from a built-in **mock
market data feed**; there is no backend and no live exchange connection.

## Market (Phase 1–2)

- Ten stocks: RELIANCE, TCS, INFY, HDFCBANK, ICICIBANK, SBIN, ITC, LT,
  BHARTIARTL, AXISBANK.
- Live mock price feed driven by a single timer in `MockMarketDataService`.
- Each row shows LTP, change, change % (against the previous close), a
  direction arrow (against the previous tick) and a short green/red flash.
- Two feed modes, switched from the tune icon (Feed settings):
  - **Normal**: one tick every 2 s per stock (5 ticks/s overall).
  - **Stress**: 6.25 ticks/s per stock (62.5 ticks/s overall).
- The summary card shows the active mode and nominal tick rate.
- Sort by default order, symbol, price, top gainers or top losers. Price-based
  sorts reorder at most once per second.
- Per-row price providers: a tick rebuilds only the affected row.
- The feed stops while the app is hidden and resumes when it returns.

## Watchlists (Phase 3)

- Create, rename, delete and switch between watchlists.
- Names are unique (case-insensitive) and up to 30 characters.
- Searchable Stock Picker to add or remove stocks (search by symbol or company).
- Drag-handle reordering of stocks inside a watchlist.
- Remove a stock from a watchlist, with an Undo action.
- Tap a stock to open its Buy/Sell ticket.
- Saved locally as one versioned JSON document; prices are never saved.

## Buy / Sell orders and wallet (Phase 4–5)

- Buy/Sell ticket with live quote, quantity input and order estimate.
- Simulated market orders at the live price read at the moment of submission.
- Starting wallet balance: **₹1,00,000.00**.
- Validation: quantity must be a whole number from 1 to 10,00,000; buying is
  rejected with "Not enough balance for this order."; selling more than held is
  rejected with "You don't hold enough shares to sell."
- Order Confirmation screen: Order ID, status, quantity, execution price, order
  value, execution time and remaining balance, with links to Orders and
  Holdings.
- Order History (Orders tab): newest first, BUY/SELL badge, quantity ×
  execution price, order value, status and timestamp.
- Wallet summary (available cash and invested amount at cost) on the Orders tab.
- No fees or taxes.

## Holdings and P&L (Phase 6)

- Holdings list with quantity, average price, LTP, market value and unrealized
  P&L (amount and %), updating live.
- Portfolio summary card: total unrealized P&L, P&L %, current value, invested
  amount and number of stocks held.
- **Weighted average cost** on repeat buys; a **partial sell keeps the average
  price** unchanged.
- Buy more / Sell actions open the same ticket used elsewhere.
- Sort by highest P&L (default), lowest P&L, symbol, or market value either way.
- Live sorts reorder at most once per second.

## Financial precision

- All money is stored as integer paise (`Money`); no floating point for amounts.
- A holding stores its exact total cost; the average is derived and rounded to
  the nearest paisa (halves away from zero).
- Percentages are held as whole basis points.

## Persistence

- Watchlists: `watchlists.v1` (SharedPreferences, versioned JSON).
- Wallet, holdings and order history: `trading_account.v1`, written in one
  save. The new state and the confirmation appear only after the save succeeds;
  a failed save is reported and nothing changes.
- Unreadable saved data is reported and backed up before being replaced.
- Not saved: live prices, feed mode, sort selections.

## Robustness and UX

- Dark trading theme.
- Navigation guards against double taps; unknown stock/order/watchlist routes
  show a friendly "not found" state.
- Empty states for no watchlists, no stocks, no orders and no holdings.
- Layouts adjusted for small screens.

## Branding

- Dark fintech launcher icon (candlesticks with a trend line), Android adaptive
  icon plus iOS icon set, and a dark splash screen.

## Tests

Unit and widget tests under `test/` cover financial math, formatting, the price
simulator and feed lifecycle, market sorting and error handling, watchlist
controller/persistence/screens, order execution, trade flow and money
integrity, holdings calculations/providers/screens, and app navigation and
robustness.
