# 021 Trading App Flutter Assignment

A stock trading simulation built with Flutter, Riverpod, go_router and
SharedPreferences. No backend or API keys are needed.

**Status:** Phase 4 of 7 (watchlists). Orders and holdings are not built yet.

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
