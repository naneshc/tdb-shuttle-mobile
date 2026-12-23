# Pilgrim Shuttle — Project Summary

## What is implemented

- A route selector for Nilakkal–Pamba, Pamba–Sannidhanam, and
  Sannidhanam–Pamba.
- Daily departure lists covering today and the following six days.
- Trip cards show departure time, seat availability, duration, and fare.
  Departed and full trips cannot be booked.
- A booking form collects a passenger name, mobile number, and seat count, then
  displays the booking reference.
- A My Bookings screen looks up bookings by mobile number and shows route,
  departure date/time, seat count, status, and booking reference.
- Eligible bookings can be cancelled after confirmation. The UI updates
  immediately and restores the active status with an error if cancellation
  fails. Departed trips cannot be cancelled and show the reason.
- Departure dates and times are interpreted and displayed in Indian Standard
  Time, independent of the device time zone.
- Form validation runs before submission; the seat selector cannot exceed the
  trip's remaining capacity.
- Loading, empty-trip, and API error states are shown with a retry action where
  applicable.
- The selected route and date are saved with `shared_preferences`.
- A configurable in-memory mock API simulates network latency and failures and
  manages routes, trips, bookings, and seat inventory.

## Clean Architecture

The shuttle feature is split into domain, data, and presentation layers. The
app root wires concrete implementations to domain use cases:

```text
lib/
  app/
    shuttle_app.dart                         # Composition root, router, DI
  core/
    progress/
      shuttle_progress.dart                  # Provider-backed network activity
    time/
      indian_standard_time.dart              # Fixed-offset IST conversions
  features/shuttle/
    domain/
      entities/                               # Route, trip, booking, selection
      repositories/                           # Repository contracts
      usecases/                               # App actions and policies
    data/
      datasources/
        mock_shuttle_api.dart                 # In-memory network simulator
      repositories/                           # Mock API and preferences adapters
    presentation/
      bloc/
        shuttle_bloc.dart                     # UI state and event handling
      pages/
        shuttle_pages.dart                    # Trip list, booking form, bookings
```

### Dependency direction

1. **Presentation** depends on domain entities and use cases; it does not call
   the mock API or `shared_preferences` directly.
2. **Domain** contains entities, repository interfaces, and use cases. It has
   no Flutter or data-source dependency.
3. **Data** implements the domain repository interfaces using the mock API and
   local preferences.
4. **App** is the composition root. It constructs the data implementations,
   injects them through use cases into the BLoC, and configures go_router.

## Mock API behavior

`MockShuttleApi` implements `getRoutes()`, `getTrips(routeId, date)`,
`getTrip(tripId)`, `createBooking(request)`, `getBookings(phone)`, and
`cancelBooking(bookingId)`. Each call returns a `Future`, waits a random
200–1500 ms by default, and has a configurable 20% default failure rate.

Each route has four daily trips for seven consecutive dates. Trips have a
40-seat capacity; the seed includes full trips and departures earlier today.
Booking creation checks and updates shared in-memory inventory as one
synchronous operation after the simulated network delay, so concurrent calls
cannot reserve the same remaining seats. Cancellation restores its seats once
and rejects trips that have already departed.

The API is a local demonstration only: its state resets when the process
restarts, and no real bus-stand counter or remote service is connected. A
production counter and app would need to share a persistent backend inventory.

## State, navigation, and progress

- `ShuttleBloc` handles route/date loading, booking submission, booking lookup,
  optimistic cancellation, and rollback on failure.
- Route selection and dates are persisted and restored on startup.
- `/trips?route=NLK-PMB&date=2026-12-27` and the
  `tdbshuttle://trips?...` custom scheme open a selected route/date.
- The trip screen updates the URL as the selection changes. System back restores
  the preceding selection.
- Selection requests are versioned; only the newest response can update the
  screen or saved selection.
- Provider exposes a shared request-progress indicator.
- go_router defines `/trips`, `/book/:tripId`, and `/bookings`.
- `SharedPreferencesSelectionRepository` stores the selected route and date.

## Testing a deep link

On Android, with an emulator/device connected and the app installed:

```sh
adb shell am start -a android.intent.action.VIEW -d "tdbshuttle://trips?route=NLK-PMB&date=2026-12-27"
```

On an iOS simulator:

```sh
xcrun simctl openurl booted "tdbshuttle://trips?route=NLK-PMB&date=2026-12-27"
```

The route parameter uses the route's deep-link code (`NLK-PMB`, `PMB-SAN`, or
`SAN-PMB`); the date is `YYYY-MM-DD`.

- Accessibility semantics, screen-reader announcements, 48dp minimum touch
  targets, and large-text layout support are implemented across the shuttle
  flows.
- English (`en`) and Malayalam (`ml`) localization is implemented with `intl`,
  ARB resources, localized route/date/time formatting, and persisted language
  selection (`SharedPreferencesLanguageRepository`).

## Verification

```sh
flutter analyze
flutter test
```

Tests cover mock data seeding, booking/cancellation inventory updates and
departure guards, optimistic cancellation rollback, concurrent seat contention,
configured network failure, IST conversion, deep-link route/date selection,
restoration, stale-response ordering, screen-reader semantics and
announcements, and Malayalam localization persistence. The P1 acceptance widget
test books three seats on a trip with ten remaining, verifies seven remain, and
confirms the form cannot select an eleventh seat.
