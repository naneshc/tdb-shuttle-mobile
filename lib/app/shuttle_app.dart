import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/progress/shuttle_progress.dart';
import 'shuttle_theme.dart';
import '../gen_l10n/app_localizations.dart';
import '../features/shuttle/data/datasources/mock_shuttle_api.dart';
import '../features/shuttle/data/repositories/mock_shuttle_repository.dart';
import '../features/shuttle/data/repositories/shared_preferences_language_repository.dart';
import '../features/shuttle/data/repositories/shared_preferences_selection_repository.dart';
import '../features/shuttle/domain/repositories/language_repository.dart';
import '../features/shuttle/domain/repositories/selection_repository.dart';
import '../features/shuttle/domain/repositories/shuttle_repository.dart';
import '../features/shuttle/domain/usecases/selection_use_cases.dart';
import '../features/shuttle/domain/usecases/shuttle_use_cases.dart';
import '../features/shuttle/presentation/bloc/shuttle_bloc.dart';
import '../features/shuttle/presentation/pages/shuttle_pages.dart';
import '../features/shuttle/presentation/pages/splash_page.dart';

class ShuttleApp extends StatefulWidget {
  ShuttleApp({
    super.key,
    ShuttleRepository? shuttleRepository,
    LanguageRepository? languageRepository,
    SelectionRepository? selectionRepository,
    ShuttleProgress? progress,
    this.initialLocation = '/',
    this.showSplash = false,
    this.onShareToWhatsApp,
    DateTime Function()? clock,
  }) : shuttleRepository =
           shuttleRepository ??
           MockShuttleRepository(MockShuttleApi(clock: clock)),
       languageRepository =
           languageRepository ?? const SharedPreferencesLanguageRepository(),
       selectionRepository =
           selectionRepository ?? const SharedPreferencesSelectionRepository(),
       progress = progress ?? ShuttleProgress(),
       clock = clock ?? DateTime.now;

  final ShuttleRepository shuttleRepository;
  final LanguageRepository languageRepository;
  final SelectionRepository selectionRepository;
  final ShuttleProgress progress;
  final String initialLocation;
  final bool showSplash;
  final Future<void> Function(Uri whatsappUri, String message)?
  onShareToWhatsApp;
  final DateTime Function() clock;

  @override
  State<ShuttleApp> createState() => _ShuttleAppState();
}

class _ShuttleAppState extends State<ShuttleApp> {
  late final ShuttleBloc _bloc;
  late final GoRouter _router;
  Locale _locale = const Locale('en');
  String? _languageError;
  bool _unsupportedLanguage = false;
  bool _languageWasChanged = false;

  @override
  void initState() {
    super.initState();
    unawaited(_restoreLanguage());
    final normalizedLocation = _normalizeInitialLocation(widget.initialLocation);
    final startLocation = widget.showSplash && normalizedLocation == '/'
        ? '/splash'
        : normalizedLocation;
    _router = GoRouter(
      initialLocation: startLocation,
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
          path: '/splash',
          builder: (context, state) => SplashPage(
            onGetStarted: () => context.go('/trips'),
            onLanguageChanged: _changeLanguage,
          ),
        ),
        GoRoute(
          path: '/trips',
          builder: (context, state) {
            final deepLink = _deepLinkFromUri(state.uri);
            return TripListPage(
              clock: widget.clock,
              onLanguageChanged: _changeLanguage,
              onShareToWhatsApp: widget.onShareToWhatsApp,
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
            onLanguageChanged: _changeLanguage,
            onShareToWhatsApp: widget.onShareToWhatsApp,
          ),
        ),
        GoRoute(
          path: '/bookings',
          builder: (context, state) => BookingsPage(
            clock: widget.clock,
            onLanguageChanged: _changeLanguage,
          ),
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
        locale: _locale,
        supportedLocales: AppLocalizations.supportedLocales,
        debugShowCheckedModeBanner: false,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        onGenerateTitle: (context) => AppLocalizations.of(context)!.appTitle,
        theme: ShuttleTheme.light(),
        routerConfig: _router,
        builder: (context, child) => Column(
          children: [
            if (_languageError != null)
              MaterialBanner(
                content: Text(
                  _unsupportedLanguage
                      ? AppLocalizations.of(
                          context,
                        )!.unsupportedLanguagePreference
                      : AppLocalizations.of(
                          context,
                        )!.languagePreferenceError(_languageError!),
                ),
                actions: [
                  TextButton(
                    onPressed: () => setState(() {
                      _languageError = null;
                      _unsupportedLanguage = false;
                    }),
                    child: Text(AppLocalizations.of(context)!.dismiss),
                  ),
                ],
              ),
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

  Future<void> _restoreLanguage() async {
    try {
      final languageCode = await widget.languageRepository.loadLanguageCode();
      if (!mounted || _languageWasChanged || languageCode == null) return;
      if (!AppLocalizations.supportedLocales.any(
        (locale) => locale.languageCode == languageCode,
      )) {
        setState(() {
          _unsupportedLanguage = true;
          _languageError = 'unsupported';
        });
        return;
      }
      await initializeDateFormatting(languageCode);
      if (!mounted || _languageWasChanged) return;
      setState(() {
        _locale = Locale(languageCode);
        _languageError = null;
        _unsupportedLanguage = false;
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          _languageError = error.toString();
          _unsupportedLanguage = false;
        });
      }
    }
  }

  void _changeLanguage(String languageCode) {
    unawaited(_saveLanguage(languageCode));
  }

  Future<void> _saveLanguage(String languageCode) async {
    _languageWasChanged = true;
    try {
      await initializeDateFormatting(languageCode);
      await widget.languageRepository.saveLanguageCode(languageCode);
      if (!mounted) return;
      setState(() {
        _locale = Locale(languageCode);
        _languageError = null;
        _unsupportedLanguage = false;
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          _languageError = error.toString();
          _unsupportedLanguage = false;
        });
      }
    }
  }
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
