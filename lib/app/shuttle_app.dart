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
    _bloc = ShuttleBloc(
      getRoutes: GetRoutes(widget.shuttleRepository),
      getTrips: GetTrips(widget.shuttleRepository),
      createBooking: CreateBooking(widget.shuttleRepository),
      loadSelection: LoadSelection(widget.selectionRepository),
      saveSelection: SaveSelection(widget.selectionRepository),
      progress: widget.progress,
      clock: widget.clock,
    )..add(const DashboardStarted());
    _router = GoRouter(
      initialLocation: widget.initialLocation,
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => TripListPage(clock: widget.clock),
        ),
        GoRoute(
          path: '/book/:tripId',
          builder: (context, state) => BookingPage(
            tripId: state.pathParameters['tripId']!,
            clock: widget.clock,
          ),
        ),
      ],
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
