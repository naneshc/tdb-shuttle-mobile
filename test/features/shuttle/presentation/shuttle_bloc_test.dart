import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:tdb_shuttle_mobile/core/progress/shuttle_progress.dart';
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
  Future<Booking> createBooking(BookingRequest request) =>
      throw UnimplementedError();

  @override
  Future<List<Booking>> getBookings(String phone) => throw UnimplementedError();

  @override
  Future<Booking> cancelBooking(String bookingId) => throw UnimplementedError();
}

bool _sameDay(DateTime first, DateTime second) =>
    first.year == second.year &&
    first.month == second.month &&
    first.day == second.day;
