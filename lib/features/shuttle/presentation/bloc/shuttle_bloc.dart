import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/progress/shuttle_progress.dart';
import '../../domain/entities/booking.dart';
import '../../domain/entities/saved_selection.dart';
import '../../domain/entities/shuttle_route.dart';
import '../../domain/entities/shuttle_trip.dart';
import '../../domain/usecases/selection_use_cases.dart';
import '../../domain/usecases/shuttle_use_cases.dart';

abstract class ShuttleEvent {
  const ShuttleEvent();
}

class DashboardStarted extends ShuttleEvent {
  const DashboardStarted();
}

class RouteSelected extends ShuttleEvent {
  const RouteSelected(this.routeId);

  final String routeId;
}

class DateSelected extends ShuttleEvent {
  const DateSelected(this.date);

  final DateTime date;
}

class TripsRefreshed extends ShuttleEvent {
  const TripsRefreshed();
}

class BookingSubmitted extends ShuttleEvent {
  const BookingSubmitted(this.request);

  final BookingRequest request;
}

class BookingFormOpened extends ShuttleEvent {
  const BookingFormOpened();
}

class ShuttleState {
  const ShuttleState({
    required this.routes,
    required this.trips,
    required this.selectedRouteId,
    required this.selectedDate,
    required this.isLoading,
    required this.isSubmitting,
    this.error,
    this.bookingError,
    this.booking,
  });

  factory ShuttleState.initial({DateTime? today}) => ShuttleState(
    routes: const [],
    trips: const [],
    selectedRouteId: null,
    selectedDate: _dateOnly(today ?? DateTime.now()),
    isLoading: true,
    isSubmitting: false,
  );

  final List<ShuttleRoute> routes;
  final List<ShuttleTrip> trips;
  final String? selectedRouteId;
  final DateTime selectedDate;
  final bool isLoading;
  final bool isSubmitting;
  final String? error;
  final String? bookingError;
  final Booking? booking;

  ShuttleState copyWith({
    List<ShuttleRoute>? routes,
    List<ShuttleTrip>? trips,
    String? selectedRouteId,
    bool clearSelectedRoute = false,
    DateTime? selectedDate,
    bool? isLoading,
    bool? isSubmitting,
    String? error,
    bool clearError = false,
    String? bookingError,
    bool clearBookingError = false,
    Booking? booking,
    bool clearBooking = false,
  }) => ShuttleState(
    routes: routes ?? this.routes,
    trips: trips ?? this.trips,
    selectedRouteId: clearSelectedRoute
        ? null
        : selectedRouteId ?? this.selectedRouteId,
    selectedDate: selectedDate ?? this.selectedDate,
    isLoading: isLoading ?? this.isLoading,
    isSubmitting: isSubmitting ?? this.isSubmitting,
    error: clearError ? null : error ?? this.error,
    bookingError: clearBookingError ? null : bookingError ?? this.bookingError,
    booking: clearBooking ? null : booking ?? this.booking,
  );
}

class ShuttleBloc extends Bloc<ShuttleEvent, ShuttleState> {
  ShuttleBloc({
    required this.getRoutes,
    required this.getTrips,
    required this.createBooking,
    required this.loadSelection,
    required this.saveSelection,
    required this.progress,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       super(ShuttleState.initial(today: (clock ?? DateTime.now)())) {
    on<DashboardStarted>(_onDashboardStarted);
    on<RouteSelected>(_onRouteSelected);
    on<DateSelected>(_onDateSelected);
    on<TripsRefreshed>(_onTripsRefreshed);
    on<BookingFormOpened>(_onBookingFormOpened);
    on<BookingSubmitted>(_onBookingSubmitted);
  }

  final GetRoutes getRoutes;
  final GetTrips getTrips;
  final CreateBooking createBooking;
  final LoadSelection loadSelection;
  final SaveSelection saveSelection;
  final ShuttleProgress progress;
  final DateTime Function() _clock;

  Future<void> _onDashboardStarted(
    DashboardStarted event,
    Emitter<ShuttleState> emit,
  ) async {
    progress.start();
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final routes = await getRoutes();
      final saved = await loadSelection();
      if (routes.isEmpty) {
        throw StateError('No shuttle routes are available.');
      }
      final routeId = routes.any((route) => route.id == saved?.routeId)
          ? saved!.routeId
          : routes.first.id;
      final today = _dateOnly(_clock());
      final latestDate = today.add(const Duration(days: 6));
      final savedDate = saved == null ? null : _dateOnly(saved.date);
      final selectedDate =
          savedDate != null &&
              !savedDate.isBefore(today) &&
              !savedDate.isAfter(latestDate)
          ? savedDate
          : today;
      final trips = await getTrips(routeId: routeId, date: selectedDate);
      emit(
        state.copyWith(
          routes: routes,
          trips: trips,
          selectedRouteId: routeId,
          selectedDate: selectedDate,
          isLoading: false,
          clearError: true,
        ),
      );
    } catch (error) {
      emit(state.copyWith(isLoading: false, error: error.toString()));
    } finally {
      progress.finish();
    }
  }

  Future<void> _onRouteSelected(
    RouteSelected event,
    Emitter<ShuttleState> emit,
  ) async {
    if (!state.routes.any((route) => route.id == event.routeId)) return;
    await _loadTrips(event.routeId, state.selectedDate, emit);
  }

  Future<void> _onDateSelected(
    DateSelected event,
    Emitter<ShuttleState> emit,
  ) async {
    await _loadTrips(state.selectedRouteId, _dateOnly(event.date), emit);
  }

  Future<void> _onTripsRefreshed(
    TripsRefreshed event,
    Emitter<ShuttleState> emit,
  ) async {
    await _loadTrips(state.selectedRouteId, state.selectedDate, emit);
  }

  Future<void> _loadTrips(
    String? routeId,
    DateTime date,
    Emitter<ShuttleState> emit,
  ) async {
    if (routeId == null) return;
    progress.start();
    emit(
      state.copyWith(
        selectedRouteId: routeId,
        selectedDate: date,
        isLoading: true,
        clearError: true,
      ),
    );
    try {
      final trips = await getTrips(routeId: routeId, date: date);
      await saveSelection(SavedSelection(routeId: routeId, date: date));
      if (_isCurrentSelection(routeId, date)) {
        emit(state.copyWith(trips: trips, isLoading: false, clearError: true));
      }
    } catch (error) {
      if (_isCurrentSelection(routeId, date)) {
        emit(state.copyWith(isLoading: false, error: error.toString()));
      }
    } finally {
      progress.finish();
    }
  }

  void _onBookingFormOpened(
    BookingFormOpened event,
    Emitter<ShuttleState> emit,
  ) {
    emit(state.copyWith(clearBooking: true, clearBookingError: true));
  }

  Future<void> _onBookingSubmitted(
    BookingSubmitted event,
    Emitter<ShuttleState> emit,
  ) async {
    progress.start();
    emit(
      state.copyWith(
        isSubmitting: true,
        clearBooking: true,
        clearBookingError: true,
      ),
    );
    try {
      final booking = await createBooking(event.request);
      final trips = state.trips.map((trip) {
        if (trip.id != booking.tripId) return trip;
        final remaining = trip.availableSeats - booking.seats;
        return trip.withAvailableSeats(remaining < 0 ? 0 : remaining);
      }).toList();
      emit(
        state.copyWith(
          trips: trips,
          booking: booking,
          isSubmitting: false,
          clearBookingError: true,
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(isSubmitting: false, bookingError: error.toString()),
      );
    } finally {
      progress.finish();
    }
  }

  bool _isCurrentSelection(String routeId, DateTime date) =>
      state.selectedRouteId == routeId && _sameDay(state.selectedDate, date);

  static bool _sameDay(DateTime first, DateTime second) =>
      first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;
}

DateTime _dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);
