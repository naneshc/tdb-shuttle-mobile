import 'dart:math';

import 'package:flutter/semantics.dart' show SemanticsService;
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/shuttle_theme.dart';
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
    this.onShareToWhatsApp,
  });

  final DateTime Function() clock;
  final String? deepLinkRouteCode;
  final DateTime? deepLinkDate;
  final ValueChanged<String> onLanguageChanged;
  final Future<void> Function(Uri whatsappUri, String message)?
  onShareToWhatsApp;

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
      final currentLocation = GoRouter.of(
        context,
      ).routeInformationProvider.value.uri.toString();
      if (currentLocation != nextLocation) context.go(nextLocation);
    },
    builder: (context, state) {
      final l10n = AppLocalizations.of(context)!;
      return PopScope<void>(
        canPop: state.selectionHistory.isEmpty,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop && state.selectionHistory.isNotEmpty) {
            context.read<ShuttleBloc>().add(const SelectionBackPressed());
          }
        },
        child: Scaffold(
          appBar: AppBar(
            backgroundColor: ShuttleColors.canvas,
            foregroundColor: ShuttleColors.ink,
            titleSpacing: 20,
            title: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: ShuttleColors.mintSurface,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.directions_bus_filled_rounded,
                    color: ShuttleColors.mintText,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.pilgrimShuttle,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: ShuttleColors.ink,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                key: const ValueKey('share-trips-link'),
                tooltip: l10n.shareTripLink,
                onPressed: state.selectedRouteId == null
                    ? null
                    : () {
                        final route = _routeFor(
                          state.routes,
                          state.selectedRouteId!,
                        );
                        if (route == null) return;
                        final deepLink = buildTripDeepLink(
                          route.deepLinkCode,
                          state.selectedDate,
                        );
                        final localeName = Localizations.localeOf(
                          context,
                        ).toLanguageTag();
                        final formattedDate = DateFormat.yMMMd(
                          localeName,
                        ).format(state.selectedDate);
                        final message =
                            '${_localizedRouteName(route, l10n)} ($formattedDate)\n$deepLink';
                        _shareViaWhatsApp(
                          context,
                          deepLink: deepLink,
                          message: message,
                          onShareToWhatsApp: widget.onShareToWhatsApp,
                        );
                      },
                icon: const Icon(Icons.share_outlined),
              ),
              _LanguageMenu(onSelected: widget.onLanguageChanged),
            ],
          ),
          body: _buildTripList(context, state),
          bottomNavigationBar: _FloatingBottomPill(
            myBookingsTooltip: l10n.myBookings,
            onOpenBookings: () => context.push('/bookings'),
          ),
        ),
      );
    },
  );

  Widget _buildTripList(BuildContext context, ShuttleState state) {
    final l10n = AppLocalizations.of(context)!;
    if (state.routes.isEmpty && state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Stack(
      children: [
        const Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: 220,
          child: IgnorePointer(
            child: CustomPaint(painter: _SubtleMapGridPainter()),
          ),
        ),
        ListView(
          key: const ValueKey('trip-list-scroll'),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            const _WelcomeBanner(),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.chooseRoute,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: ShuttleColors.ink,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _RouteSelector(
                      routes: state.routes,
                      selectedRouteId: state.selectedRouteId,
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 14),
                      child: Divider(height: 1, color: ShuttleColors.border),
                    ),
                    Text(
                      l10n.departureDate,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: ShuttleColors.ink,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _DateSelector(
                      selectedDate: state.selectedDate,
                      clock: widget.clock,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.availableTrips,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: ShuttleColors.ink,
                    ),
                  ),
                ),
                if (!state.isLoading && state.trips.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: ShuttleColors.navy,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      l10n.departuresCount(state.trips.length),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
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
              _EmptyPanel(message: l10n.noDepartures),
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
        ),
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
    this.onShareToWhatsApp,
  });

  final String tripId;
  final DateTime Function() clock;
  final ValueChanged<String> onLanguageChanged;
  final Future<void> Function(Uri whatsappUri, String message)?
  onShareToWhatsApp;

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
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.findBookings,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: ShuttleColors.ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.bookingPhoneHelp,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: ShuttleColors.inkSecondary,
                      ),
                    ),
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
                              prefixIcon: const Icon(Icons.phone_outlined),
                            ),
                            validator: (value) {
                              final phone =
                                  value?.replaceAll(RegExp(r'\s'), '') ?? '';
                              return RegExp(r'^\+?[0-9]{10,13}$').hasMatch(phone)
                                  ? null
                                  : l10n.enterValidMobile;
                            },
                          ),
                          const SizedBox(height: 14),
                          FilledButton(
                            key: const ValueKey('find-bookings'),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(64, 48),
                            ),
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
                                : Text(l10n.findBookingsButton),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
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
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: ShuttleColors.ink,
                  ),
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
    final isCancelled = booking.status == BookingStatus.cancelled;
    final canCancel = !isCancelled && !departed && trip != null;
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: canCancel ? ShuttleColors.mint : ShuttleColors.border,
          width: canCancel ? 1.5 : 1,
        ),
      ),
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
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: ShuttleColors.ink,
                  ),
                ),
                _StatusBadge(
                  key: ValueKey('booking-status-${booking.id}'),
                  label: isCancelled ? l10n.statusCancelled : l10n.statusActive,
                  unavailable: isCancelled,
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (trip != null) ...[
              Row(
                children: [
                  const Icon(
                    Icons.schedule_rounded,
                    size: 16,
                    color: ShuttleColors.inkSecondary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${_displayDate(trip!.departureAt, context)} · '
                      '${_time(trip!.departureAt, context)}',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: ShuttleColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
            ],
            Text(
              l10n.bookingSeatsAndName(booking.seats, booking.passengerName),
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: ShuttleColors.ink),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: ShuttleColors.canvas,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: ShuttleColors.border),
              ),
              child: Text(
                l10n.bookingReference(booking.id),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: ShuttleColors.inkSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (departed && booking.status == BookingStatus.active) ...[
              const SizedBox(height: 10),
              Text(
                l10n.departedCancellationReason,
                key: const ValueKey('departed-cancellation-reason'),
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: ShuttleColors.inkSecondary),
              ),
            ],
            if (canCancel) ...[
              const SizedBox(height: 14),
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

      final confirmedBooking = state.booking;
      final isConfirmed =
          confirmedBooking != null && confirmedBooking.tripId == widget.tripId;

      return Scaffold(
        appBar: AppBar(
          title: Text(l10n.passengerDetails),
          actions: [
            if (isConfirmed && trip != null && route != null)
              IconButton(
                key: const ValueKey('share-booking-appbar'),
                tooltip: l10n.shareOnWhatsApp,
                onPressed: () => _shareConfirmedBooking(
                  context,
                  booking: confirmedBooking,
                  trip: trip!,
                  route: route,
                  onShareToWhatsApp: widget.onShareToWhatsApp,
                ),
                icon: const Icon(Icons.share_outlined),
              ),
            _LanguageMenu(onSelected: widget.onLanguageChanged),
          ],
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
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                children: [
                  _SelectedTripCard(trip: trip, route: route),
                  const SizedBox(height: 20),
                  if (state.booking case final booking?
                      when booking.tripId == widget.tripId)
                    Focus(
                      focusNode: _confirmationFocusNode,
                      child: _BookingConfirmation(
                        booking: booking,
                        trip: trip,
                        route: route,
                        onShare: () => _shareConfirmedBooking(
                          context,
                          booking: booking,
                          trip: trip!,
                          route: route,
                          onShareToWhatsApp: widget.onShareToWhatsApp,
                        ),
                      ),
                    )
                  else ...[
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              l10n.whoTravelling,
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: ShuttleColors.ink,
                                  ),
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
                                    textCapitalization:
                                        TextCapitalization.words,
                                    decoration: InputDecoration(
                                      labelText: l10n.passengerName,
                                      prefixIcon: const Icon(
                                        Icons.person_outline,
                                      ),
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
                                      prefixIcon: const Icon(
                                        Icons.phone_outlined,
                                      ),
                                    ),
                                    validator: (value) {
                                      final phone =
                                          value?.replaceAll(
                                            RegExp(r'\s'),
                                            '',
                                          ) ??
                                          '';
                                      return RegExp(
                                            r'^\+?[0-9]{10,13}$',
                                          ).hasMatch(phone)
                                          ? null
                                          : l10n.enterValidMobile;
                                    },
                                  ),
                                  const SizedBox(height: 18),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: ShuttleColors.canvas,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: ShuttleColors.border,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            l10n.numberOfSeats,
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleMedium
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w600,
                                                  color: ShuttleColors.ink,
                                                ),
                                          ),
                                        ),
                                        IconButton(
                                          key: const ValueKey('remove-seat'),
                                          tooltip: l10n.removeOneSeat,
                                          onPressed:
                                              !state.isSubmitting &&
                                                  selectedSeats > 1
                                              ? () => setState(
                                                  () =>
                                                      _seats = selectedSeats - 1,
                                                )
                                              : null,
                                          icon: const Icon(
                                            Icons.remove_circle_outline,
                                          ),
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                          ),
                                          child: Text(
                                            '$selectedSeats',
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleMedium
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w700,
                                                  color: ShuttleColors.ink,
                                                ),
                                          ),
                                        ),
                                        IconButton(
                                          key: const ValueKey('add-seat'),
                                          tooltip: l10n.addOneSeat,
                                          onPressed:
                                              !state.isSubmitting &&
                                                  selectedSeats <
                                                      trip.availableSeats
                                              ? () => setState(
                                                  () =>
                                                      _seats = selectedSeats + 1,
                                                )
                                              : null,
                                          icon: const Icon(
                                            Icons.add_circle_outline,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                  FilledButton(
                                    key: const ValueKey('confirm-booking'),
                                    onPressed:
                                        state.isSubmitting ||
                                            trip.isFull ||
                                            departed
                                        ? null
                                        : () => _submit(
                                            context,
                                            trip!,
                                            selectedSeats,
                                          ),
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
                                                    trip.fareRupees *
                                                        selectedSeats,
                                                  ),
                                          ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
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
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.welcomeTitle,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: ShuttleColors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.welcomeBody,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: ShuttleColors.inkSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: ShuttleColors.navy,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.temple_hindu_rounded,
              color: ShuttleColors.mint,
              size: 24,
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
                      label: Text(
                        _localizedRouteName(route, l10n),
                        style: TextStyle(
                          color: route.id == selectedRouteId
                              ? Colors.white
                              : ShuttleColors.ink,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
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
                      Text(
                        DateFormat.E(localeName).format(date),
                        style: TextStyle(
                          fontSize: 12,
                          color: isSelected
                              ? Colors.white70
                              : ShuttleColors.inkSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        DateFormat.MMMd(localeName).format(date),
                        style: TextStyle(
                          color: isSelected ? Colors.white : ShuttleColors.ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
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
    final localeName = Localizations.localeOf(context).toLanguageTag();
    final arrivalAt = trip.departureAt.add(
      Duration(minutes: route?.durationMinutes ?? 0),
    );
    final arrivalTime = DateFormat.jm(
      localeName,
    ).format(IndianStandardTime.fromInstant(arrivalAt));

    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: disabled ? ShuttleColors.border : ShuttleColors.mint,
          width: disabled ? 1 : 1.5,
        ),
      ),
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
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (route != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: ShuttleColors.canvas,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: ShuttleColors.border),
                        ),
                        child: Text(
                          route!.deepLinkCode,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: ShuttleColors.navy,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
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
                Text(
                  l10n.farePerSeat(trip.fareRupees),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: ShuttleColors.ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _time(trip.departureAt, context),
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: ShuttleColors.ink,
                            ),
                      ),
                      if (route != null)
                        Text(
                          _localizedPlace(route!.origin, context),
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: ShuttleColors.inkSecondary),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: ShuttleColors.canvas,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: ShuttleColors.border),
                        ),
                        child: Text(
                          '${route?.durationMinutes ?? 0}m',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: ShuttleColors.inkSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        arrivalTime,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: ShuttleColors.ink,
                            ),
                      ),
                      if (route != null)
                        Text(
                          _localizedPlace(route!.destination, context),
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: ShuttleColors.inkSecondary),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              route == null
                  ? l10n.routeFallback
                  : _localizedRouteName(route!, l10n),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: ShuttleColors.ink,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              l10n.tripAvailability(
                route?.durationMinutes ?? 0,
                trip.availableSeats,
                trip.seatCapacity,
              ),
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: ShuttleColors.inkSecondary),
            ),
            const SizedBox(height: 14),
            Align(
              alignment: Alignment.centerRight,
              child: Semantics(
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
                  child: FilledButton(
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
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: ShuttleColors.mint, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    _localizedRouteName(route, l10n),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: ShuttleColors.ink,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: ShuttleColors.mintSurface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    route.deepLinkCode,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: ShuttleColors.mintText,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: const BoxDecoration(
                        color: ShuttleColors.navy,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.directions_bus_rounded,
                        size: 16,
                        color: Colors.white,
                      ),
                    ),
                    Container(width: 2, height: 18, color: ShuttleColors.border),
                    Container(
                      width: 28,
                      height: 28,
                      decoration: const BoxDecoration(
                        color: ShuttleColors.amberSurface,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.location_on_outlined,
                        size: 16,
                        color: ShuttleColors.amber,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_time(trip.departureAt, context)} · '
                        '${_displayDate(trip.departureAt, context)}',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: ShuttleColors.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _localizedPlace(route.origin, context),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: ShuttleColors.inkSecondary,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        _localizedPlace(route.destination, context),
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: ShuttleColors.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Divider(height: 1, color: ShuttleColors.border),
            ),
            Text(
              l10n.seatsAndFare(trip.availableSeats, trip.fareRupees),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: ShuttleColors.mintText,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BookingConfirmation extends StatelessWidget {
  const _BookingConfirmation({
    required this.booking,
    required this.trip,
    required this.route,
    required this.onShare,
  });

  final Booking booking;
  final ShuttleTrip trip;
  final ShuttleRoute route;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Semantics(
      container: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            decoration: BoxDecoration(
              color: ShuttleColors.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: ShuttleColors.mint, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: ShuttleColors.navy.withValues(alpha: 0.08),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: const BoxDecoration(
                          color: ShuttleColors.navy,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.person_rounded,
                          color: ShuttleColors.mint,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              booking.passengerName,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: ShuttleColors.ink,
                                  ),
                            ),
                            const SizedBox(height: 2),
                            Semantics(
                              header: true,
                              child: Text(
                                l10n.bookingConfirmed,
                                style: Theme.of(context).textTheme.labelLarge
                                    ?.copyWith(
                                      color: ShuttleColors.mintText,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: ShuttleColors.mintSurface,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          route.deepLinkCode,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: ShuttleColors.mintText,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
                const _TicketPerforation(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _localizedPlace(route.origin, context),
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: ShuttleColors.ink,
                                  ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 14,
                                  height: 1.5,
                                  color: ShuttleColors.border,
                                ),
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: const BoxDecoration(
                                    color: ShuttleColors.navy,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.directions_bus_rounded,
                                    size: 18,
                                    color: ShuttleColors.mint,
                                  ),
                                ),
                                Container(
                                  width: 14,
                                  height: 1.5,
                                  color: ShuttleColors.border,
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: Text(
                              _localizedPlace(route.destination, context),
                              textAlign: TextAlign.end,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: ShuttleColors.ink,
                                  ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: _TicketInfoBox(
                              icon: Icons.calendar_today_outlined,
                              label: _displayDate(trip.departureAt, context),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _TicketInfoBox(
                              icon: Icons.access_time_rounded,
                              label: _time(trip.departureAt, context),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const _TicketPerforation(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                  child: Column(
                    children: [
                      Wrap(
                        spacing: 16,
                        runSpacing: 10,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            l10n.bookingReferenceShort(booking.id),
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: ShuttleColors.navy,
                                ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: ShuttleColors.mintSurface,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '${l10n.seatsCount(booking.seats)} · '
                              '₹${trip.fareRupees * booking.seats}',
                              style: Theme.of(context).textTheme.labelMedium
                                  ?.copyWith(
                                    color: ShuttleColors.mintText,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: ShuttleColors.border),
                        ),
                        child: CustomPaint(
                          size: const Size(124, 124),
                          painter: _TicketQrPainter(seed: booking.id),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            key: const ValueKey('share-booking-whatsapp'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(64, 48),
              side: const BorderSide(color: ShuttleColors.mint, width: 1.5),
              foregroundColor: ShuttleColors.mintText,
              backgroundColor: ShuttleColors.mintSurface,
            ),
            onPressed: onShare,
            icon: const Icon(Icons.share_outlined),
            label: Text(l10n.shareOnWhatsApp),
          ),
          const SizedBox(height: 10),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(64, 48)),
            onPressed: () => context.go('/'),
            child: Text(l10n.backToTrips),
          ),
        ],
      ),
    );
  }
}

class _TicketInfoBox extends StatelessWidget {
  const _TicketInfoBox({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      color: ShuttleColors.canvas,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: ShuttleColors.border),
    ),
    child: Row(
      children: [
        Icon(icon, size: 16, color: ShuttleColors.mintText),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: ShuttleColors.ink,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
}

class _TicketPerforation extends StatelessWidget {
  const _TicketPerforation();

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 20,
    child: CustomPaint(painter: const _TicketPerforationPainter()),
  );
}

class _TicketPerforationPainter extends CustomPainter {
  const _TicketPerforationPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2;
    const radius = 9.0;

    // Dashed horizontal tear line
    final dashPaint = Paint()
      ..color = ShuttleColors.border
      ..strokeWidth = 1.4;
    for (var x = radius + 6; x < size.width - radius - 6; x += 9) {
      canvas.drawLine(Offset(x, cy), Offset(x + 4.5, cy), dashPaint);
    }

    // Left & right cutout notches matching scaffold canvas + mint border arc
    final notchFill = Paint()..color = ShuttleColors.canvas;
    final notchStroke = Paint()
      ..color = ShuttleColors.mint
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final leftMask = Rect.fromLTWH(-3, cy - radius, 5, radius * 2);
    final rightMask = Rect.fromLTWH(size.width - 2, cy - radius, 5, radius * 2);
    canvas.drawRect(leftMask, notchFill);
    canvas.drawRect(rightMask, notchFill);

    final leftRect = Rect.fromCircle(center: Offset(0, cy), radius: radius);
    canvas.drawArc(leftRect, -1.5708, 3.1416, true, notchFill);
    canvas.drawArc(leftRect, -1.5708, 3.1416, false, notchStroke);

    final rightRect = Rect.fromCircle(
      center: Offset(size.width, cy),
      radius: radius,
    );
    canvas.drawArc(rightRect, 1.5708, 3.1416, true, notchFill);
    canvas.drawArc(rightRect, 1.5708, 3.1416, false, notchStroke);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _TicketQrPainter extends CustomPainter {
  const _TicketQrPainter({required this.seed});

  final String seed;

  @override
  void paint(Canvas canvas, Size size) {
    const grid = 21;
    final cell = size.width / grid;
    final paint = Paint()..color = ShuttleColors.navy;

    void drawFinder(int ox, int oy) {
      canvas.drawRect(
        Rect.fromLTWH(ox * cell, oy * cell, 7 * cell, 7 * cell),
        paint,
      );
      canvas.drawRect(
        Rect.fromLTWH((ox + 1) * cell, (oy + 1) * cell, 5 * cell, 5 * cell),
        Paint()..color = Colors.white,
      );
      canvas.drawRect(
        Rect.fromLTWH((ox + 2) * cell, (oy + 2) * cell, 3 * cell, 3 * cell),
        paint,
      );
    }

    drawFinder(0, 0);
    drawFinder(grid - 7, 0);
    drawFinder(0, grid - 7);

    final random = Random(seed.hashCode);
    for (var row = 0; row < grid; row++) {
      for (var col = 0; col < grid; col++) {
        final inTopLeft = row < 8 && col < 8;
        final inTopRight = row < 8 && col >= grid - 8;
        final inBottomLeft = row >= grid - 8 && col < 8;
        if (inTopLeft || inTopRight || inBottomLeft) continue;
        if (random.nextBool()) {
          canvas.drawRect(
            Rect.fromLTWH(col * cell, row * cell, cell * 0.9, cell * 0.9),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TicketQrPainter oldDelegate) =>
      oldDelegate.seed != seed;
}

class _FloatingBottomPill extends StatelessWidget {
  const _FloatingBottomPill({
    required this.myBookingsTooltip,
    required this.onOpenBookings,
  });

  final String myBookingsTooltip;
  final VoidCallback onOpenBookings;

  @override
  Widget build(BuildContext context) => SafeArea(
    minimum: const EdgeInsets.fromLTRB(20, 4, 20, 12),
    child: Center(
      heightFactor: 1,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: ShuttleColors.navy,
          borderRadius: BorderRadius.circular(32),
          boxShadow: [
            BoxShadow(
              color: ShuttleColors.navy.withValues(alpha: 0.2),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Tooltip(
              message: AppLocalizations.of(context)!.availableTrips,
              child: Semantics(
                selected: true,
                label: AppLocalizations.of(context)!.availableTrips,
                child: Container(
                  width: 64,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: const Icon(
                    Icons.directions_bus_filled_rounded,
                    color: ShuttleColors.navy,
                    size: 22,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            IconButton(
              key: const ValueKey('my-bookings'),
              tooltip: myBookingsTooltip,
              onPressed: onOpenBookings,
              style: IconButton.styleFrom(
                foregroundColor: Colors.white,
                minimumSize: const Size(48, 48),
              ),
              icon: const Icon(Icons.confirmation_number_outlined),
            ),
          ],
        ),
      ),
    ),
  );
}

class _SubtleMapGridPainter extends CustomPainter {
  const _SubtleMapGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = ShuttleColors.border.withValues(alpha: 0.65)
      ..strokeWidth = 1.2;

    for (var x = -40.0; x < size.width + 60; x += 56) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x - 45, size.height),
        paint,
      );
    }
    for (var y = 24.0; y < size.height; y += 48) {
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y + 18),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: unavailable
          ? ShuttleColors.mutedSurface
          : ShuttleColors.mintSurface,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      label,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: unavailable
            ? ShuttleColors.inkSecondary
            : ShuttleColors.mintText,
        fontWeight: FontWeight.w700,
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
    color: ShuttleColors.errorSurface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(
        color: ShuttleColors.errorText.withValues(alpha: 0.25),
      ),
    ),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            message,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: ShuttleColors.errorText),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 8),
            TextButton.icon(
              style: TextButton.styleFrom(
                minimumSize: const Size(64, 48),
                foregroundColor: ShuttleColors.navy,
              ),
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
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(color: ShuttleColors.inkSecondary),
      ),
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
    'date': _isoDate(date),
  },
).toString();

Uri buildTripDeepLink(String routeCode, DateTime civilDate) => Uri(
  scheme: 'tdbshuttle',
  host: 'trips',
  queryParameters: {
    'route': routeCode,
    'date': _isoDate(civilDate),
  },
);

Uri buildWhatsAppShareUri(String message) =>
    Uri.https('wa.me', '/', {'text': message});

String _isoDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

Future<void> _shareConfirmedBooking(
  BuildContext context, {
  required Booking booking,
  required ShuttleTrip trip,
  required ShuttleRoute route,
  Future<void> Function(Uri whatsappUri, String message)? onShareToWhatsApp,
}) {
  final l10n = AppLocalizations.of(context)!;
  final indiaDeparture = IndianStandardTime.fromInstant(trip.departureAt);
  final deepLink = buildTripDeepLink(route.deepLinkCode, indiaDeparture);
  final message =
      '${l10n.bookingConfirmed} · ${_localizedRouteName(route, l10n)}\n'
      '${_displayDate(trip.departureAt, context)} · '
      '${_time(trip.departureAt, context)}\n'
      '${l10n.bookingReferenceShort(booking.id)}\n'
      '$deepLink';
  return _shareViaWhatsApp(
    context,
    deepLink: deepLink,
    message: message,
    onShareToWhatsApp: onShareToWhatsApp,
  );
}

Future<void> _shareViaWhatsApp(
  BuildContext context, {
  required Uri deepLink,
  required String message,
  Future<void> Function(Uri whatsappUri, String message)? onShareToWhatsApp,
}) async {
  final whatsappUri = buildWhatsAppShareUri(message);
  await Clipboard.setData(ClipboardData(text: message));
  if (onShareToWhatsApp != null) {
    await onShareToWhatsApp(whatsappUri, message);
  }
  if (!context.mounted) return;

  final l10n = AppLocalizations.of(context)!;
  SemanticsService.sendAnnouncement(
    View.of(context),
    l10n.whatsappShareReady,
    Directionality.of(context),
  );

  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: ShuttleColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: ShuttleColors.navy,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.share_rounded,
                  color: ShuttleColors.mint,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.shareOnWhatsApp,
                      style: Theme.of(sheetContext).textTheme.titleMedium
                          ?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: ShuttleColors.ink,
                          ),
                    ),
                    Text(
                      l10n.whatsappShareReady,
                      style: Theme.of(sheetContext).textTheme.bodySmall
                          ?.copyWith(
                            color: ShuttleColors.mintText,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: ShuttleColors.canvas,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: ShuttleColors.border),
            ),
            child: SelectableText(
              message,
              style: Theme.of(sheetContext).textTheme.bodySmall?.copyWith(
                color: ShuttleColors.ink,
                height: 1.45,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            key: const ValueKey('share-deep-link-preview'),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: ShuttleColors.mintSurface,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '${l10n.deepLinkLabel}: $deepLink',
              style: Theme.of(sheetContext).textTheme.labelMedium?.copyWith(
                color: ShuttleColors.mintText,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: const ValueKey('copy-deep-link-button'),
                  onPressed: () async {
                    await Clipboard.setData(
                      ClipboardData(text: deepLink.toString()),
                    );
                    if (sheetContext.mounted) {
                      Navigator.of(sheetContext).pop();
                    }
                  },
                  icon: const Icon(Icons.link_rounded),
                  label: Text(l10n.copyDeepLink),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  key: const ValueKey('close-share-sheet'),
                  onPressed: () => Navigator.of(sheetContext).pop(),
                  child: Text(l10n.close),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

String _time(DateTime date, BuildContext context) {
  final india = IndianStandardTime.fromInstant(date);
  final localeName = Localizations.localeOf(context).toLanguageTag();
  return AppLocalizations.of(
    context,
  )!.timeInIst(DateFormat.jm(localeName).format(india));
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

String _localizedPlace(String place, BuildContext context) {
  if (Localizations.localeOf(context).languageCode != 'ml') return place;
  return switch (place) {
    'Nilakkal' => 'നിലയ്ക്കൽ',
    'Pamba' => 'പമ്പ',
    'Sannidhanam' => 'സന്നിധാനം',
    _ => place,
  };
}

bool _sameDay(DateTime first, DateTime second) =>
    first.year == second.year &&
    first.month == second.month &&
    first.day == second.day;
