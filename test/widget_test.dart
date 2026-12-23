import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tdb_shuttle_mobile/app/shuttle_app.dart';
import 'package:tdb_shuttle_mobile/features/shuttle/data/datasources/mock_shuttle_api.dart';
import 'package:tdb_shuttle_mobile/features/shuttle/data/repositories/mock_shuttle_repository.dart';
import 'package:tdb_shuttle_mobile/features/shuttle/domain/entities/booking.dart';
import 'package:tdb_shuttle_mobile/features/shuttle/domain/entities/shuttle_route.dart';
import 'package:tdb_shuttle_mobile/features/shuttle/domain/entities/shuttle_trip.dart';
import 'package:tdb_shuttle_mobile/features/shuttle/domain/repositories/shuttle_repository.dart';
import 'package:tdb_shuttle_mobile/features/shuttle/data/repositories/shared_preferences_selection_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_support/memory_selection_repository.dart';

void main() {
  final fixedNow = DateTime(2026, 12, 23, 11);

  testWidgets('deep link opens its requested route and date', (tester) async {
    final api = MockShuttleApi(
      failureRate: 0,
      minLatency: Duration.zero,
      maxLatency: Duration.zero,
      clock: () => fixedNow,
    );
    final selectionRepository = MemorySelectionRepository();
    const date = '2026-12-27';
    await tester.pumpWidget(
      ShuttleApp(
        shuttleRepository: MockShuttleRepository(api),
        selectionRepository: selectionRepository,
        clock: () => fixedNow,
        initialLocation: 'tdbshuttle://trips?route=NLK-PMB&date=$date',
      ),
    );
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<ChoiceChip>(find.byKey(const ValueKey('route-NLK-PMB')))
          .selected,
      isTrue,
    );
    expect(
      tester
          .widget<ChoiceChip>(find.byKey(const ValueKey('date-2026-12-27')))
          .selected,
      isTrue,
    );
    expect(await selectionRepository.load(), isNotNull);
    expect(find.text('4 departures'), findsOneWidget);
  });

  testWidgets('selected route and date restore after app restart', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    const selectionRepository = SharedPreferencesSelectionRepository();
    final api = MockShuttleApi(
      failureRate: 0,
      minLatency: Duration.zero,
      maxLatency: Duration.zero,
      clock: () => fixedNow,
    );
    final routes = await api.getRoutes();
    final selectedDate = DateTime(
      fixedNow.year,
      fixedNow.month,
      fixedNow.day + 2,
    );

    await tester.pumpWidget(
      ShuttleApp(
        shuttleRepository: MockShuttleRepository(api),
        selectionRepository: selectionRepository,
        clock: () => fixedNow,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ValueKey('route-${routes[1].deepLinkCode}')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(
        ValueKey(
          'date-${selectedDate.year}-${selectedDate.month}-${selectedDate.day}',
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    final restartedApi = MockShuttleApi(
      failureRate: 0,
      minLatency: Duration.zero,
      maxLatency: Duration.zero,
      clock: () => fixedNow,
    );
    await tester.pumpWidget(
      ShuttleApp(
        shuttleRepository: MockShuttleRepository(restartedApi),
        selectionRepository: selectionRepository,
        clock: () => fixedNow,
      ),
    );
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<ChoiceChip>(
            find.byKey(ValueKey('route-${routes[1].deepLinkCode}')),
          )
          .selected,
      isTrue,
    );
    expect(
      tester
          .widget<ChoiceChip>(
            find.byKey(
              ValueKey(
                'date-${selectedDate.year}-${selectedDate.month}-${selectedDate.day}',
              ),
            ),
          )
          .selected,
      isTrue,
    );
  });

  testWidgets('system back restores the previous route and date', (
    tester,
  ) async {
    final api = MockShuttleApi(
      failureRate: 0,
      minLatency: Duration.zero,
      maxLatency: Duration.zero,
      clock: () => fixedNow,
    );
    final routes = await api.getRoutes();
    final nextDate = DateTime(fixedNow.year, fixedNow.month, fixedNow.day + 1);
    await tester.pumpWidget(
      ShuttleApp(
        shuttleRepository: MockShuttleRepository(api),
        selectionRepository: MemorySelectionRepository(),
        clock: () => fixedNow,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(ValueKey('route-${routes[1].deepLinkCode}')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(
        ValueKey('date-${nextDate.year}-${nextDate.month}-${nextDate.day}'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<ChoiceChip>(
            find.byKey(ValueKey('route-${routes[1].deepLinkCode}')),
          )
          .selected,
      isTrue,
    );
    expect(
      tester
          .widget<ChoiceChip>(
            find.byKey(
              ValueKey(
                'date-${fixedNow.year}-${fixedNow.month}-${fixedNow.day}',
              ),
            ),
          )
          .selected,
      isTrue,
    );

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<ChoiceChip>(
            find.byKey(ValueKey('route-${routes.first.deepLinkCode}')),
          )
          .selected,
      isTrue,
    );
  });

  testWidgets('pilgrim can choose a route, date, seats and book a trip', (
    tester,
  ) async {
    final api = MockShuttleApi(
      failureRate: 0,
      minLatency: Duration.zero,
      maxLatency: Duration.zero,
      clock: () => fixedNow,
    );
    final routes = await api.getRoutes();
    final targetRoute = routes[1];
    final tomorrow = DateTime(fixedNow.year, fixedNow.month, fixedNow.day + 1);
    final trips = await api.getTrips(targetRoute.id, tomorrow);
    final bookableTrip = trips.firstWhere((trip) => trip.availableSeats >= 2);
    final selectionRepository = MemorySelectionRepository();

    await tester.pumpWidget(
      ShuttleApp(
        shuttleRepository: MockShuttleRepository(api),
        selectionRepository: selectionRepository,
        clock: () => fixedNow,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pilgrim shuttle'), findsOneWidget);
    expect(find.text('Choose your route'), findsOneWidget);

    await tester.tap(find.text(targetRoute.name));
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(
        ValueKey('date-${tomorrow.year}-${tomorrow.month}-${tomorrow.day}'),
      ),
    );
    await tester.pumpAndSettle();

    final saved = await selectionRepository.load();
    expect(saved?.routeId, targetRoute.id);
    expect(saved?.date, tomorrow);

    final bookButton = find.byKey(ValueKey('book-${bookableTrip.id}'));
    await _scrollTripButtonIntoView(tester, bookButton);
    await tester.tap(bookButton);
    await tester.pumpAndSettle();

    expect(find.text('Passenger details'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('confirm-booking')));
    await tester.pump();
    expect(find.text('Enter the passenger name'), findsOneWidget);
    expect(find.text('Enter a valid mobile number'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('add-seat')));
    await tester.pump();
    expect(
      find.text('Confirm booking · ₹${bookableTrip.fareRupees * 2}'),
      findsOneWidget,
    );

    await tester.enterText(
      find.byKey(const ValueKey('passenger-name')),
      'Ayyappa Devotee',
    );
    await tester.enterText(
      find.byKey(const ValueKey('phone-number')),
      '9876543210',
    );
    await tester.tap(find.byKey(const ValueKey('confirm-booking')));
    await tester.pumpAndSettle();

    expect(find.text('Booking confirmed'), findsOneWidget);
    expect(find.textContaining('Reference: SH-'), findsOneWidget);
    expect(await api.getBookings('9876543210'), hasLength(1));

    await tester.tap(find.text('Back to trips'));
    await tester.pumpAndSettle();

    await _scrollTripButtonIntoView(tester, bookButton);
    await tester.tap(bookButton);
    await tester.pumpAndSettle();
    expect(find.text('Who is travelling?'), findsOneWidget);
    expect(find.text('Booking confirmed'), findsNothing);
  });

  testWidgets('failed booking keeps form values and retry is idempotent', (
    tester,
  ) async {
    final api = MockShuttleApi(
      failureRate: 0,
      postCommitFailureRate: 1,
      minLatency: Duration.zero,
      maxLatency: Duration.zero,
      clock: () => fixedNow,
    );
    final route = (await api.getRoutes()).first;
    final date = DateTime(fixedNow.year, fixedNow.month, fixedNow.day + 1);
    final trip = (await api.getTrips(
      route.id,
      date,
    )).firstWhere((trip) => trip.availableSeats > 0);

    await tester.pumpWidget(
      ShuttleApp(
        shuttleRepository: MockShuttleRepository(api),
        selectionRepository: MemorySelectionRepository(),
        clock: () => fixedNow,
        initialLocation:
            'tdbshuttle://trips?route=${route.deepLinkCode}&date='
            '${date.year}-${date.month.toString().padLeft(2, '0')}-'
            '${date.day.toString().padLeft(2, '0')}',
      ),
    );
    await tester.pumpAndSettle();

    final bookButton = find.byKey(ValueKey('book-${trip.id}'));
    await _scrollTripButtonIntoView(tester, bookButton);
    await tester.tap(bookButton);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('passenger-name')),
      'Ayyappa Devotee',
    );
    await tester.enterText(
      find.byKey(const ValueKey('phone-number')),
      '9876543210',
    );

    final confirmButton = find.byKey(const ValueKey('confirm-booking'));
    await tester.tap(confirmButton);
    await tester.pumpAndSettle();

    expect(find.text('Network error. Please try again.'), findsOneWidget);
    expect(
      tester.takeAnnouncements().map((announcement) => announcement.message),
      contains('Booking failed: Network error. Please try again.'),
    );
    expect(
      tester
          .widget<TextFormField>(find.byKey(const ValueKey('passenger-name')))
          .controller!
          .text,
      'Ayyappa Devotee',
    );
    expect(
      tester
          .widget<TextFormField>(find.byKey(const ValueKey('phone-number')))
          .controller!
          .text,
      '9876543210',
    );

    await tester.tap(confirmButton);
    await tester.pumpAndSettle();

    expect(find.text('Booking confirmed'), findsOneWidget);
    expect(await api.getBookings('9876543210'), hasLength(1));
    expect(
      (await api.getTrips(
        route.id,
        date,
      )).singleWhere((candidate) => candidate.id == trip.id).availableSeats,
      trip.availableSeats - 1,
    );
  });

  testWidgets('booking three of ten seats leaves seven and caps seat count', (
    tester,
  ) async {
    final api = MockShuttleApi(
      failureRate: 0,
      minLatency: Duration.zero,
      maxLatency: Duration.zero,
      clock: () => fixedNow,
    );
    final route = (await api.getRoutes()).first;
    final date = DateTime(fixedNow.year, fixedNow.month, fixedNow.day + 3);
    final trip = (await api.getTrips(
      route.id,
      date,
    )).singleWhere((trip) => trip.availableSeats == 10);

    await tester.pumpWidget(
      ShuttleApp(
        shuttleRepository: MockShuttleRepository(api),
        selectionRepository: MemorySelectionRepository(),
        clock: () => fixedNow,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(ValueKey('date-${date.year}-${date.month}-${date.day}')),
    );
    await tester.pumpAndSettle();

    final bookButton = find.byKey(ValueKey('book-${trip.id}'));
    await _scrollTripButtonIntoView(tester, bookButton);
    await tester.tap(bookButton);
    await tester.pumpAndSettle();

    final addSeatButton = find.byKey(const ValueKey('add-seat'));
    for (var seats = 1; seats < trip.availableSeats; seats++) {
      await tester.tap(addSeatButton);
      await tester.pump();
    }

    expect(find.text('10'), findsOneWidget);
    expect(tester.widget<IconButton>(addSeatButton).onPressed, isNull);

    final removeSeatButton = find.byKey(const ValueKey('remove-seat'));
    for (var seats = 10; seats > 3; seats--) {
      await tester.tap(removeSeatButton);
      await tester.pump();
    }
    expect(find.text('3'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('passenger-name')),
      'Ayyappa Devotee',
    );
    await tester.enterText(
      find.byKey(const ValueKey('phone-number')),
      '9876543210',
    );
    await tester.tap(find.byKey(const ValueKey('confirm-booking')));
    await tester.pumpAndSettle();

    expect(find.text('Booking confirmed'), findsOneWidget);
    expect(find.text('7 seats left · ₹120 per seat'), findsOneWidget);
    expect(
      (await api.getTrips(
        route.id,
        date,
      )).singleWhere((candidate) => candidate.id == trip.id).availableSeats,
      7,
    );
  });

  testWidgets('departed and full trips disable booking actions', (
    tester,
  ) async {
    final api = MockShuttleApi(
      failureRate: 0,
      minLatency: Duration.zero,
      maxLatency: Duration.zero,
      clock: () => fixedNow,
    );
    final routes = await api.getRoutes();
    final todaysTrips = await api.getTrips(routes.first.id, fixedNow);
    final departedTrip = todaysTrips.firstWhere(
      (trip) => trip.isDepartedAt(fixedNow),
    );
    final fullDate = DateTime(fixedNow.year, fixedNow.month, fixedNow.day + 4);
    final futureTrips = await api.getTrips(routes.first.id, fullDate);
    final fullTrip = futureTrips.firstWhere(
      (trip) => !trip.isDepartedAt(fixedNow) && trip.isFull,
    );

    await tester.pumpWidget(
      ShuttleApp(
        shuttleRepository: MockShuttleRepository(api),
        selectionRepository: MemorySelectionRepository(),
        clock: () => fixedNow,
      ),
    );
    await tester.pumpAndSettle();

    final departedFinder = find.byKey(ValueKey('book-${departedTrip.id}'));
    await _scrollTripButtonIntoView(tester, departedFinder);
    expect(tester.widget<FilledButton>(departedFinder).onPressed, isNull);

    await _scrollTripListToTop(tester);
    await tester.tap(
      find.byKey(
        ValueKey('date-${fullDate.year}-${fullDate.month}-${fullDate.day}'),
      ),
    );
    await tester.pumpAndSettle();

    final fullFinder = find.byKey(ValueKey('book-${fullTrip.id}'));
    await _scrollTripButtonIntoView(tester, fullFinder);
    expect(tester.widget<FilledButton>(fullFinder).onPressed, isNull);
  });

  testWidgets(
    'my bookings shows itinerary and rolls back a failed cancellation',
    (tester) async {
      final api = MockShuttleApi(
        failureRate: 0,
        minLatency: Duration.zero,
        maxLatency: Duration.zero,
        clock: () => fixedNow,
      );
      final route = (await api.getRoutes()).first;
      final trip = (await api.getTrips(
        route.id,
        fixedNow.add(const Duration(days: 1)),
      )).firstWhere((trip) => trip.availableSeats > 0);
      final booking = await api.createBooking(
        BookingRequest(
          tripId: trip.id,
          passengerName: 'Ayyappa Devotee',
          phone: '9876543210',
          seats: 2,
          idempotencyKey: 'bookings-cancellation-widget',
        ),
      );
      final repository = _ControlledCancellationRepository(api);

      await tester.pumpWidget(
        ShuttleApp(
          shuttleRepository: repository,
          selectionRepository: MemorySelectionRepository(),
          clock: () => fixedNow,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('my-bookings')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('bookings-phone-number')),
        booking.phone,
      );
      await tester.tap(find.byKey(const ValueKey('find-bookings')));
      await tester.pumpAndSettle();

      expect(find.text(route.name), findsOneWidget);
      expect(
        find.textContaining('2 seat(s) · Ayyappa Devotee'),
        findsOneWidget,
      );
      expect(find.textContaining('IST'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(ValueKey('booking-status-${booking.id}')),
          matching: find.text('Active'),
        ),
        findsOneWidget,
      );

      await tester.tap(find.byKey(ValueKey('cancel-${booking.id}')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('confirm-cancellation')));
      await tester.pump();

      expect(find.text('Cancelled'), findsOneWidget);
      expect(find.byKey(ValueKey('cancel-${booking.id}')), findsNothing);

      repository.pendingCancellation!.completeError(
        const MockApiException('Network error. Please try again.'),
      );
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byKey(ValueKey('booking-status-${booking.id}')),
          matching: find.text('Active'),
        ),
        findsOneWidget,
      );
      expect(find.text('Network error. Please try again.'), findsOneWidget);
      expect(find.byKey(ValueKey('cancel-${booking.id}')), findsOneWidget);
    },
  );

  testWidgets('departed booking has no cancel action and shows the reason', (
    tester,
  ) async {
    var currentTime = DateTime(2026, 12, 23, 5);
    final api = MockShuttleApi(
      failureRate: 0,
      minLatency: Duration.zero,
      maxLatency: Duration.zero,
      clock: () => currentTime,
    );
    final route = (await api.getRoutes()).first;
    final trip = (await api.getTrips(route.id, currentTime)).firstWhere(
      (trip) =>
          trip.departureAt.isAfter(currentTime) && trip.availableSeats > 0,
    );
    final booking = await api.createBooking(
      BookingRequest(
        tripId: trip.id,
        passengerName: 'Ayyappa Devotee',
        phone: '9876543210',
        seats: 1,
        idempotencyKey: 'departed-booking-widget',
      ),
    );
    currentTime = trip.departureAt;

    await tester.pumpWidget(
      ShuttleApp(
        shuttleRepository: MockShuttleRepository(api),
        selectionRepository: MemorySelectionRepository(),
        clock: () => currentTime,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('my-bookings')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('bookings-phone-number')),
      booking.phone,
    );
    await tester.tap(find.byKey(const ValueKey('find-bookings')));
    await tester.pumpAndSettle();

    expect(find.text(route.name), findsOneWidget);
    expect(
      find.text('This trip has already departed and cannot be cancelled.'),
      findsOneWidget,
    );
    expect(find.byKey(ValueKey('cancel-${booking.id}')), findsNothing);
  });

  testWidgets('trip load failure offers retry and recovers', (tester) async {
    final repository = _ToggleFailureShuttleRepository(
      MockShuttleApi(
        failureRate: 0,
        minLatency: Duration.zero,
        maxLatency: Duration.zero,
        clock: () => fixedNow,
      ),
    )..shouldFailRoutes = true;

    await tester.pumpWidget(
      ShuttleApp(
        shuttleRepository: repository,
        selectionRepository: MemorySelectionRepository(),
        clock: () => fixedNow,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Try again'), findsOneWidget);
    repository.shouldFailRoutes = false;

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('Available trips'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
  });

  testWidgets(
    'booking disables submit while in flight and keeps booking errors scoped',
    (tester) async {
      final api = MockShuttleApi(
        failureRate: 0,
        minLatency: Duration.zero,
        maxLatency: Duration.zero,
        clock: () => fixedNow,
      );
      final repository = _ControlledBookingRepository(api);
      final routes = await api.getRoutes();
      final todaysTrips = await api.getTrips(routes.first.id, fixedNow);
      final bookableTrip = todaysTrips.firstWhere(
        (trip) => !trip.isDepartedAt(fixedNow) && !trip.isFull,
      );

      await tester.pumpWidget(
        ShuttleApp(
          shuttleRepository: repository,
          selectionRepository: MemorySelectionRepository(),
          clock: () => fixedNow,
        ),
      );
      await tester.pumpAndSettle();

      final bookButton = find.byKey(ValueKey('book-${bookableTrip.id}'));
      await _scrollTripButtonIntoView(tester, bookButton);
      await tester.tap(bookButton);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('passenger-name')),
        'Ayyappa Devotee',
      );
      await tester.enterText(
        find.byKey(const ValueKey('phone-number')),
        '9876543210',
      );

      await tester.tap(find.byKey(const ValueKey('confirm-booking')));
      await tester.pump();

      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(find.byKey(const ValueKey('confirm-booking')))
            .onPressed,
        isNull,
      );

      repository.pendingBooking!.completeError(
        const MockApiException('Temporary network error'),
      );
      await tester.pumpAndSettle();

      expect(find.text('Temporary network error'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);

      await tester.tap(find.byTooltip('Back to trips'));
      await tester.pumpAndSettle();

      expect(find.text('Temporary network error'), findsNothing);
      await _scrollTripButtonIntoView(tester, bookButton);
      expect(bookButton, findsOneWidget);
    },
  );

  testWidgets('splash screen opens trip list on Get Started without breaking localization', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final api = MockShuttleApi(
      failureRate: 0,
      minLatency: Duration.zero,
      maxLatency: Duration.zero,
      clock: () => fixedNow,
    );

    await tester.pumpWidget(
      ShuttleApp(
        shuttleRepository: MockShuttleRepository(api),
        selectionRepository: MemorySelectionRepository(),
        clock: () => fixedNow,
        showSplash: true,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('splash-get-started')), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);

    await tester.tap(find.byTooltip('Language'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Malayalam'));
    await tester.pumpAndSettle();
    expect(find.text('ആരംഭിക്കുക'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('splash-get-started')));
    await tester.pumpAndSettle();

    expect(find.text('യാത്രാമാർഗം തിരഞ്ഞെടുക്കുക'), findsOneWidget);
    expect(find.byKey(const ValueKey('trip-list-scroll')), findsOneWidget);
  });

  testWidgets('deep link bypasses splash screen directly to requested trips', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final api = MockShuttleApi(
      failureRate: 0,
      minLatency: Duration.zero,
      maxLatency: Duration.zero,
      clock: () => fixedNow,
    );

    await tester.pumpWidget(
      ShuttleApp(
        shuttleRepository: MockShuttleRepository(api),
        selectionRepository: MemorySelectionRepository(),
        clock: () => fixedNow,
        showSplash: true,
        initialLocation: 'tdbshuttle://trips?route=NLK-PMB&date=2026-12-27',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('splash-get-started')), findsNothing);
    expect(
      tester
          .widget<ChoiceChip>(find.byKey(const ValueKey('route-NLK-PMB')))
          .selected,
      isTrue,
    );
    expect(
      tester
          .widget<ChoiceChip>(find.byKey(const ValueKey('date-2026-12-27')))
          .selected,
      isTrue,
    );
  });

  testWidgets('trip list share button builds WhatsApp deep link payload', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final api = MockShuttleApi(
      failureRate: 0,
      minLatency: Duration.zero,
      maxLatency: Duration.zero,
      clock: () => fixedNow,
    );
    Uri? sharedUri;
    String? sharedMessage;

    await tester.pumpWidget(
      ShuttleApp(
        shuttleRepository: MockShuttleRepository(api),
        selectionRepository: MemorySelectionRepository(),
        clock: () => fixedNow,
        onShareToWhatsApp: (uri, message) async {
          sharedUri = uri;
          sharedMessage = message;
        },
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('share-trips-link')));
    await tester.pumpAndSettle();

    expect(sharedUri?.host, 'wa.me');
    expect(
      sharedMessage,
      contains('tdbshuttle://trips?route=NLK-PMB&date=2026-12-23'),
    );
    expect(find.byKey(const ValueKey('share-deep-link-preview')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('close-share-sheet')));
    await tester.pumpAndSettle();
  });

  testWidgets('booked ticket share button attaches booking ref and deep link', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final api = MockShuttleApi(
      failureRate: 0,
      minLatency: Duration.zero,
      maxLatency: Duration.zero,
      clock: () => fixedNow,
    );
    final route = (await api.getRoutes()).first;
    final tomorrow = DateTime(fixedNow.year, fixedNow.month, fixedNow.day + 1);
    final trip = (await api.getTrips(
      route.id,
      tomorrow,
    )).firstWhere((candidate) => candidate.availableSeats > 0);
    Uri? sharedUri;
    String? sharedMessage;

    await tester.pumpWidget(
      ShuttleApp(
        shuttleRepository: MockShuttleRepository(api),
        selectionRepository: MemorySelectionRepository(),
        clock: () => fixedNow,
        onShareToWhatsApp: (uri, message) async {
          sharedUri = uri;
          sharedMessage = message;
        },
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(
        ValueKey('date-${tomorrow.year}-${tomorrow.month}-${tomorrow.day}'),
      ),
    );
    await tester.pumpAndSettle();

    final bookButton = find.byKey(ValueKey('book-${trip.id}'));
    await _scrollTripButtonIntoView(tester, bookButton);
    await tester.tap(bookButton);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('passenger-name')),
      'Ayyappa Devotee',
    );
    await tester.enterText(
      find.byKey(const ValueKey('phone-number')),
      '9876543210',
    );
    await tester.tap(find.byKey(const ValueKey('confirm-booking')));
    await tester.pumpAndSettle();

    final shareButton = find.byKey(const ValueKey('share-booking-whatsapp'));
    await tester.ensureVisible(shareButton);
    await tester.tap(shareButton);
    await tester.pumpAndSettle();

    expect(sharedUri?.host, 'wa.me');
    expect(sharedMessage, contains('Reference: SH-'));
    expect(
      sharedMessage,
      contains('tdbshuttle://trips?route=NLK-PMB&date=2026-12-24'),
    );
    expect(find.byKey(const ValueKey('share-deep-link-preview')), findsOneWidget);
  });
}

Future<void> _scrollTripButtonIntoView(
  WidgetTester tester,
  Finder button,
) async {
  final tripList = find.byKey(const ValueKey('trip-list-scroll'));
  final scrollable = find
      .descendant(of: tripList, matching: find.byType(Scrollable))
      .first;
  await tester.scrollUntilVisible(button, 160, scrollable: scrollable);
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
}

Future<void> _scrollTripListToTop(WidgetTester tester) async {
  await tester.drag(
    find.byKey(const ValueKey('trip-list-scroll')),
    const Offset(0, 600),
  );
  await tester.pumpAndSettle();
}

class _ToggleFailureShuttleRepository implements ShuttleRepository {
  _ToggleFailureShuttleRepository(this.api);

  final MockShuttleApi api;
  bool shouldFailRoutes = false;

  @override
  Future<List<ShuttleRoute>> getRoutes() async {
    if (shouldFailRoutes) {
      throw const MockApiException('Could not reach shuttle service.');
    }
    return api.getRoutes();
  }

  @override
  Future<List<ShuttleTrip>> getTrips(String routeId, DateTime date) =>
      api.getTrips(routeId, date);

  @override
  Future<ShuttleTrip> getTrip(String tripId) => api.getTrip(tripId);

  @override
  Future<Booking> createBooking(BookingRequest request) =>
      api.createBooking(request);

  @override
  Future<List<Booking>> getBookings(String phone) => api.getBookings(phone);

  @override
  Future<Booking> cancelBooking(String bookingId) =>
      api.cancelBooking(bookingId);
}

class _ControlledBookingRepository extends MockShuttleRepository {
  _ControlledBookingRepository(super.api);

  Completer<Booking>? pendingBooking;

  @override
  Future<Booking> createBooking(BookingRequest request) {
    pendingBooking = Completer<Booking>();
    return pendingBooking!.future;
  }
}

class _ControlledCancellationRepository extends MockShuttleRepository {
  _ControlledCancellationRepository(super.api);

  Completer<Booking>? pendingCancellation;

  @override
  Future<Booking> cancelBooking(String bookingId) {
    pendingCancellation = Completer<Booking>();
    return pendingCancellation!.future;
  }
}
