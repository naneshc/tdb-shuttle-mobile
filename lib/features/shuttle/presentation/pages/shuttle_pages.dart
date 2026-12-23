import 'dart:math';

import 'package:flutter/semantics.dart' show SemanticsService;
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/time/indian_standard_time.dart';
import '../../../../gen_l10n/app_localizations.dart';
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
    required this.onLanguageChanged,
  });

  final DateTime Function() clock;
  final String? deepLinkRouteCode;
  final DateTime? deepLinkDate;
  final ValueChanged<String> onLanguageChanged;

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
  Widget build(BuildContext context) => BlocConsumer<ShuttleBloc, ShuttleState>(
    listenWhen: (previous, current) =>
        previous.selectedRouteId != current.selectedRouteId ||
        !_sameDay(previous.selectedDate, current.selectedDate),
    listener: (context, state) {
      final route = _routeFor(state.routes, state.selectedRouteId ?? '');
      if (route == null) return;
      final nextLocation = _tripsLocation(
        route.deepLinkCode,
        state.selectedDate,
      );
      final currentLocation = GoRouter.of(context)
          .routeInformationProvider
          .value
          .uri
          .toString();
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
          title: Text(AppLocalizations.of(context)!.pilgrimShuttle),
          centerTitle: false,
          actions: [
            _LanguageMenu(onSelected: widget.onLanguageChanged),
            IconButton(
              key: const ValueKey('my-bookings'),
              tooltip: AppLocalizations.of(context)!.myBookings,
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
        Text(
          AppLocalizations.of(context)!.chooseRoute,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        _RouteSelector(
          routes: state.routes,
          selectedRouteId: state.selectedRouteId,
        ),
        const SizedBox(height: 24),
        Text(
          AppLocalizations.of(context)!.departureDate,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        _DateSelector(selectedDate: state.selectedDate, clock: widget.clock),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: Text(
                AppLocalizations.of(context)!.availableTrips,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            if (!state.isLoading && state.trips.isNotEmpty)
              Text(
                AppLocalizations.of(context)!
                    .departuresCount(state.trips.length),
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
          _EmptyPanel(message: AppLocalizations.of(context)!.noDepartures),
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
    required this.onLanguageChanged,
  });

  final String tripId;
  final DateTime Function() clock;
  final ValueChanged<String> onLanguageChanged;

  @override
  State<BookingPage> createState() => _BookingPageState();
}

class BookingsPage extends StatefulWidget {
  const BookingsPage({
    super.key,
    this.clock = DateTime.now,
    required this.onLanguageChanged,
  });

  final DateTime Function() clock;
  final ValueChanged<String> onLanguageChanged;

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
  Widget build(BuildContext context) => BlocBuilder<ShuttleBloc, ShuttleState>(
    builder: (context, state) {
      final l10n = AppLocalizations.of(context)!;
      return Scaffold(
        appBar: AppBar(
          title: Text(l10n.myBookings),
          actions: [_LanguageMenu(onSelected: widget.onLanguageChanged)],
          leading: IconButton(
            tooltip: l10n.backToTrips,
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
              l10n.findBookings,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(l10n.bookingPhoneHelp),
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
                    decoration: InputDecoration(
                      labelText: l10n.mobileNumber,
                      prefixIcon: Icon(Icons.phone_outlined),
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      final phone = value?.replaceAll(RegExp(r'\s'), '') ?? '';
                      return RegExp(r'^\+?[0-9]{10,13}$').hasMatch(phone)
                          ? null
                          : l10n.enterValidMobile;
                    },
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    key: const ValueKey('find-bookings'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(64, 48),
                    ),
                    onPressed: state.isLoadingBookings ? null : _findBookings,
                    child: state.isLoadingBookings
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(l10n.findBookingsButton),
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
            if (state.bookingsPhone != null && !state.isLoadingBookings) ...[
              const SizedBox(height: 24),
              if (state.bookings.isEmpty && state.bookingsError == null)
                _EmptyPanel(message: l10n.noBookings)
              else if (state.bookings.isNotEmpty) ...[
                Text(
                  l10n.yourBookings,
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
                      onCancel: () => _confirmCancellation(context, booking),
                    ),
                  ),
              ],
            ],
          ],
        ),
      );
    },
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
        title: Text(AppLocalizations.of(context)!.cancelBookingTitle),
        content: Text(AppLocalizations.of(context)!.cancelBookingMessage),
        actions: [
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(64, 48)),
            onPressed: () => Navigator.pop(context, false),
            child: Text(AppLocalizations.of(context)!.keepBooking),
          ),
          FilledButton(
            key: const ValueKey('confirm-cancellation'),
            style: FilledButton.styleFrom(minimumSize: const Size(64, 48)),
            onPressed: () => Navigator.pop(context, true),
            child: Text(AppLocalizations.of(context)!.cancelBooking),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      context.read<ShuttleBloc>().add(BookingCancellationRequested(booking.id));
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
    final l10n = AppLocalizations.of(context)!;
    final departed = trip != null && trip!.isDepartedAt(clock());
    final canCancel =
        booking.status == BookingStatus.active && !departed && trip != null;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                Text(
                  route == null
                      ? l10n.routeUnavailable
                      : _localizedRouteName(route!, l10n),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                _StatusBadge(
                  key: ValueKey('booking-status-${booking.id}'),
                  label: booking.status == BookingStatus.cancelled
                      ? l10n.statusCancelled
                      : l10n.statusActive,
                  unavailable: booking.status == BookingStatus.cancelled,
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (trip != null) ...[
              Text(
                '${_displayDate(trip!.departureAt, context)} · '
                '${_time(trip!.departureAt, context)}',
              ),
              const SizedBox(height: 4),
            ],
            Text(
              l10n.bookingSeatsAndName(booking.seats, booking.passengerName),
            ),
            const SizedBox(height: 4),
            Text(
              l10n.bookingReference(booking.id),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (departed && booking.status == BookingStatus.active) ...[
              const SizedBox(height: 10),
              Text(
                l10n.departedCancellationReason,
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
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(64, 48),
                  ),
                  child: Text(l10n.cancelBooking),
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
  final _confirmationFocusNode = FocusNode(debugLabel: 'booking-confirmation');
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
    _confirmationFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<ShuttleBloc, ShuttleState>(
    listenWhen: (previous, current) =>
        previous.booking != current.booking ||
        previous.bookingError != current.bookingError,
    listener: (context, state) {
      final l10n = AppLocalizations.of(context)!;
      if (state.booking != null) {
        SemanticsService.sendAnnouncement(
          View.of(context),
          l10n.bookingSuccessAnnouncement(state.booking!.id),
          Directionality.of(context),
        );
        _confirmationFocusNode.requestFocus();
      } else if (state.bookingError != null) {
        SemanticsService.sendAnnouncement(
          View.of(context),
          l10n.bookingFailureAnnouncement(state.bookingError!),
          Directionality.of(context),
        );
      }
    },
    builder: (context, state) {
      final l10n = AppLocalizations.of(context)!;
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
          title: Text(l10n.passengerDetails),
          actions: [_LanguageMenu(onSelected: widget.onLanguageChanged)],
          leading: IconButton(
            tooltip: l10n.backToTrips,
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
                  : Center(child: _EmptyPanel(message: l10n.tripUnavailable)))
            : ListView(
                key: const ValueKey('booking-form-scroll'),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                children: [
                  _SelectedTripCard(trip: trip, route: route),
                  const SizedBox(height: 24),
                  if (state.booking case final booking?
                      when booking.tripId == widget.tripId)
                    Focus(
                      focusNode: _confirmationFocusNode,
                      child: _BookingConfirmation(booking: booking),
                    )
                  else ...[
                    Text(
                      l10n.whoTravelling,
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
                            decoration: InputDecoration(
                              labelText: l10n.passengerName,
                              prefixIcon: Icon(Icons.person_outline),
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                ? l10n.enterPassengerName
                                : null,
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            key: const ValueKey('phone-number'),
                            controller: _phoneController,
                            keyboardType: TextInputType.phone,
                            decoration: InputDecoration(
                              labelText: l10n.mobileNumber,
                              prefixIcon: Icon(Icons.phone_outlined),
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) {
                              final phone =
                                  value?.replaceAll(RegExp(r'\s'), '') ?? '';
                              return RegExp(r'^\+?[0-9]{10,13}$')
                                      .hasMatch(phone)
                                  ? null
                                  : l10n.enterValidMobile;
                            },
                          ),
                          const SizedBox(height: 22),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  l10n.numberOfSeats,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium,
                                ),
                              ),
                              IconButton(
                                key: const ValueKey('remove-seat'),
                                tooltip: l10n.removeOneSeat,
                                onPressed:
                                    !state.isSubmitting && selectedSeats > 1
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
                                tooltip: l10n.addOneSeat,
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
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(64, 48),
                            ),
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
                                        ? l10n.departed
                                        : trip.isFull
                                        ? l10n.soldOut
                                        : l10n.confirmBookingFare(
                                            trip.fareRupees * selectedSeats,
                                          ),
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
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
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
                  l10n.welcomeTitle,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.welcomeBody,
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
}

class _RouteSelector extends StatelessWidget {
  const _RouteSelector({required this.routes, required this.selectedRouteId});

  final List<ShuttleRoute> routes;
  final String? selectedRouteId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final route in routes)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Semantics(
                container: true,
                button: true,
                selected: route.id == selectedRouteId,
                label: l10n.routeSemanticLabel(
                  _localizedRouteName(route, l10n),
                ),
                onTap: () =>
                    context.read<ShuttleBloc>().add(RouteSelected(route.id)),
                child: ExcludeSemantics(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    child: ChoiceChip(
                      key: ValueKey('route-${route.deepLinkCode}'),
                      materialTapTargetSize: MaterialTapTargetSize.padded,
                      label: Text(_localizedRouteName(route, l10n)),
                      selected: route.id == selectedRouteId,
                      onSelected: (_) => context.read<ShuttleBloc>().add(
                        RouteSelected(route.id),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DateSelector extends StatelessWidget {
  const _DateSelector({required this.selectedDate, required this.clock});

  final DateTime selectedDate;
  final DateTime Function() clock;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final localeName = Localizations.localeOf(context).toLanguageTag();
    final today = IndianStandardTime.today(clock());
    final dateSelectorHeight = max(
      72.0,
      MediaQuery.textScalerOf(context).scale(18) * 2 + 24,
    );
    return SizedBox(
      height: dateSelectorHeight,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: 7,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final date = DateTime(today.year, today.month, today.day + index);
          final isSelected = _sameDay(date, selectedDate);
          final formattedDate = DateFormat.yMMMd(localeName).format(date);
          return Semantics(
            container: true,
            button: true,
            selected: isSelected,
            label: l10n.dateSemanticLabel(formattedDate),
            onTap: () => context.read<ShuttleBloc>().add(DateSelected(date)),
            child: ExcludeSemantics(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                child: ChoiceChip(
                  key: ValueKey('date-${date.year}-${date.month}-${date.day}'),
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  label: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(DateFormat.E(localeName).format(date)),
                      Text(DateFormat.MMMd(localeName).format(date)),
                    ],
                  ),
                  selected: isSelected,
                  onSelected: (_) =>
                      context.read<ShuttleBloc>().add(DateSelected(date)),
                ),
              ),
            ),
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
    final l10n = AppLocalizations.of(context)!;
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
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                Text(
                  _time(trip.departureAt, context),
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                _StatusBadge(
                  label: departed
                      ? l10n.departed
                      : soldOut
                      ? l10n.full
                      : l10n.seatsAvailable,
                  unavailable: disabled,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              route == null
                  ? l10n.routeFallback
                  : _localizedRouteName(route!, l10n),
            ),
            const SizedBox(height: 3),
            Text(
              l10n.tripAvailability(
                route?.durationMinutes ?? 0,
                trip.availableSeats,
                trip.seatCapacity,
              ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                Text(
                  l10n.farePerSeat(trip.fareRupees),
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                Semantics(
                  container: true,
                  button: true,
                  enabled: !disabled,
                  label: l10n.bookTripSemanticLabel(
                    departed
                        ? l10n.departed
                        : soldOut
                        ? l10n.soldOut
                        : l10n.bookSeats,
                    route == null
                        ? l10n.routeFallback
                        : _localizedRouteName(route!, l10n),
                    _time(trip.departureAt, context),
                  ),
                  onTap: disabled ? null : () => context.go('/book/${trip.id}'),
                  child: ExcludeSemantics(
                    child: FilledButton.tonal(
                      key: ValueKey('book-${trip.id}'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(64, 48),
                      ),
                      onPressed: disabled
                          ? null
                          : () => context.go('/book/${trip.id}'),
                      child: Text(
                        departed
                            ? l10n.departed
                            : soldOut
                            ? l10n.soldOut
                            : l10n.bookSeats,
                      ),
                    ),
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
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _localizedRouteName(route, l10n),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              '${_time(trip.departureAt, context)} · '
              '${_displayDate(trip.departureAt, context)}',
            ),
            const SizedBox(height: 4),
            Text(l10n.seatsAndFare(trip.availableSeats, trip.fareRupees)),
          ],
        ),
      ),
    );
  }
}

class _BookingConfirmation extends StatelessWidget {
  const _BookingConfirmation({required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Semantics(
      container: true,
      child: Card(
        color: Theme.of(context).colorScheme.primaryContainer,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.check_circle, size: 38),
              const SizedBox(height: 12),
              Semantics(
                header: true,
                child: Text(
                  l10n.bookingConfirmed,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              const SizedBox(height: 8),
              Text(l10n.bookingReferenceShort(booking.id)),
              Text(
                l10n.bookingSeatsAndName(booking.seats, booking.passengerName),
              ),
              const SizedBox(height: 20),
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(64, 48)),
                onPressed: () => context.go('/'),
                child: Text(l10n.backToTrips),
              ),
            ],
          ),
        ),
      ),
    );
  }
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
              style: TextButton.styleFrom(minimumSize: const Size(64, 48)),
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: Text(AppLocalizations.of(context)!.tryAgain),
            ),
          ],
        ],
      ),
    ),
  );
}

class _LanguageMenu extends StatelessWidget {
  const _LanguageMenu({required this.onSelected});

  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return PopupMenuButton<String>(
      tooltip: l10n.language,
      initialValue: Localizations.localeOf(context).languageCode,
      onSelected: onSelected,
      itemBuilder: (context) => [
        PopupMenuItem(value: 'en', child: Text(l10n.english)),
        PopupMenuItem(value: 'ml', child: Text(l10n.malayalam)),
      ],
      icon: const Icon(Icons.language),
    );
  }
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
    'date':
        '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}',
  },
).toString();

String _time(DateTime date, BuildContext context) {
  final india = IndianStandardTime.fromInstant(date);
  final localeName = Localizations.localeOf(context).toLanguageTag();
  return AppLocalizations.of(context)!
      .timeInIst(DateFormat.jm(localeName).format(india));
}

String _displayDate(DateTime date, BuildContext context) {
  final india = IndianStandardTime.fromInstant(date);
  final localeName = Localizations.localeOf(context).toLanguageTag();
  return DateFormat.yMMMd(localeName).format(india);
}

String _localizedRouteName(ShuttleRoute route, AppLocalizations l10n) =>
    switch (route.id) {
      'nilakkal-pamba' => l10n.routeNilakkalPamba,
      'pamba-sannidhanam' => l10n.routePambaSannidhanam,
      'sannidhanam-pamba' => l10n.routeSannidhanamPamba,
      _ => route.name,
    };

bool _sameDay(DateTime first, DateTime second) =>
    first.year == second.year &&
    first.month == second.month &&
    first.day == second.day;
