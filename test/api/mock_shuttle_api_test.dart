import 'package:flutter_test/flutter_test.dart';
import 'package:tdb_shuttle_mobile/features/shuttle/data/datasources/mock_shuttle_api.dart';
import 'package:tdb_shuttle_mobile/features/shuttle/domain/entities/booking.dart';

void main() {
  group('MockShuttleApi', () {
    final now = DateTime(2026, 12, 23, 11);

    MockShuttleApi createApi({double failureRate = 0}) => MockShuttleApi(
      failureRate: failureRate,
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
      );

      await expectLater(
        Future.wait([api.createBooking(request), api.createBooking(request)]),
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

    test(
      'throws a typed error when the configured network always fails',
      () async {
        final api = createApi(failureRate: 1);

        await expectLater(api.getRoutes(), throwsA(isA<MockApiException>()));
      },
    );
  });
}
