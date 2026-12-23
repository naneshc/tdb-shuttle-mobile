import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:tdb_shuttle_mobile/core/progress/shuttle_progress.dart';
import 'package:tdb_shuttle_mobile/features/shuttle/data/datasources/mock_shuttle_api.dart';
import 'package:tdb_shuttle_mobile/features/shuttle/domain/entities/booking.dart';
import 'package:tdb_shuttle_mobile/features/shuttle/domain/entities/shuttle_route.dart';
import 'package:tdb_shuttle_mobile/features/shuttle/domain/entities/shuttle_trip.dart';
import 'package:tdb_shuttle_mobile/features/shuttle/domain/repositories/shuttle_repository.dart';
import 'package:tdb_shuttle_mobile/features/shuttle/domain/usecases/selection_use_cases.dart';
import 'package:tdb_shuttle_mobile/features/shuttle/domain/usecases/shuttle_use_cases.dart';
import 'package:tdb_shuttle_mobile/features/shuttle/presentation/bloc/shuttle_bloc.dart';

import '../../../test_support/memory_selection_repository.dart';

void main() {
  test('a late response cannot replace a newer date selection', () async {
    final now = DateTime(2026, 12, 23, 11);
    final firstDate = DateTime(2026, 12, 24);
    final latestDate = DateTime(2026, 12, 25);
    final route = const ShuttleRoute(
      id: 'nilakkal-pamba',
      deepLinkCode: 'NLK-PMB',
      origin: 'Nilakkal',
      destination: 'Pamba',
      durationMinutes: 45,
      fareRupees: 120,
    );
    final initialTrip = _trip('initial-date', route.id, now);
    final firstTrip = _trip('first-date', route.id, firstDate);
    final latestTrip = _trip('latest-date', route.id, latestDate);
    final repository = _OutOfOrderShuttleRepository(
      route: route,
      initialDate: now,
      firstDate: firstDate,
      latestDate: latestDate,
      initialTrip: initialTrip,
      firstTrip: firstTrip,
      latestTrip: latestTrip,
    );
    final selectionRepository = MemorySelectionRepository();
    final progress = ShuttleProgress();
    final bloc = ShuttleBloc(
      getRoutes: GetRoutes(repository),
      getTrips: GetTrips(repository),
      createBooking: CreateBooking(repository),
      getBookings: GetBookings(repository),
      getTrip: GetTrip(repository),
      cancelBooking: CancelBooking(repository),
      loadSelection: LoadSelection(selectionRepository),
      saveSelection: SaveSelection(selectionRepository),
      progress: progress,
      clock: () => now,
    );

    final initialLoaded = bloc.stream.firstWhere(
      (state) => state.routes.isNotEmpty && !state.isLoading,
    );
    bloc.add(const DashboardStarted());
    await initialLoaded;

    bloc.add(DateSelected(firstDate));
    await repository.firstRequestStarted.future;
    bloc.add(DateSelected(latestDate));
    await repository.latestRequestStarted.future;

    final latestLoaded = bloc.stream.firstWhere(
      (state) =>
          state.selectedDate == latestDate &&
          state.trips.any((trip) => trip.id == latestTrip.id) &&
          !state.isLoading,
    );
    repository.latestResponse.complete([latestTrip]);
    await latestLoaded;

    repository.firstResponse.complete([firstTrip]);
    await Future<void>.delayed(const Duration(milliseconds: 10));

    expect(bloc.state.selectedDate, latestDate);
    expect(bloc.state.trips.map((trip) => trip.id), [latestTrip.id]);
    expect((await selectionRepository.load())?.date, latestDate);

    await bloc.close();
    progress.dispose();
  });

  test('only one booking request runs for repeated submit events', () async {
    final now = DateTime(2026, 12, 23, 11);
    final repository = _DelayedBookingRepository();
    final selectionRepository = MemorySelectionRepository();
    final progress = ShuttleProgress();
    final bloc = ShuttleBloc(
      getRoutes: GetRoutes(repository),
      getTrips: GetTrips(repository),
      createBooking: CreateBooking(repository),
      getBookings: GetBookings(repository),
      getTrip: GetTrip(repository),
      cancelBooking: CancelBooking(repository),
      loadSelection: LoadSelection(selectionRepository),
      saveSelection: SaveSelection(selectionRepository),
      progress: progress,
      clock: () => now,
    );
    final request = BookingRequest(
      tripId: 'trip-1',
      passengerName: 'Devotee',
      phone: '9876543210',
      seats: 1,
      idempotencyKey: 'submit-once',
    );

    bloc.add(BookingSubmitted(request));
    bloc.add(BookingSubmitted(request));
    await repository.bookingStarted.future;

    expect(repository.bookingCalls, 1);
    final bookingSaved = bloc.stream.firstWhere(
      (state) => state.booking != null,
    );
    repository.bookingResponse.complete(
      Booking(
        id: 'SH-1',
        tripId: request.tripId,
        passengerName: request.passengerName,
        phone: request.phone,
        seats: request.seats,
        status: BookingStatus.active,
        createdAt: now,
      ),
    );
    await bookingSaved;

    await bloc.close();
    progress.dispose();
  });

  test(
    'cancellation is optimistic and rolls back with an error on failure',
    () async {
      final now = DateTime(2026, 12, 23, 11);
      final route = const ShuttleRoute(
        id: 'nilakkal-pamba',
        deepLinkCode: 'NLK-PMB',
        origin: 'Nilakkal',
        destination: 'Pamba',
        durationMinutes: 45,
        fareRupees: 120,
      );
      final trip = _trip('booking-trip', route.id, now);
      final booking = Booking(
        id: 'SH-1',
        tripId: trip.id,
        passengerName: 'Devotee',
        phone: '9876543210',
        seats: 2,
        status: BookingStatus.active,
        createdAt: now,
      );
      final repository = _CancellationRepository(
        route: route,
        trip: trip,
        booking: booking,
      );
      final selectionRepository = MemorySelectionRepository();
      final progress = ShuttleProgress();
      final bloc = ShuttleBloc(
        getRoutes: GetRoutes(repository),
        getTrips: GetTrips(repository),
        createBooking: CreateBooking(repository),
        getBookings: GetBookings(repository),
        getTrip: GetTrip(repository),
        cancelBooking: CancelBooking(repository),
        loadSelection: LoadSelection(selectionRepository),
        saveSelection: SaveSelection(selectionRepository),
        progress: progress,
        clock: () => now,
      );
      final dashboardLoaded = bloc.stream.firstWhere(
        (state) => state.routes.isNotEmpty && !state.isLoading,
      );
      bloc.add(const DashboardStarted());
      await dashboardLoaded;

      final bookingsLoaded = bloc.stream.firstWhere(
        (state) => state.bookings.length == 1 && !state.isLoadingBookings,
      );
      bloc.add(const BookingsRequested('9876543210'));
      await bookingsLoaded;

      final optimisticUpdate = bloc.stream.firstWhere(
        (state) => state.bookings.single.status == BookingStatus.cancelled,
      );
      bloc.add(const BookingCancellationRequested('SH-1'));
      await optimisticUpdate;

      final rolledBack = bloc.stream.firstWhere(
        (state) =>
            state.bookings.single.status == BookingStatus.active &&
            state.bookingsError != null,
      );
      repository.cancellationResponse.completeError(
        const MockApiException('Network error. Please try again.'),
      );
      await rolledBack;

      expect(bloc.state.bookings.single.status, BookingStatus.active);
      expect(bloc.state.bookingsError, 'Network error. Please try again.');

      await bloc.close();
      progress.dispose();
    },
  );
}

ShuttleTrip _trip(String id, String routeId, DateTime date) => ShuttleTrip(
  id: id,
  routeId: routeId,
  departureAt: DateTime(date.year, date.month, date.day, 12),
  seatCapacity: 40,
  availableSeats: 10,
  fareRupees: 120,
);

class _OutOfOrderShuttleRepository implements ShuttleRepository {
  _OutOfOrderShuttleRepository({
    required this.route,
    required this.initialDate,
    required this.firstDate,
    required this.latestDate,
    required this.initialTrip,
    required this.firstTrip,
    required this.latestTrip,
  });

  final ShuttleRoute route;
  final DateTime initialDate;
  final DateTime firstDate;
  final DateTime latestDate;
  final ShuttleTrip initialTrip;
  final ShuttleTrip firstTrip;
  final ShuttleTrip latestTrip;
  final Completer<void> firstRequestStarted = Completer<void>();
  final Completer<void> latestRequestStarted = Completer<void>();
  final Completer<List<ShuttleTrip>> firstResponse =
      Completer<List<ShuttleTrip>>();
  final Completer<List<ShuttleTrip>> latestResponse =
      Completer<List<ShuttleTrip>>();

  @override
  Future<List<ShuttleRoute>> getRoutes() async => [route];

  @override
  Future<List<ShuttleTrip>> getTrips(String routeId, DateTime date) {
    if (_sameDay(date, initialDate)) return Future.value([initialTrip]);
    if (_sameDay(date, firstDate)) {
      firstRequestStarted.complete();
      return firstResponse.future;
    }
    if (_sameDay(date, latestDate)) {
      latestRequestStarted.complete();
      return latestResponse.future;
    }
    return Future.value([]);
  }

  @override
  Future<ShuttleTrip> getTrip(String tripId) => throw UnimplementedError();

  @override
  Future<Booking> createBooking(BookingRequest request) =>
      throw UnimplementedError();

  @override
  Future<List<Booking>> getBookings(String phone) => throw UnimplementedError();

  @override
  Future<Booking> cancelBooking(String bookingId) => throw UnimplementedError();
}

class _DelayedBookingRepository implements ShuttleRepository {
  final Completer<void> bookingStarted = Completer<void>();
  final Completer<Booking> bookingResponse = Completer<Booking>();
  int bookingCalls = 0;

  @override
  Future<List<ShuttleRoute>> getRoutes() async => [];

  @override
  Future<List<ShuttleTrip>> getTrips(String routeId, DateTime date) async => [];

  @override
  Future<ShuttleTrip> getTrip(String tripId) => throw UnimplementedError();

  @override
  Future<Booking> createBooking(BookingRequest request) {
    bookingCalls++;
    bookingStarted.complete();
    return bookingResponse.future;
  }

  @override
  Future<List<Booking>> getBookings(String phone) async => [];

  @override
  Future<Booking> cancelBooking(String bookingId) => throw UnimplementedError();
}

class _CancellationRepository implements ShuttleRepository {
  _CancellationRepository({
    required this.route,
    required this.trip,
    required this.booking,
  });

  final ShuttleRoute route;
  final ShuttleTrip trip;
  final Booking booking;
  final Completer<Booking> cancellationResponse = Completer<Booking>();

  @override
  Future<List<ShuttleRoute>> getRoutes() async => [route];

  @override
  Future<List<ShuttleTrip>> getTrips(String routeId, DateTime date) async => [
    trip,
  ];

  @override
  Future<ShuttleTrip> getTrip(String tripId) async => trip;

  @override
  Future<Booking> createBooking(BookingRequest request) =>
      throw UnimplementedError();

  @override
  Future<List<Booking>> getBookings(String phone) async => [booking];

  @override
  Future<Booking> cancelBooking(String bookingId) =>
      cancellationResponse.future;
}

bool _sameDay(DateTime first, DateTime second) =>
    first.year == second.year &&
    first.month == second.month &&
    first.day == second.day;
