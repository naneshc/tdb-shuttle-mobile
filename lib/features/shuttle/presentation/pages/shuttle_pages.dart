import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/time/indian_standard_time.dart';
import '../../domain/entities/booking.dart';
import '../../domain/entities/shuttle_route.dart';
import '../../domain/entities/shuttle_trip.dart';
import '../bloc/shuttle_bloc.dart';

class TripListPage extends StatefulWidget {
  const TripListPage({
    super.key,
    this.clock = DateTime.now,
    this.deepLinkRouteCode,
    this.deepLinkDate,
  });

  final DateTime Function() clock;
  final String? deepLinkRouteCode;
  final DateTime? deepLinkDate;

  @override
  State<TripListPage> createState() => _TripListPageState();
}

class _TripListPageState extends State<TripListPage> {
  @override
  void initState() {
    super.initState();
    _applyIncomingLink();
  }

  @override
  void didUpdateWidget(covariant TripListPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.deepLinkRouteCode != widget.deepLinkRouteCode ||
        oldWidget.deepLinkDate != widget.deepLinkDate) {
      _applyIncomingLink();
    }
  }

  void _applyIncomingLink() {
    final bloc = context.read<ShuttleBloc>();
    if (bloc.state.routes.isEmpty) return;

    final route = widget.deepLinkRouteCode == null
        ? _routeFor(bloc.state.routes, bloc.state.selectedRouteId ?? '')
        : _routeForCode(bloc.state.routes, widget.deepLinkRouteCode!);
    if (route == null) return;

    final date = widget.deepLinkDate ?? bloc.state.selectedDate;
    if (route.id == bloc.state.selectedRouteId &&
        _sameDay(date, bloc.state.selectedDate)) {
      return;
    }
    bloc.add(DeepLinkOpened(routeCode: route.deepLinkCode, date: date));
  }

  @override
  Widget build(BuildContext context) =>
      BlocConsumer<ShuttleBloc, ShuttleState>(
        listenWhen: (previous, current) =>
            previous.selectedRouteId != current.selectedRouteId ||
            !_sameDay(previous.selectedDate, current.selectedDate),
        listener: (context, state) {
          final route = _routeFor(state.routes, state.selectedRouteId ?? '');
          if (route == null) return;
          final nextLocation = _tripsLocation(route.deepLinkCode, state.selectedDate);
          final currentLocation =
              GoRouter.of(context).routeInformationProvider.value.uri.toString();
          if (currentLocation != nextLocation) context.go(nextLocation);
        },
        builder: (context, state) => PopScope<void>(
          canPop: state.selectionHistory.isEmpty,
          onPopInvokedWithResult: (didPop, result) {
            if (!didPop && state.selectionHistory.isNotEmpty) {
              context.read<ShuttleBloc>().add(const SelectionBackPressed());
            }
          },
          child: Scaffold(
            appBar: AppBar(
              title: const Text('Pilgrim shuttle'),
              centerTitle: false,
              actions: [
                IconButton(
                  key: const ValueKey('my-bookings'),
                  tooltip: 'My bookings',
                  onPressed: () => context.push('/bookings'),
                  icon: const Icon(Icons.confirmation_number_outlined),
                ),
              ],
            ),
            body: _buildTripList(context, state),
          ),
        ),
      );

  Widget _buildTripList(BuildContext context, ShuttleState state) {
    if (state.routes.isEmpty && state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return ListView(
      key: const ValueKey('trip-list-scroll'),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      children: [
        const _WelcomeBanner(),
        const SizedBox(height: 24),
        Text('Choose your route', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        _RouteSelector(
          routes: state.routes,
          selectedRouteId: state.selectedRouteId,
        ),
        const SizedBox(height: 24),
        Text('Departure date', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        _DateSelector(selectedDate: state.selectedDate, clock: widget.clock),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: Text(
                'Available trips',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            if (!state.isLoading && state.trips.isNotEmpty)
              Text(
                '${state.trips.length} departures',
                style: Theme.of(context).textTheme.bodySmall,
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (state.error != null) ...[
          _ErrorPanel(
            message: state.error!,
            onRetry: () {
              final bloc = context.read<ShuttleBloc>();
              bloc.add(
                bloc.state.routes.isEmpty
                    ? const DashboardStarted()
                    : const TripsRefreshed(),
              );
            },
          ),
        ] else if (state.isLoading) ...[
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          ),
        ] else if (state.trips.isEmpty) ...[
          const _EmptyPanel(
            message: 'No departures are scheduled for this date.',
          ),
        ] else ...[
          for (final trip in state.trips)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _TripCard(
                key: ValueKey('trip-card-${trip.id}'),
                trip: trip,
                route: _routeFor(state.routes, trip.routeId),
                clock: widget.clock,
              ),
            ),
        ],
      ],
    );
  }
}

class BookingPage extends StatefulWidget {
  const BookingPage({
    super.key,
    required this.tripId,
    this.clock = DateTime.now,
  });

  final String tripId;
  final DateTime Function() clock;

  @override
  State<BookingPage> createState() => _BookingPageState();
}

class BookingsPage extends StatefulWidget {
  const BookingsPage({super.key, this.clock = DateTime.now});

  final DateTime Function() clock;

  @override
  State<BookingsPage> createState() => _BookingsPageState();
}

class _BookingsPageState extends State<BookingsPage> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<ShuttleBloc, ShuttleState>(
        builder: (context, state) => Scaffold(
          appBar: AppBar(
            title: const Text('My bookings'),
            leading: IconButton(
              tooltip: 'Back to trips',
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/');
                }
              },
              icon: const Icon(Icons.arrow_back),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              Text(
                'Find your bookings',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              const Text('Enter the mobile number used when booking.'),
              const SizedBox(height: 16),
              Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      key: const ValueKey('bookings-phone-number'),
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Mobile number',
                        prefixIcon: Icon(Icons.phone_outlined),
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        final phone =
                            value?.replaceAll(RegExp(r'\s'), '') ?? '';
                        return RegExp(r'^\+?[0-9]{10,13}$').hasMatch(phone)
                            ? null
                            : 'Enter a valid mobile number';
                      },
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      key: const ValueKey('find-bookings'),
                      onPressed: state.isLoadingBookings
                          ? null
                          : _findBookings,
                      child: state.isLoadingBookings
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Find bookings'),
                    ),
                  ],
                ),
              ),
              if (state.bookingsError != null) ...[
                const SizedBox(height: 16),
                _ErrorPanel(
                  message: state.bookingsError!,
                  onRetry: state.bookingsPhone == null
                      ? null
                      : () => context.read<ShuttleBloc>().add(
                          BookingsRequested(state.bookingsPhone!),
                        ),
                ),
              ],
              if (state.bookingsPhone != null &&
                  !state.isLoadingBookings) ...[
                const SizedBox(height: 24),
                if (state.bookings.isEmpty && state.bookingsError == null)
                  const _EmptyPanel(
                    message: 'No bookings were found for this mobile number.',
                  )
                else if (state.bookings.isNotEmpty) ...[
                  Text(
                    'Your bookings',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  for (final booking in state.bookings)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _BookingCard(
                        booking: booking,
                        trip: state.bookingTrips[booking.tripId],
                        route: _routeFor(
                          state.routes,
                          state.bookingTrips[booking.tripId]?.routeId ?? '',
                        ),
                        clock: widget.clock,
                        onCancel: () => _confirmCancellation(
                          context,
                          booking,
                        ),
                      ),
                    ),
                ],
              ],
            ],
          ),
        ),
      );

  void _findBookings() {
    if (!_formKey.currentState!.validate()) return;
    context.read<ShuttleBloc>().add(
      BookingsRequested(_phoneController.text.replaceAll(RegExp(r'\s'), '')),
    );
  }

  Future<void> _confirmCancellation(
    BuildContext context,
    Booking booking,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel this booking?'),
        content: const Text(
          'Your seats will be released if the cancellation succeeds.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep booking'),
          ),
          FilledButton(
            key: const ValueKey('confirm-cancellation'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cancel booking'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      context.read<ShuttleBloc>().add(
        BookingCancellationRequested(booking.id),
      );
    }
  }
}

class _BookingCard extends StatelessWidget {
  const _BookingCard({
    required this.booking,
    required this.trip,
    required this.route,
    required this.clock,
    required this.onCancel,
  });

  final Booking booking;
  final ShuttleTrip? trip;
  final ShuttleRoute? route;
  final DateTime Function() clock;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final departed = trip != null && trip!.isDepartedAt(clock());
    final canCancel =
        booking.status == BookingStatus.active && !departed && trip != null;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    route?.name ?? 'Route unavailable',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                _StatusBadge(
                  key: ValueKey('booking-status-${booking.id}'),
                  label: booking.status == BookingStatus.cancelled
                      ? 'Cancelled'
                      : 'Active',
                  unavailable: booking.status == BookingStatus.cancelled,
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (trip != null) ...[
              Text(
                '${_weekday(trip!.departureAt)}, '
                '${_displayDate(trip!.departureAt)} · '
                '${_time(trip!.departureAt)}',
              ),
              const SizedBox(height: 4),
            ],
            Text('${booking.seats} seat(s) · ${booking.passengerName}'),
            const SizedBox(height: 4),
            Text(
              'Booking reference: ${booking.id}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (departed && booking.status == BookingStatus.active) ...[
              const SizedBox(height: 10),
              const Text(
                'This trip has already departed and cannot be cancelled.',
                key: ValueKey('departed-cancellation-reason'),
              ),
            ],
            if (canCancel) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton(
                  key: ValueKey('cancel-${booking.id}'),
                  onPressed: onCancel,
                  child: const Text('Cancel booking'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BookingPageState extends State<BookingPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  String _idempotencyKey = _newIdempotencyKey();
  int _seats = 1;

  @override
  void initState() {
    super.initState();
    context.read<ShuttleBloc>().add(const BookingFormOpened());
  }

  @override
  void didUpdateWidget(covariant BookingPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tripId != widget.tripId) {
      _seats = 1;
      _idempotencyKey = _newIdempotencyKey();
      context.read<ShuttleBloc>().add(const BookingFormOpened());
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<ShuttleBloc, ShuttleState>(
    builder: (context, state) {
      ShuttleTrip? trip;
      for (final candidate in state.trips) {
        if (candidate.id == widget.tripId) {
          trip = candidate;
          break;
        }
      }
      final route = trip == null ? null : _routeFor(state.routes, trip.routeId);
      final departed = trip != null && trip.isDepartedAt(widget.clock());
      final selectedSeats = trip == null || trip.availableSeats <= 0
          ? 1
          : _seats.clamp(1, trip.availableSeats);

      return Scaffold(
        appBar: AppBar(
          title: const Text('Passenger details'),
          leading: IconButton(
            tooltip: 'Back to trips',
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/');
              }
            },
            icon: const Icon(Icons.arrow_back),
          ),
        ),
        body: trip == null || route == null
            ? (state.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : const Center(
                      child: _EmptyPanel(
                        message: 'This trip is no longer available.',
                      ),
                    ))
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                children: [
                  _SelectedTripCard(trip: trip, route: route),
                  const SizedBox(height: 24),
                  if (state.booking case final booking?
                      when booking.tripId == widget.tripId)
                    _BookingConfirmation(booking: booking)
                  else ...[
                    Text(
                      'Who is travelling?',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 16),
                    if (state.bookingError != null) ...[
                      _ErrorPanel(message: state.bookingError!),
                      const SizedBox(height: 16),
                    ],
                    Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextFormField(
                            key: const ValueKey('passenger-name'),
                            controller: _nameController,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                              labelText: 'Passenger name',
                              prefixIcon: Icon(Icons.person_outline),
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                ? 'Enter the passenger name'
                                : null,
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            key: const ValueKey('phone-number'),
                            controller: _phoneController,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(
                              labelText: 'Mobile number',
                              prefixIcon: Icon(Icons.phone_outlined),
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) {
                              final phone =
                                  value?.replaceAll(RegExp(r'\s'), '') ?? '';
                              return RegExp(r'^\+?[0-9]{10,13}$')
                                      .hasMatch(phone)
                                  ? null
                                  : 'Enter a valid mobile number';
                            },
                          ),
                          const SizedBox(height: 22),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Number of seats',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium,
                                ),
                              ),
                              IconButton(
                                key: const ValueKey('remove-seat'),
                                tooltip: 'Remove one seat',
                                onPressed: !state.isSubmitting && selectedSeats > 1
                                    ? () => setState(
                                        () => _seats = selectedSeats - 1,
                                      )
                                    : null,
                                icon: const Icon(Icons.remove_circle_outline),
                              ),
                              Text(
                                '$selectedSeats',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              IconButton(
                                key: const ValueKey('add-seat'),
                                tooltip: 'Add one seat',
                                onPressed:
                                    !state.isSubmitting &&
                                        selectedSeats < trip.availableSeats
                                    ? () => setState(
                                        () => _seats = selectedSeats + 1,
                                      )
                                    : null,
                                icon: const Icon(Icons.add_circle_outline),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          FilledButton(
                            key: const ValueKey('confirm-booking'),
                            onPressed:
                                state.isSubmitting || trip.isFull || departed
                                ? null
                                : () => _submit(context, trip!, selectedSeats),
                            child: state.isSubmitting
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    departed
                                        ? 'Departed'
                                        : trip.isFull
                                        ? 'Sold out'
                                        : 'Confirm booking · ₹${trip.fareRupees * selectedSeats}',
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
      );
    },
  );

  void _submit(BuildContext context, ShuttleTrip trip, int seats) {
    if (!_formKey.currentState!.validate()) return;
    context.read<ShuttleBloc>().add(
      BookingSubmitted(
        BookingRequest(
          tripId: trip.id,
          passengerName: _nameController.text,
          phone: _phoneController.text,
          seats: seats,
          idempotencyKey: _idempotencyKey,
        ),
      ),
    );
  }
}

String _newIdempotencyKey() {
  final random = Random.secure();
  return List.generate(
    16,
    (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}

class _WelcomeBanner extends StatelessWidget {
  const _WelcomeBanner();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      color: const Color(0xFF145C49),
      borderRadius: BorderRadius.circular(22),
    ),
    child: Row(
      children: [
        const Icon(Icons.temple_hindu, color: Color(0xFFFFD37A), size: 38),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Your pilgrimage, made easier',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Book a seat on a festival shuttle',
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: Colors.white.withValues(alpha: 0.85)),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _RouteSelector extends StatelessWidget {
  const _RouteSelector({required this.routes, required this.selectedRouteId});

  final List<ShuttleRoute> routes;
  final String? selectedRouteId;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final route in routes)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              key: ValueKey('route-${route.deepLinkCode}'),
              label: Text(route.name),
              selected: route.id == selectedRouteId,
              onSelected: (_) =>
                  context.read<ShuttleBloc>().add(RouteSelected(route.id)),
            ),
          ),
      ],
    ),
  );
}

class _DateSelector extends StatelessWidget {
  const _DateSelector({required this.selectedDate, required this.clock});

  final DateTime selectedDate;
  final DateTime Function() clock;

  @override
  Widget build(BuildContext context) {
    final today = IndianStandardTime.today(clock());
    return SizedBox(
      height: 72,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: 7,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final date = DateTime(today.year, today.month, today.day + index);
          final isSelected = _sameDay(date, selectedDate);
          return ChoiceChip(
            key: ValueKey('date-${date.year}-${date.month}-${date.day}'),
            label: SizedBox(
              width: 52,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_weekday(date)),
                  Text('${date.day} ${_month(date.month)}'),
                ],
              ),
            ),
            selected: isSelected,
            onSelected: (_) =>
                context.read<ShuttleBloc>().add(DateSelected(date)),
          );
        },
      ),
    );
  }
}

class _TripCard extends StatelessWidget {
  const _TripCard({
    super.key,
    required this.trip,
    required this.route,
    required this.clock,
  });

  final ShuttleTrip trip;
  final ShuttleRoute? route;
  final DateTime Function() clock;

  @override
  Widget build(BuildContext context) {
    final departed = trip.isDepartedAt(clock());
    final soldOut = trip.isFull;
    final disabled = departed || soldOut;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  _time(trip.departureAt),
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                _StatusBadge(
                  label: departed
                      ? 'Departed'
                      : soldOut
                      ? 'Full'
                      : 'Seats available',
                  unavailable: disabled,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(route?.name ?? 'Pilgrim route'),
            const SizedBox(height: 3),
            Text(
              '${route?.durationMinutes ?? 0} min · '
              '${trip.availableSeats} of ${trip.seatCapacity} seats left',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Text(
                  '₹${trip.fareRupees} / seat',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const Spacer(),
                FilledButton.tonal(
                  key: ValueKey('book-${trip.id}'),
                  onPressed: disabled
                      ? null
                      : () => context.go('/book/${trip.id}'),
                  child: Text(
                    departed
                        ? 'Departed'
                        : soldOut
                        ? 'Sold out'
                        : 'Book seats',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectedTripCard extends StatelessWidget {
  const _SelectedTripCard({required this.trip, required this.route});

  final ShuttleTrip trip;
  final ShuttleRoute route;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(route.name, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(
            '${_time(trip.departureAt)} · ${_weekday(trip.departureAt)}, '
            '${_displayDate(trip.departureAt)}',
          ),
          const SizedBox(height: 4),
          Text(
            '${trip.availableSeats} seats left · ₹${trip.fareRupees} per seat',
          ),
        ],
      ),
    ),
  );
}

class _BookingConfirmation extends StatelessWidget {
  const _BookingConfirmation({required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context) => Card(
    color: Theme.of(context).colorScheme.primaryContainer,
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.check_circle, size: 38),
          const SizedBox(height: 12),
          Text(
            'Booking confirmed',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text('Reference: ${booking.id}'),
          Text('${booking.passengerName} · ${booking.seats} seat(s)'),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: () => context.go('/'),
            child: const Text('Back to trips'),
          ),
        ],
      ),
    ),
  );
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({
    super.key,
    required this.label,
    required this.unavailable,
  });

  final String label;
  final bool unavailable;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: unavailable ? const Color(0xFFE9E9E5) : const Color(0xFFE1F2E8),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      label,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: unavailable ? Colors.black54 : const Color(0xFF155D3B),
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Card(
    color: Theme.of(context).colorScheme.errorContainer,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(message),
          if (onRetry != null) ...[
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ],
        ],
      ),
    ),
  );
}

class _EmptyPanel extends StatelessWidget {
  const _EmptyPanel({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(message, textAlign: TextAlign.center),
    ),
  );
}

ShuttleRoute? _routeFor(List<ShuttleRoute> routes, String routeId) {
  for (final route in routes) {
    if (route.id == routeId) return route;
  }
  return null;
}

ShuttleRoute? _routeForCode(List<ShuttleRoute> routes, String routeCode) {
  for (final route in routes) {
    if (route.deepLinkCode.toUpperCase() == routeCode.toUpperCase()) {
      return route;
    }
  }
  return null;
}

String _tripsLocation(String routeCode, DateTime date) => Uri(
  path: '/trips',
  queryParameters: {
    'route': routeCode,
    'date': '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}',
  },
).toString();

String _time(DateTime date) {
  final india = IndianStandardTime.fromInstant(date);
  final hour = india.hour % 12 == 0 ? 12 : india.hour % 12;
  final minute = india.minute.toString().padLeft(2, '0');
  return '$hour:$minute ${india.hour < 12 ? 'AM' : 'PM'} IST';
}

String _weekday(DateTime date) {
  const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  return weekdays[IndianStandardTime.fromInstant(date).weekday - 1];
}

String _displayDate(DateTime date) {
  final india = IndianStandardTime.fromInstant(date);
  return '${india.day} ${_month(india.month)}';
}

String _month(int month) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return months[month - 1];
}

bool _sameDay(DateTime first, DateTime second) =>
    first.year == second.year &&
    first.month == second.month &&
    first.day == second.day;
