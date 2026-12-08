# 021 Trading App Flutter Assignment

A stock trading simulation built with Flutter, Riverpod, go_router and
SharedPreferences. No backend or API keys are needed.

**Status:** Phase 6 of 7 (holdings).

## Run

    flutter pub get
    flutter run

## Check

    flutter analyze
    flutter test

## Mock market data

`MockMarketDataService` is the single source of prices. One timer ticks the ten
stocks in turn; each stock has its own Riverpod provider,
`stockPriceProvider(symbol)`.

| Mode | Per stock | Overall |
|---|---|---|
| normal (default) | 1 tick/s | 10 ticks/s |
| stress | 6.25 ticks/s | 62.5 ticks/s |

    flutter run --dart-define=MARKET_LOG=true
    flutter run --dart-define=MARKET_MODE=stress --dart-define=MARKET_LOG=true

`MARKET_LOG` prints the measured tick rate once per second in debug builds.

- Prices move in 5 paise steps, at most 0.05% per tick, within 10% of the
  previous close.
- Change and change % are against the previous close. Direction (up, down,
  unchanged) is against the previous tick.
- All prices are integer paise.

## Market screen

- All ten stocks with LTP, change, change %, a direction arrow and a short
  green or red flash.
- Sort by default order, symbol, price, top gainers or top losers. Price-based
  sorts reorder at most once per second.
- The tune icon switches the feed between normal and stress mode.

Each row watches only its own symbol, so a tick rebuilds only that row.

## Watchlists

- Create, rename, delete and switch between watchlists. Names are unique
  (ignoring case) and up to 30 characters.
- Add or remove stocks with a searchable picker, and drag the handle to reorder.
- Saved to SharedPreferences as one versioned JSON document holding ids, names,
  symbol order and the selected list. Prices are never saved.
- Unreadable saved data is reported and backed up before being replaced.

## Orders and wallet

- Tap a stock in Market or Watchlist to open a Buy/Sell ticket. Simulated market
  orders only; no fees or taxes.
- New accounts start with ₹1,00,000 (`WalletConfig.startingBalance`).
- The estimate follows the live price. Execution reads the price again from
  `MockMarketDataService` at the moment of submission.
- Up to 10,00,000 shares per order.

### Money and rounding

All money is integer paise. A holding stores its exact total cost, and the
average price is derived from it, rounded to the nearest paisa (halves away from
zero). A partial sell never changes the average price: the remaining cost is the
remaining share of the total, rounded to a value that keeps the same average.
Whatever is not kept is the cost removed, so nothing is lost or created.

### Consistency

Wallet, holdings and order history are one JSON document
(`trading_account.v1`) saved in one write. The app shows the new state and the
confirmation only after the save succeeds. A failed save is reported, the
previous document is written back where possible, and nothing changes. Prices
are never saved, apart from each order's fixed execution price.

## Holdings

- Each holding shows quantity, average price, LTP, market value and unrealized
  P&L. Tap it, or use Buy more / Sell, to open the same ticket used elsewhere.
- Market value is quantity × LTP. P&L is market value minus the exact total
  cost, which can differ from quantity × rounded average by a few paise.
- Percentages are held as whole basis points, rounded with halves away from
  zero. The portfolio percentage comes from the totals.
- Sort by highest P&L (default), lowest P&L, symbol, or market value either way.
  P&L sorting uses the rupee amount, with symbol as the tie-breaker. Live sorts
  reorder at most once per second. The choice lasts until the app is closed.
- Each row watches only its own price. The totals and the order have their own
  providers, so the screen itself does not rebuild on ticks.
- Live prices are never saved.
