import 'dart:math';

import '../../../../core/time/indian_standard_time.dart';
import '../../domain/entities/booking.dart';
import '../../domain/entities/shuttle_route.dart';
import '../../domain/entities/shuttle_trip.dart';

class MockApiException implements Exception {
  const MockApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class MockShuttleApi {
  MockShuttleApi({
    this.failureRate = 0.2,
    this.postCommitFailureRate = 0,
    this.minLatency = const Duration(milliseconds: 200),
    this.maxLatency = const Duration(milliseconds: 1500),
    Random? random,
    DateTime Function()? clock,
  }) : _random = random ?? Random(),
       _clock = clock ?? DateTime.now {
    if (failureRate < 0 || failureRate > 1) {
      throw ArgumentError.value(failureRate, 'failureRate', 'Must be 0..1');
    }
    if (postCommitFailureRate < 0 || postCommitFailureRate > 1) {
      throw ArgumentError.value(
        postCommitFailureRate,
        'postCommitFailureRate',
        'Must be 0..1',
      );
    }
    if (minLatency.isNegative || maxLatency < minLatency) {
      throw ArgumentError('Latency must be non-negative and max >= min.');
    }

    routes = List.unmodifiable(_seedRoutes());
    _trips = {for (final route in routes) route.id: _seedTrips(route)};
  }

  final double failureRate;
  final double postCommitFailureRate;
  final Duration minLatency;
  final Duration maxLatency;
  final Random _random;
  final DateTime Function() _clock;
  late final List<ShuttleRoute> routes;
  late final Map<String, List<ShuttleTrip>> _trips;
  final Map<String, Booking> _bookings = {};
  final Map<String, _IdempotentBooking> _idempotentBookings = {};
  int _bookingSequence = 0;

  Future<List<ShuttleRoute>> getRoutes() async {
    await _beforeCall();
    return List.unmodifiable(routes);
  }

  Future<List<ShuttleTrip>> getTrips(String routeId, DateTime date) async {
    await _beforeCall();
    final trips = _trips[routeId];
    if (trips == null) {
      throw MockApiException('The selected route could not be found.');
    }

    return List.unmodifiable(
      trips
          .where(
            (trip) => _sameDay(
              IndianStandardTime.fromInstant(trip.departureAt),
              date,
            ),
          )
          .toList()
        ..sort(
          (first, second) => first.departureAt.compareTo(second.departureAt),
        ),
    );
  }

  Future<ShuttleTrip> getTrip(String tripId) async {
    await _beforeCall();
    final trip = _findTrip(tripId);
    if (trip == null) {
      throw const MockApiException('The booked trip could not be found.');
    }
    return trip;
  }

  Future<Booking> createBooking(BookingRequest request) async {
    await _beforeCall();
    final idempotencyKey = request.idempotencyKey.trim();
    if (idempotencyKey.isEmpty) {
      throw const MockApiException('A booking request key is required.');
    }
    final priorSubmission = _idempotentBookings[idempotencyKey];
    if (priorSubmission != null) {
      if (!priorSubmission.matches(request)) {
        throw const MockApiException(
          'This booking request key was already used for different details.',
        );
      }
      return priorSubmission.booking;
    }

    if (request.seats < 1) {
      throw const MockApiException('Choose at least one seat.');
    }
    if (request.passengerName.trim().isEmpty) {
      throw const MockApiException('Enter the passenger name.');
    }
    if (request.phone.trim().isEmpty) {
      throw const MockApiException('Enter a phone number.');
    }

    final trip = _findTrip(request.tripId);
    if (trip == null) {
      throw const MockApiException('This trip is no longer available.');
    }
    if (trip.isDepartedAt(_clock())) {
      throw const MockApiException('This trip has already departed.');
    }
    if (trip.availableSeats < request.seats) {
      throw const MockApiException('Not enough seats remain on this trip.');
    }

    final updatedTrip = trip.withAvailableSeats(
      trip.availableSeats - request.seats,
    );
    _replaceTrip(updatedTrip);

    final booking = Booking(
      id: 'SH-${_clock().millisecondsSinceEpoch}-${++_bookingSequence}',
      tripId: trip.id,
      passengerName: request.passengerName.trim(),
      phone: request.phone.trim(),
      seats: request.seats,
      status: BookingStatus.active,
      createdAt: _clock(),
    );
    _bookings[booking.id] = booking;
    _idempotentBookings[idempotencyKey] = _IdempotentBooking(
      request: request,
      booking: booking,
    );
    if (_random.nextDouble() < postCommitFailureRate) {
      throw const MockApiException('Network error. Please try again.');
    }
    return booking;
  }

  Future<List<Booking>> getBookings(String phone) async {
    await _beforeCall();
    final normalizedPhone = phone.trim();
    return List.unmodifiable(
      _bookings.values
          .where((booking) => booking.phone == normalizedPhone)
          .toList()
        ..sort((first, second) => second.createdAt.compareTo(first.createdAt)),
    );
  }

  Future<Booking> cancelBooking(String bookingId) async {
    await _beforeCall();
    final booking = _bookings[bookingId];
    if (booking == null) {
      throw const MockApiException('The booking could not be found.');
    }
    if (booking.status == BookingStatus.cancelled) {
      throw const MockApiException('This booking has already been cancelled.');
    }

    final trip = _findTrip(booking.tripId);
    if (trip == null) {
      throw const MockApiException('The booked trip could not be found.');
    }
    if (trip.isDepartedAt(_clock())) {
      throw const MockApiException(
        'This trip has already departed and cannot be cancelled.',
      );
    }

    final cancelled = booking.copyWith(status: BookingStatus.cancelled);
    _bookings[bookingId] = cancelled;
    _replaceTrip(trip.withAvailableSeats(trip.availableSeats + booking.seats));
    return cancelled;
  }

  Future<void> _beforeCall() async {
    final latencyRange =
        maxLatency.inMilliseconds - minLatency.inMilliseconds + 1;
    final latency = minLatency.inMilliseconds + _random.nextInt(latencyRange);
    if (latency > 0) {
      await Future<void>.delayed(Duration(milliseconds: latency));
    }
    if (_random.nextDouble() < failureRate) {
      throw const MockApiException('Network error. Please try again.');
    }
  }

  ShuttleTrip? _findTrip(String tripId) {
    for (final trips in _trips.values) {
      for (final trip in trips) {
        if (trip.id == tripId) return trip;
      }
    }
    return null;
  }

  void _replaceTrip(ShuttleTrip updatedTrip) {
    final trips = _trips[updatedTrip.routeId]!;
    final index = trips.indexWhere((trip) => trip.id == updatedTrip.id);
    trips[index] = updatedTrip;
  }

  List<ShuttleRoute> _seedRoutes() => const [
    ShuttleRoute(
      id: 'nilakkal-pamba',
      deepLinkCode: 'NLK-PMB',
      origin: 'Nilakkal',
      destination: 'Pamba',
      durationMinutes: 45,
      fareRupees: 120,
    ),
    ShuttleRoute(
      id: 'pamba-sannidhanam',
      deepLinkCode: 'PMB-SAN',
      origin: 'Pamba',
      destination: 'Sannidhanam',
      durationMinutes: 70,
      fareRupees: 160,
    ),
    ShuttleRoute(
      id: 'sannidhanam-pamba',
      deepLinkCode: 'SAN-PMB',
      origin: 'Sannidhanam',
      destination: 'Pamba',
      durationMinutes: 65,
      fareRupees: 160,
    ),
  ];

  List<ShuttleTrip> _seedTrips(ShuttleRoute route) {
    final routeIndex = routes.indexOf(route);
    final today = IndianStandardTime.today(_clock());
    const departureHours = [6, 9, 12, 15];
    return [
      for (var day = 0; day < 7; day++)
        for (var slot = 0; slot < departureHours.length; slot++)
          ShuttleTrip(
            id:
                '${route.id}-${_dateId(today.add(Duration(days: day)))}-'
                '${departureHours[slot].toString().padLeft(2, '0')}00',
            routeId: route.id,
            departureAt: IndianStandardTime.at(
              DateTime(today.year, today.month, today.day + day),
              hour: departureHours[slot],
            ),
            seatCapacity: 40,
            availableSeats: (day + routeIndex + slot) % 7 == 0
                ? 0
                : 7 + ((day + routeIndex * 3 + slot * 5) % 34),
            fareRupees: route.fareRupees,
          ),
    ];
  }

  static bool _sameDay(DateTime first, DateTime second) =>
      first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;

  static String _dateId(DateTime date) =>
      '${date.year}${date.month.toString().padLeft(2, '0')}'
      '${date.day.toString().padLeft(2, '0')}';
}

class _IdempotentBooking {
  const _IdempotentBooking({required this.request, required this.booking});

  final BookingRequest request;
  final Booking booking;

  bool matches(BookingRequest other) =>
      request.tripId == other.tripId &&
      request.passengerName.trim() == other.passengerName.trim() &&
      request.phone.trim() == other.phone.trim() &&
      request.seats == other.seats;
}
