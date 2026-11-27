# FXPulse

FXPulse is a Flutter currency converter with a live market watchlist, historical EUR/USD trend chart, offline cache, and persistent preferences. It keeps the existing four-tab interface and uses a small shared service to keep data access out of the screens.

## Features

- Converts between currencies supported by Frankfurter, using the selected send currency as the rate base.
- Loads current rates from the Frankfurter API and caches rate snapshots and their fetch timestamps locally.
- Falls back to cached rates and trend history when Offline Mode is enabled or a network request fails. Screens identify cached data as offline.
- Searches and filters the market list and saves favorites across app launches.
- Loads 1 day, 1 week, and 1 month historical USD/EUR data for the Trends chart.
- Saves base currency, offline mode, decimal precision, auto-refresh, haptics, and favorites with SharedPreferences.
- Lets Settings copy the API URL, request a sync, inspect cache size, and clear cached API data.

## Frankfurter API

Frankfurter is a public exchange-rate API and does not require an API key. FXPulse calls:

- Latest rates: `https://api.frankfurter.dev/v1/latest?base=USD`
- Historical rates: `https://api.frankfurter.dev/v1/2026-01-01..2026-01-31?base=USD&symbols=EUR`

The app constructs the historical dates at runtime. Frankfurter provides reference rates for business days; a one-day chart requests a few calendar days so it can include the most recent available close.

## Run the app

Install Flutter for the target platform, then run:

```sh
flutter pub get
flutter run
```

The app needs network access for live updates. Cached rates and history remain available when the device is offline after data has been fetched once.

## Project layout

- `lib/services/currency_service.dart` handles API requests, cache fallback, and persistent preferences.
- `lib/screens/` contains the converter, markets, trends, and settings views.
- `lib/navigation/` contains the four-tab navigation shell.
- `test/widget_test.dart` checks that the app opens on the converter screen.
