# 021 Trading App Flutter Assignment

A stock trading simulation built with Flutter, Riverpod, go_router and
SharedPreferences. No backend or API keys are needed.

**Status:** Phase 2 of 7 (market data engine). Screens do not show prices yet.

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
