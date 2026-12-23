import 'package:flutter_test/flutter_test.dart';
import 'package:tdb_shuttle_mobile/features/shuttle/data/datasources/mock_shuttle_api.dart';
import 'package:tdb_shuttle_mobile/features/shuttle/domain/entities/booking.dart';

void main() {
  group('MockShuttleApi', () {
    final now = DateTime(2026, 12, 23, 11);

    MockShuttleApi createApi({
      double failureRate = 0,
      double postCommitFailureRate = 0,
    }) => MockShuttleApi(
      failureRate: failureRate,
      postCommitFailureRate: postCommitFailureRate,
      minLatency: Duration.zero,
      maxLatency: Duration.zero,
      clock: () => now,
    );

    test(
      'seeds three routes and trips for seven days with availability states',
      () async {
        final api = createApi();
        final routes = await api.getRoutes();

        expect(routes, hasLength(3));
        for (final route in routes) {
          for (var day = 0; day < 7; day++) {
            final trips = await api.getTrips(
              route.id,
              now.add(Duration(days: day)),
            );
            expect(trips, hasLength(4));
          }
        }

        final todaysTrips = await api.getTrips(routes.first.id, now);
        expect(todaysTrips.any((trip) => trip.isDepartedAt(now)), isTrue);
        expect(todaysTrips.any((trip) => trip.isFull), isTrue);
        expect(todaysTrips.any((trip) => trip.availableSeats > 0), isTrue);
      },
    );

    test(
      'booking reserves shared seats and cancellation restores them',
      () async {
        final api = createApi();
        final route = (await api.getRoutes()).first;
        final trip = (await api.getTrips(route.id, now)).firstWhere(
          (trip) => trip.departureAt.isAfter(now) && trip.availableSeats >= 2,
        );

        final booking = await api.createBooking(
          BookingRequest(
            tripId: trip.id,
            passengerName: '  Devotee  ',
            phone: ' 9876543210 ',
            seats: 2,
            idempotencyKey: 'reserve-and-cancel',
          ),
        );

        expect(booking.passengerName, 'Devotee');
        expect(booking.phone, '9876543210');
        expect(booking.status, BookingStatus.active);
        expect(
          (await api.getTrips(
            route.id,
            now,
          )).firstWhere((candidate) => candidate.id == trip.id).availableSeats,
          trip.availableSeats - 2,
        );
        expect(await api.getBookings('9876543210'), [booking]);

        final cancelled = await api.cancelBooking(booking.id);
        expect(cancelled.status, BookingStatus.cancelled);
        expect(
          (await api.getTrips(
            route.id,
            now,
          )).firstWhere((candidate) => candidate.id == trip.id).availableSeats,
          trip.availableSeats,
        );
        expect(
          (await api.getBookings('9876543210')).single.status,
          BookingStatus.cancelled,
        );
      },
    );

    test('a departed trip cannot be cancelled', () async {
      var currentTime = now;
      final api = MockShuttleApi(
        failureRate: 0,
        minLatency: Duration.zero,
        maxLatency: Duration.zero,
        clock: () => currentTime,
      );
      final route = (await api.getRoutes()).first;
      final trip = (await api.getTrips(route.id, now)).firstWhere(
        (trip) => trip.departureAt.isAfter(currentTime),
      );
      final booking = await api.createBooking(
        BookingRequest(
          tripId: trip.id,
          passengerName: 'Devotee',
          phone: '9876543210',
          seats: 1,
          idempotencyKey: 'cancel-after-departure',
        ),
      );
      currentTime = trip.departureAt;

      await expectLater(
        api.cancelBooking(booking.id),
        throwsA(
          isA<MockApiException>().having(
            (error) => error.message,
            'message',
            contains('already departed'),
          ),
        ),
      );
      expect((await api.getBookings(booking.phone)).single.status, BookingStatus.active);
      expect(
        (await api.getTrips(route.id, now))
            .singleWhere((candidate) => candidate.id == trip.id)
            .availableSeats,
        trip.availableSeats - 1,
      );
    });

    test('concurrent bookings cannot sell the same remaining seats', () async {
      final api = createApi();
      final route = (await api.getRoutes()).first;
      final trip = (await api.getTrips(route.id, now)).firstWhere(
        (trip) => trip.departureAt.isAfter(now) && trip.availableSeats > 0,
      );
      final request = BookingRequest(
        tripId: trip.id,
        passengerName: 'Devotee',
        phone: '9876543210',
        seats: trip.availableSeats,
        idempotencyKey: 'first-request',
      );
      final secondRequest = BookingRequest(
        tripId: request.tripId,
        passengerName: request.passengerName,
        phone: request.phone,
        seats: request.seats,
        idempotencyKey: 'second-request',
      );

      await expectLater(
        Future.wait([
          api.createBooking(request),
          api.createBooking(secondRequest),
        ]),
        throwsA(isA<MockApiException>()),
      );

      expect(
        (await api.getTrips(
          route.id,
          now,
        )).firstWhere((candidate) => candidate.id == trip.id).availableSeats,
        0,
      );
      expect(await api.getBookings(request.phone), hasLength(1));
    });

    test('repeated idempotency key returns the original booking', () async {
      final api = createApi();
      final route = (await api.getRoutes()).first;
      final trip = (await api.getTrips(route.id, now)).firstWhere(
        (trip) => trip.departureAt.isAfter(now) && trip.availableSeats > 0,
      );
      final request = BookingRequest(
        tripId: trip.id,
        passengerName: 'Devotee',
        phone: '9876543210',
        seats: 1,
        idempotencyKey: 'same-submit',
      );

      final bookings = await Future.wait([
        api.createBooking(request),
        api.createBooking(request),
      ]);

      expect(bookings[0], same(bookings[1]));
      expect(await api.getBookings(request.phone), hasLength(1));
      expect(
        (await api.getTrips(route.id, now))
            .singleWhere((candidate) => candidate.id == trip.id)
            .availableSeats,
        trip.availableSeats - 1,
      );
    });

    test('retry returns booking after a committed response is lost', () async {
      final api = createApi(postCommitFailureRate: 1);
      final route = (await api.getRoutes()).first;
      final trip = (await api.getTrips(route.id, now)).firstWhere(
        (trip) => trip.departureAt.isAfter(now) && trip.availableSeats > 0,
      );
      final request = BookingRequest(
        tripId: trip.id,
        passengerName: 'Devotee',
        phone: '9876543210',
        seats: 1,
        idempotencyKey: 'retry-after-lost-response',
      );

      await expectLater(
        api.createBooking(request),
        throwsA(isA<MockApiException>()),
      );
      final booking = await api.createBooking(request);

      expect(await api.getBookings(request.phone), [booking]);
      expect(
        (await api.getTrips(route.id, now))
            .singleWhere((candidate) => candidate.id == trip.id)
            .availableSeats,
        trip.availableSeats - 1,
      );
    });

    test(
      'throws a typed error when the configured network always fails',
      () async {
        final api = createApi(failureRate: 1);

        await expectLater(api.getRoutes(), throwsA(isA<MockApiException>()));
      },
    );
  });
}
