# Pilgrim Shuttle

A Flutter app for browsing festival shuttle departures and booking seats between
pilgrim base camps and the temple.

## Run and test

```sh
flutter pub get
flutter run
flutter test
```

## Current slice

- Browse three seeded routes and departures for the next seven days.
- Full and already-departed trips cannot be selected.
- Submit a booking for one or more seats with passenger and mobile details.
- Look up bookings by mobile number, review trip details and status, and cancel
  eligible bookings with immediate optimistic updates and failure rollback.
- Departed trips cannot be cancelled; departure dates and times are displayed
  in Indian Standard Time.
- The selected route and date are saved locally between launches.
- The feature follows Clean Architecture: domain entities, repository
  contracts/use cases, data implementations, and a BLoC-driven presentation.
- Provider exposes shared network activity progress; go_router handles the trip
  list, booking form, and My Bookings routes.
- Route/date selection is restored between launches, and trip links use the
  `tdbshuttle://trips?route=NLK-PMB&date=2026-12-27` scheme.
- Accessible semantics, screen-reader announcements, and English/Malayalam
  localization (`en` / `ml`) with persisted language preference.

## Mock API

`lib/features/shuttle/data/datasources/mock_shuttle_api.dart` contains the
typed, in-memory `MockShuttleApi`. Its calls simulate a 200–1500 ms network
delay and fail with a `MockApiException` 20% of the time by default. Both values
are configurable for tests. It seeds four daily departures on each of three
routes for seven days and keeps seat inventory and bookings in the same
in-memory data store.

See [docs/PROJECT_SUMMARY.md](docs/PROJECT_SUMMARY.md) for the architecture,
deep-link testing commands, implemented behavior, and test coverage.
