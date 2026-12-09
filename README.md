# 021 Trading App Flutter Assignment

A stock trading simulation built with Flutter: ten stocks with a live mock price
feed, watchlists, simulated market orders and a holdings portfolio. It runs
entirely on the device. There is no backend, live exchange integration, real
market data or API key: **prices come from a built-in mock market data feed**.

More detail: [docs/FEATURES.md](docs/FEATURES.md) and
[docs/DEMO_GUIDE.md](docs/DEMO_GUIDE.md).

## Features

### Market screen

- All ten stocks with LTP, change, change %, a direction arrow and a short
  green or red flash.
- Sort by default order, symbol, price, top gainers or top losers. Price-based
  sorts reorder at most once per second.
- The tune icon switches the feed between normal and stress mode.

Each row watches only its own symbol, so a tick rebuilds only that row.

### Watchlists

- Create, rename, delete and switch between watchlists. Names are unique
  (ignoring case) and up to 30 characters.
- Add or remove stocks with a searchable picker, and drag the handle to reorder.
- Saved to SharedPreferences as one versioned JSON document holding ids, names,
  symbol order and the selected list. Prices are never saved.
- Unreadable saved data is reported and backed up before being replaced.

### Orders and wallet

- Tap a stock in Market or Watchlist to open a Buy/Sell ticket. Simulated market
  orders only; no fees or taxes.
- New accounts start with ₹1,00,000 (`WalletConfig.startingBalance`).
- The estimate follows the live price. Execution reads the price again from
  `MockMarketDataService` at the moment of submission.
- Up to 10,00,000 shares per order.

### Holdings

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

## Screenshots

Taken from the app on Android.

| Market | Watchlist | Manage watchlist |
|---|---|---|
| <img src="docs/screenshots/market.png" alt="Market screen" width="240"> | <img src="docs/screenshots/watchlist.png" alt="Watchlist screen" width="240"> | <img src="docs/screenshots/watchlist-manage.png" alt="Manage watchlist screen" width="240"> |

| Orders and wallet | Holdings |
|---|---|
| <img src="docs/screenshots/orders.png" alt="Orders and wallet screen" width="240"> | <img src="docs/screenshots/holdings.png" alt="Holdings screen" width="240"> |

## Tech stack

- Flutter 3.47 / Dart 3.13
- `flutter_riverpod` for state, `go_router` for navigation
- `shared_preferences` for local storage

## Architecture

- `MockMarketDataService` owns the only price timer. `MarketRepository` exposes
  it read-only, and `stockPriceProvider(symbol)` gives each widget one stock.
- `executeOrder` is a pure function holding every trading rule.
  `TradingAccountController` calls it, saves, then publishes the new state.
- Repositories read and write through the small `KeyValueStore` interface, so
  tests use an in-memory store.
- Widgets display state and call controllers.
- The feed stops while the app is hidden and carries on when it returns.

## Folder structure

    lib/
      core/        constants, theme, routing, money and formatting, shared widgets
      data/        storage, repositories, market feed, order execution
      models/      stock, price, watchlist, order, holding, account
      providers/   app-wide providers (market, storage, trading account)
      features/    market, watchlist, orders, holdings, wallet
    test/          unit and widget tests
    docs/          FEATURES.md, DEMO_GUIDE.md, screenshots/
    release/       release APK for submission
    android/ ios/  platform projects (icons and splash screen included)
    tool/          verify.sh

## Setup and run

Requires the Flutter SDK (developed with 3.47.1).

    git clone https://github.com/tofik511/021-Trading-App-Flutter-Assignment.git
    cd 021-Trading-App-Flutter-Assignment
    flutter pub get
    flutter run

## Test and build

    flutter analyze
    flutter test
    flutter build apk --release

The release APK is written to `build/app/outputs/flutter-apk/app-release.apk`.
The submission copy lives in `release/021-trading-app-flutter-assignment.apk`.

iOS: `flutter build ios --release --no-codesign` needs macOS and Xcode. An iOS
release build has not been verified for this submission.

`bash tool/verify.sh` runs all of these (and the iOS build on macOS) and saves
the output to `verify.log`.

## Mock market data

`MockMarketDataService` is the single source of prices. One timer ticks the ten
stocks in turn; each stock has its own Riverpod provider,
`stockPriceProvider(symbol)`.

| Mode | Per stock | Overall |
|---|---|---|
| normal (default) | 1 tick every 2 s | 5 ticks/s |
| stress | 6.25 ticks/s | 62.5 ticks/s |

    flutter run --dart-define=MARKET_LOG=true
    flutter run --dart-define=MARKET_MODE=stress --dart-define=MARKET_LOG=true

`MARKET_LOG` prints the measured tick rate once per second in debug builds.

- Prices move in 5 paise steps, at most 0.05% per tick, within 10% of the
  previous close.
- Change and change % are against the previous close. Direction (up, down,
  unchanged) is against the previous tick.
- All prices are integer paise.

## Financial precision

All money is integer paise. A holding stores its exact total cost, and the
average price is derived from it, rounded to the nearest paisa (halves away from
zero). A partial sell never changes the average price: the remaining cost is the
remaining share of the total, rounded to a value that keeps the same average.
Whatever is not kept is the cost removed, so nothing is lost or created.

## Persistence

Watchlists are one versioned JSON document (`watchlists.v1`), as described above.

Wallet, holdings and order history are one JSON document
(`trading_account.v1`) saved in one write. The app shows the new state and the
confirmation only after the save succeeds. A failed save is reported, the
previous document is written back where possible, and nothing changes. Prices
are never saved, apart from each order's fixed execution price.

Unreadable data is reported and backed up before it is replaced. The feed mode
and sort choices are not saved. Prices restart from their initial values on each
launch.

## Branding

Dark fintech launcher icon (candlesticks with a trend line) and a dark splash
screen, configured directly in the Android resources and iOS asset catalog (no
extra packages).

## Known limitations

- Prices are simulated and illustrative.
- Market orders only: no limit orders, fees, taxes or realized P&L report.
- The wallet cannot be topped up or reset from the app.
- The wallet summary is on the Orders tab; there is no separate wallet screen.
- Landscape phones with the keyboard open have limited room and are not fully
  covered by tests.
- The Android release build is signed with debug keys and uses the
  `com.example.trading_app_021` application id, so it is not ready for an app
  store.
- Frame rate has not been measured on a device.
- iOS has not been built or run for this submission.
