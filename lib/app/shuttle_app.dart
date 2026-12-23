import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/progress/shuttle_progress.dart';
import '../features/shuttle/data/datasources/mock_shuttle_api.dart';
import '../features/shuttle/data/repositories/mock_shuttle_repository.dart';
import '../features/shuttle/data/repositories/shared_preferences_selection_repository.dart';
import '../features/shuttle/domain/repositories/selection_repository.dart';
import '../features/shuttle/domain/repositories/shuttle_repository.dart';
import '../features/shuttle/domain/usecases/selection_use_cases.dart';
import '../features/shuttle/domain/usecases/shuttle_use_cases.dart';
import '../features/shuttle/presentation/bloc/shuttle_bloc.dart';
import '../features/shuttle/presentation/pages/shuttle_pages.dart';

class ShuttleApp extends StatefulWidget {
  ShuttleApp({
    super.key,
    ShuttleRepository? shuttleRepository,
    SelectionRepository? selectionRepository,
    ShuttleProgress? progress,
    this.initialLocation = '/',
    DateTime Function()? clock,
  }) : shuttleRepository =
           shuttleRepository ??
           MockShuttleRepository(MockShuttleApi(clock: clock)),
       selectionRepository =
           selectionRepository ?? const SharedPreferencesSelectionRepository(),
       progress = progress ?? ShuttleProgress(),
       clock = clock ?? DateTime.now;

  final ShuttleRepository shuttleRepository;
  final SelectionRepository selectionRepository;
  final ShuttleProgress progress;
  final String initialLocation;
  final DateTime Function() clock;

  @override
  State<ShuttleApp> createState() => _ShuttleAppState();
}

class _ShuttleAppState extends State<ShuttleApp> {
  late final ShuttleBloc _bloc;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = GoRouter(
      initialLocation: _normalizeInitialLocation(widget.initialLocation),
      redirect: (context, state) {
        if (state.uri.scheme == 'tdbshuttle' && state.uri.host == 'trips') {
          return _tripsLocation(state.uri.queryParameters);
        }
        if (state.uri.path == '/') {
          return _tripsLocation(state.uri.queryParameters);
        }
        return null;
      },
      routes: [
        GoRoute(
          path: '/trips',
          builder: (context, state) {
            final deepLink = _deepLinkFromUri(state.uri);
            return TripListPage(
              clock: widget.clock,
              deepLinkRouteCode: deepLink?.routeCode,
              deepLinkDate: deepLink?.date,
            );
          },
        ),
        GoRoute(
          path: '/book/:tripId',
          builder: (context, state) => BookingPage(
            tripId: state.pathParameters['tripId']!,
            clock: widget.clock,
          ),
        ),
        GoRoute(
          path: '/bookings',
          builder: (context, state) => BookingsPage(clock: widget.clock),
        ),
      ],
    );
    final deepLink =
        _deepLinkFromUri(_router.routeInformationProvider.value.uri) ??
        _deepLinkFromUri(Uri.parse(widget.initialLocation));
    _bloc = ShuttleBloc(
      getRoutes: GetRoutes(widget.shuttleRepository),
      getTrips: GetTrips(widget.shuttleRepository),
      getBookings: GetBookings(widget.shuttleRepository),
      getTrip: GetTrip(widget.shuttleRepository),
      cancelBooking: CancelBooking(widget.shuttleRepository),
      createBooking: CreateBooking(widget.shuttleRepository),
      loadSelection: LoadSelection(widget.selectionRepository),
      saveSelection: SaveSelection(widget.selectionRepository),
      progress: widget.progress,
      clock: widget.clock,
    )..add(
      DashboardStarted(routeCode: deepLink?.routeCode, date: deepLink?.date),
    );
  }

  @override
  void dispose() {
    _router.dispose();
    unawaited(_bloc.close());
    widget.progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MultiProvider(
    providers: [
      ChangeNotifierProvider<ShuttleProgress>.value(value: widget.progress),
    ],
    child: BlocProvider<ShuttleBloc>.value(
      value: _bloc,
      child: MaterialApp.router(
        title: 'Pilgrim Shuttle',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF12634E),
            brightness: Brightness.light,
          ),
          scaffoldBackgroundColor: const Color(0xFFF6F7F2),
          useMaterial3: true,
        ),
        routerConfig: _router,
        builder: (context, child) => Column(
          children: [
            Consumer<ShuttleProgress>(
              builder: (context, progress, _) => progress.isBusy
                  ? const LinearProgressIndicator(minHeight: 3)
                  : const SizedBox(height: 3),
            ),
            Expanded(child: child ?? const SizedBox.shrink()),
          ],
        ),
      ),
    ),
  );
}

class _TripDeepLink {
  const _TripDeepLink({this.routeCode, this.date});

  final String? routeCode;
  final DateTime? date;
}

_TripDeepLink? _deepLinkFromUri(Uri uri) {
  final routeCode = uri.queryParameters['route'];
  final dateValue = uri.queryParameters['date'];
  if (routeCode == null && dateValue == null) return null;
  return _TripDeepLink(
    routeCode: routeCode,
    date: dateValue == null ? null : DateTime.tryParse(dateValue),
  );
}

String _normalizeInitialLocation(String location) {
  final uri = Uri.parse(location);
  if (uri.scheme == 'tdbshuttle' && uri.host == 'trips') {
    return _tripsLocation(uri.queryParameters);
  }
  if (uri.path.isEmpty && uri.queryParameters.isNotEmpty) {
    return _tripsLocation(uri.queryParameters);
  }
  return location;
}

String _tripsLocation(Map<String, String> queryParameters) =>
    Uri(
      path: '/trips',
      queryParameters: queryParameters.isEmpty ? null : queryParameters,
    ).toString();
