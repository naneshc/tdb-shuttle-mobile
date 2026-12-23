import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/progress/shuttle_progress.dart';
import '../../../../core/time/indian_standard_time.dart';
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
  const DashboardStarted({this.routeCode, this.date});

  final String? routeCode;
  final DateTime? date;
}

class DeepLinkOpened extends ShuttleEvent {
  const DeepLinkOpened({required this.routeCode, this.date});

  final String routeCode;
  final DateTime? date;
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

class SelectionBackPressed extends ShuttleEvent {
  const SelectionBackPressed();
}

class BookingSubmitted extends ShuttleEvent {
  const BookingSubmitted(this.request);

  final BookingRequest request;
}

class BookingFormOpened extends ShuttleEvent {
  const BookingFormOpened();
}

class BookingsRequested extends ShuttleEvent {
  const BookingsRequested(this.phone);

  final String phone;
}

class BookingCancellationRequested extends ShuttleEvent {
  const BookingCancellationRequested(this.bookingId);

  final String bookingId;
}

class ShuttleState {
  const ShuttleState({
    required this.routes,
    required this.trips,
    required this.selectedRouteId,
    required this.selectedDate,
    required this.selectionHistory,
    required this.isLoading,
    required this.isSubmitting,
    required this.bookings,
    required this.bookingTrips,
    required this.isLoadingBookings,
    required this.bookingsPhone,
    this.error,
    this.bookingError,
    this.bookingsError,
    this.booking,
  });

  factory ShuttleState.initial({DateTime? today}) => ShuttleState(
    routes: const [],
    trips: const [],
    selectedRouteId: null,
    selectedDate: today ?? IndianStandardTime.today(DateTime.now()),
    selectionHistory: const [],
    isLoading: true,
    isSubmitting: false,
    bookings: const [],
    bookingTrips: const {},
    isLoadingBookings: false,
    bookingsPhone: null,
  );

  final List<ShuttleRoute> routes;
  final List<ShuttleTrip> trips;
  final String? selectedRouteId;
  final DateTime selectedDate;
  final List<SavedSelection> selectionHistory;
  final bool isLoading;
  final bool isSubmitting;
  final List<Booking> bookings;
  final Map<String, ShuttleTrip> bookingTrips;
  final bool isLoadingBookings;
  final String? bookingsPhone;
  final String? error;
  final String? bookingError;
  final String? bookingsError;
  final Booking? booking;

  ShuttleState copyWith({
    List<ShuttleRoute>? routes,
    List<ShuttleTrip>? trips,
    String? selectedRouteId,
    bool clearSelectedRoute = false,
    DateTime? selectedDate,
    List<SavedSelection>? selectionHistory,
    bool? isLoading,
    bool? isSubmitting,
    List<Booking>? bookings,
    Map<String, ShuttleTrip>? bookingTrips,
    bool? isLoadingBookings,
    String? bookingsPhone,
    bool clearBookingsPhone = false,
    String? error,
    bool clearError = false,
    String? bookingError,
    bool clearBookingError = false,
    String? bookingsError,
    bool clearBookingsError = false,
    Booking? booking,
    bool clearBooking = false,
  }) => ShuttleState(
    routes: routes ?? this.routes,
    trips: trips ?? this.trips,
    selectedRouteId: clearSelectedRoute
        ? null
        : selectedRouteId ?? this.selectedRouteId,
    selectedDate: selectedDate ?? this.selectedDate,
    selectionHistory: selectionHistory ?? this.selectionHistory,
    isLoading: isLoading ?? this.isLoading,
    isSubmitting: isSubmitting ?? this.isSubmitting,
    bookings: bookings ?? this.bookings,
    bookingTrips: bookingTrips ?? this.bookingTrips,
    isLoadingBookings: isLoadingBookings ?? this.isLoadingBookings,
    bookingsPhone: clearBookingsPhone
        ? null
        : bookingsPhone ?? this.bookingsPhone,
    error: clearError ? null : error ?? this.error,
    bookingError: clearBookingError ? null : bookingError ?? this.bookingError,
    bookingsError: clearBookingsError
        ? null
        : bookingsError ?? this.bookingsError,
    booking: clearBooking ? null : booking ?? this.booking,
  );
}

class ShuttleBloc extends Bloc<ShuttleEvent, ShuttleState> {
  ShuttleBloc({
    required this.getRoutes,
    required this.getTrips,
    required this.createBooking,
    required this.getBookings,
    required this.getTrip,
    required this.cancelBooking,
    required this.loadSelection,
    required this.saveSelection,
    required this.progress,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       super(
         ShuttleState.initial(
           today: IndianStandardTime.today((clock ?? DateTime.now)()),
         ),
       ) {
    on<DashboardStarted>(_onDashboardStarted);
    on<DeepLinkOpened>(_onDeepLinkOpened);
    on<RouteSelected>(_onRouteSelected);
    on<DateSelected>(_onDateSelected);
    on<TripsRefreshed>(_onTripsRefreshed);
    on<SelectionBackPressed>(_onSelectionBackPressed);
    on<BookingFormOpened>(_onBookingFormOpened);
    on<BookingSubmitted>(_onBookingSubmitted);
    on<BookingsRequested>(_onBookingsRequested);
    on<BookingCancellationRequested>(_onBookingCancellationRequested);
  }

  final GetRoutes getRoutes;
  final GetTrips getTrips;
  final CreateBooking createBooking;
  final GetBookings getBookings;
  final GetTrip getTrip;
  final CancelBooking cancelBooking;
  final LoadSelection loadSelection;
  final SaveSelection saveSelection;
  final ShuttleProgress progress;
  final DateTime Function() _clock;
  int _selectionRequestId = 0;
  bool _bookingSubmissionInFlight = false;
  int _bookingsRequestId = 0;
  final Set<String> _cancellationsInFlight = {};
  Future<void> _selectionSaveQueue = Future<void>.value();

  Future<void> _onDashboardStarted(
    DashboardStarted event,
    Emitter<ShuttleState> emit,
  ) async {
    final requestId = ++_selectionRequestId;
    progress.start();
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final routes = await getRoutes();
      final saved = await loadSelection();
      if (routes.isEmpty) {
        throw StateError('No shuttle routes are available.');
      }
      final linkedRoute = event.routeCode == null
          ? null
          : _routeForCode(routes, event.routeCode!);
      if (event.routeCode != null && linkedRoute == null) {
        throw StateError('Unknown shuttle route code: ${event.routeCode}');
      }
      final routeId =
          linkedRoute?.id ??
          (routes.any((route) => route.id == saved?.routeId)
              ? saved!.routeId
              : routes.first.id);
      final today = IndianStandardTime.today(_clock());
      final latestDate = today.add(const Duration(days: 6));
      final savedDate = saved == null ? null : _dateOnly(saved.date);
      final selectedDate = event.date != null
          ? _dateOnly(event.date!)
          : savedDate != null &&
                !savedDate.isBefore(today) &&
                !savedDate.isAfter(latestDate)
          ? savedDate
          : today;
      await _queueSelectionSave(
        SavedSelection(routeId: routeId, date: selectedDate),
        requestId,
      );
      if (requestId != _selectionRequestId) return;
      final trips = await getTrips(routeId: routeId, date: selectedDate);
      if (requestId != _selectionRequestId) return;
      emit(
        state.copyWith(
          routes: routes,
          trips: trips,
          selectedRouteId: routeId,
          selectedDate: selectedDate,
          selectionHistory: const [],
          isLoading: false,
          clearError: true,
        ),
      );
    } catch (error) {
      if (requestId == _selectionRequestId) {
        emit(state.copyWith(isLoading: false, error: error.toString()));
      }
    } finally {
      progress.finish();
    }
  }

  Future<void> _onDeepLinkOpened(
    DeepLinkOpened event,
    Emitter<ShuttleState> emit,
  ) async {
    if (state.routes.isEmpty) {
      await _onDashboardStarted(
        DashboardStarted(routeCode: event.routeCode, date: event.date),
        emit,
      );
      return;
    }

    final route = _routeForCode(state.routes, event.routeCode);
    if (route == null) {
      emit(
        state.copyWith(error: 'Unknown shuttle route code: ${event.routeCode}'),
      );
      return;
    }
    await _loadTrips(
      route.id,
      _dateOnly(event.date ?? state.selectedDate),
      emit,
    );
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

  Future<void> _onSelectionBackPressed(
    SelectionBackPressed event,
    Emitter<ShuttleState> emit,
  ) async {
    if (state.selectionHistory.isEmpty) return;
    final history = state.selectionHistory;
    final previous = history.last;
    emit(
      state.copyWith(selectionHistory: history.sublist(0, history.length - 1)),
    );
    await _loadTrips(
      previous.routeId,
      previous.date,
      emit,
      recordHistory: false,
    );
  }

  Future<void> _loadTrips(
    String? routeId,
    DateTime date,
    Emitter<ShuttleState> emit, {
    bool recordHistory = true,
  }) async {
    if (routeId == null) return;
    final requestId = ++_selectionRequestId;
    final history = [...state.selectionHistory];
    if (recordHistory &&
        state.selectedRouteId != null &&
        (state.selectedRouteId != routeId ||
            !_sameDay(state.selectedDate, date))) {
      history.add(
        SavedSelection(
          routeId: state.selectedRouteId!,
          date: state.selectedDate,
        ),
      );
    }
    progress.start();
    emit(
      state.copyWith(
        selectedRouteId: routeId,
        selectedDate: date,
        selectionHistory: history,
        isLoading: true,
        clearError: true,
      ),
    );
    try {
      await _queueSelectionSave(
        SavedSelection(routeId: routeId, date: date),
        requestId,
      );
      if (requestId != _selectionRequestId) return;
      final trips = await getTrips(routeId: routeId, date: date);
      if (requestId == _selectionRequestId &&
          _isCurrentSelection(routeId, date)) {
        emit(state.copyWith(trips: trips, isLoading: false, clearError: true));
      }
    } catch (error) {
      if (requestId == _selectionRequestId &&
          _isCurrentSelection(routeId, date)) {
        emit(state.copyWith(isLoading: false, error: error.toString()));
      }
    } finally {
      progress.finish();
    }
  }

  Future<void> _queueSelectionSave(SavedSelection selection, int requestId) {
    final queuedWrite = _selectionSaveQueue.then((_) async {
      if (requestId == _selectionRequestId) {
        await saveSelection(selection);
      }
    });
    _selectionSaveQueue = queuedWrite.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {},
    );
    return queuedWrite;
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
    if (_bookingSubmissionInFlight || state.isSubmitting) return;
    _bookingSubmissionInFlight = true;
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
      emit(state.copyWith(isSubmitting: false, bookingError: error.toString()));
    } finally {
      _bookingSubmissionInFlight = false;
      progress.finish();
    }
  }

  Future<void> _onBookingsRequested(
    BookingsRequested event,
    Emitter<ShuttleState> emit,
  ) async {
    final phone = event.phone.trim();
    if (phone.isEmpty) return;

    final requestId = ++_bookingsRequestId;
    progress.start();
    emit(
      state.copyWith(
        bookings: const [],
        bookingTrips: const {},
        isLoadingBookings: true,
        bookingsPhone: phone,
        clearBookingsError: true,
      ),
    );
    try {
      final bookings = await getBookings(phone);
      final trips = await Future.wait(
        bookings.map((booking) => getTrip(booking.tripId)),
      );
      if (requestId != _bookingsRequestId) return;
      emit(
        state.copyWith(
          bookings: bookings,
          bookingTrips: {for (final trip in trips) trip.id: trip},
          isLoadingBookings: false,
          clearBookingsError: true,
        ),
      );
    } catch (error) {
      if (requestId == _bookingsRequestId) {
        emit(
          state.copyWith(
            isLoadingBookings: false,
            bookingsError: error.toString(),
          ),
        );
      }
    } finally {
      progress.finish();
    }
  }

  Future<void> _onBookingCancellationRequested(
    BookingCancellationRequested event,
    Emitter<ShuttleState> emit,
  ) async {
    if (_cancellationsInFlight.contains(event.bookingId)) return;
    Booking? previousBooking;
    for (final booking in state.bookings) {
      if (booking.id == event.bookingId) {
        previousBooking = booking;
        break;
      }
    }
    if (previousBooking == null ||
        previousBooking.status != BookingStatus.active) {
      return;
    }
    final trip = state.bookingTrips[previousBooking.tripId];
    if (trip == null) {
      emit(
        state.copyWith(bookingsError: 'The booked trip could not be found.'),
      );
      return;
    }
    if (trip.isDepartedAt(_clock())) {
      emit(
        state.copyWith(
          bookingsError:
              'This trip has already departed and cannot be cancelled.',
        ),
      );
      return;
    }

    _cancellationsInFlight.add(event.bookingId);
    progress.start();
    final optimisticBooking = previousBooking.copyWith(
      status: BookingStatus.cancelled,
    );
    emit(
      state.copyWith(
        bookings: [
          for (final booking in state.bookings)
            booking.id == event.bookingId ? optimisticBooking : booking,
        ],
        clearBookingsError: true,
      ),
    );
    try {
      final cancelledBooking = await cancelBooking(event.bookingId);
      emit(
        state.copyWith(
          bookings: [
            for (final booking in state.bookings)
              booking.id == event.bookingId ? cancelledBooking : booking,
          ],
          clearBookingsError: true,
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          bookings: [
            for (final booking in state.bookings)
              booking.id == event.bookingId ? previousBooking : booking,
          ],
          bookingsError: error.toString(),
        ),
      );
    } finally {
      _cancellationsInFlight.remove(event.bookingId);
      progress.finish();
    }
  }

  bool _isCurrentSelection(String routeId, DateTime date) =>
      state.selectedRouteId == routeId && _sameDay(state.selectedDate, date);

  static bool _sameDay(DateTime first, DateTime second) =>
      first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;

  static ShuttleRoute? _routeForCode(
    List<ShuttleRoute> routes,
    String routeCode,
  ) {
    for (final route in routes) {
      if (route.deepLinkCode.toUpperCase() == routeCode.toUpperCase()) {
        return route;
      }
    }
    return null;
  }
}

DateTime _dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);
