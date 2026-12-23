import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tdb_shuttle_mobile/app/shuttle_app.dart';
import 'package:tdb_shuttle_mobile/core/time/indian_standard_time.dart';
import 'package:tdb_shuttle_mobile/features/shuttle/data/datasources/mock_shuttle_api.dart';
import 'package:tdb_shuttle_mobile/features/shuttle/data/repositories/mock_shuttle_repository.dart';

import '../../../test_support/memory_selection_repository.dart';

void main() {
  final now = DateTime(2026, 12, 23, 11);

  testWidgets(
    'screen reader can complete booking and receives success announcement',
    (tester) async {
      tester.binding.platformDispatcher.textScaleFactorTestValue = 1;
      final semantics = tester.ensureSemantics();
      SharedPreferences.setMockInitialValues({});

      final api = MockShuttleApi(
        failureRate: 0,
        minLatency: Duration.zero,
        maxLatency: Duration.zero,
        clock: () => now,
      );
      final route = (await api.getRoutes()).first;
      final tomorrow = IndianStandardTime.today(now)
          .add(const Duration(days: 1));
      final trip = (await api.getTrips(
        route.id,
        tomorrow,
      )).firstWhere((trip) => trip.availableSeats > 0);

      await tester.pumpWidget(
        ShuttleApp(
          shuttleRepository: MockShuttleRepository(api),
          selectionRepository: MemorySelectionRepository(),
          clock: () => now,
        ),
      );
      await tester.pumpAndSettle();

      String semanticsTree() {
        // ignore: deprecated_member_use
        final owner = tester.binding.pipelineOwner.semanticsOwner!;
        return owner.rootSemanticsNode!.toStringDeep();
      }

      final routeLabel = 'Route: ${route.name}';
      expect(semanticsTree(), contains(routeLabel));
      final routeChipKey = ValueKey('route-${route.deepLinkCode}');
      final routeChipFinder = find.byKey(routeChipKey);
      expect(tester.getSize(routeChipFinder).height, greaterThanOrEqualTo(48));
      await tester.tap(routeChipFinder);
      await tester.pumpAndSettle();

      final dateLabel =
          'Departure date: ${DateFormat.yMMMd('en').format(tomorrow)}';
      expect(semanticsTree(), contains(dateLabel));
      final dateChipKey = ValueKey(
        'date-${tomorrow.year}-${tomorrow.month}-${tomorrow.day}',
      );
      final dateChipFinder = find.byKey(dateChipKey);
      expect(tester.getSize(dateChipFinder).height, greaterThanOrEqualTo(48));
      await tester.tap(dateChipFinder);
      await tester.pumpAndSettle();

      final tripAction = find.byKey(ValueKey('book-${trip.id}'));
      await tester.ensureVisible(tripAction);
      await tester.pumpAndSettle();
      expect(semanticsTree(), contains('Book seats: ${route.name}'));
      expect(
        tester.getSize(find.byKey(ValueKey('book-${trip.id}'))).height,
        greaterThanOrEqualTo(48),
      );
      await tester.tap(tripAction);
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel('Passenger name'), findsOneWidget);
      expect(find.bySemanticsLabel('Mobile number'), findsOneWidget);
      final nameField = find.byKey(const ValueKey('passenger-name'));
      final phoneField = find.byKey(const ValueKey('phone-number'));
      expect(tester.getSize(nameField).height, greaterThanOrEqualTo(48));
      expect(tester.getSize(phoneField).height, greaterThanOrEqualTo(48));

      await tester.enterText(nameField, 'Ayyappa Devotee');
      await tester.enterText(phoneField, '9876543210');
      await tester.ensureVisible(find.byKey(const ValueKey('confirm-booking')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('confirm-booking')));
      await tester.pumpAndSettle();

      expect(find.text('Booking confirmed'), findsOneWidget);
      expect(
        tester.takeAnnouncements().map((announcement) => announcement.message),
        contains(
          'Booking confirmed. Reference ${await api.getBookings('9876543210').then((bookings) => bookings.single.id)}.',
        ),
      );
      expect(
        FocusManager.instance.primaryFocus?.debugLabel,
        'booking-confirmation',
      );
      tester.binding.platformDispatcher.clearTextScaleFactorTestValue();
      semantics.dispose();
    },
  );

  testWidgets('Malayalam switch localizes labels and dates and persists', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    SharedPreferences.setMockInitialValues({});
    final api = MockShuttleApi(
      failureRate: 0,
      minLatency: Duration.zero,
      maxLatency: Duration.zero,
      clock: () => now,
    );
    final today = IndianStandardTime.today(now);

    tester.binding.platformDispatcher.clearTextScaleFactorTestValue();
    await tester.pumpWidget(
      ShuttleApp(
        shuttleRepository: MockShuttleRepository(api),
        selectionRepository: MemorySelectionRepository(),
        clock: () => now,
      ),
    );
    await tester.pumpAndSettle();
    String semanticsTree() {
      // ignore: deprecated_member_use
      final owner = tester.binding.pipelineOwner.semanticsOwner!;
      return owner.rootSemanticsNode!.toStringDeep();
    }

    await tester.tap(find.byTooltip('Language'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Malayalam'));
    await tester.pumpAndSettle();

    expect(find.text('യാത്രാമാർഗം തിരഞ്ഞെടുക്കുക'), findsOneWidget);
    expect(find.text('Choose your route'), findsNothing);
    final expectedDate =
        'പുറപ്പെടുന്ന തീയതി: ${DateFormat.yMMMd('ml').format(today)}';
    expect(semanticsTree(), contains(expectedDate));
    expect(
      (await SharedPreferences.getInstance()).getString(
        'selected_language_code',
      ),
      'ml',
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.pumpWidget(
      ShuttleApp(
        shuttleRepository: MockShuttleRepository(
          MockShuttleApi(
            failureRate: 0,
            minLatency: Duration.zero,
            maxLatency: Duration.zero,
            clock: () => now,
          ),
        ),
        selectionRepository: MemorySelectionRepository(),
        clock: () => now,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('യാത്രാമാർഗം തിരഞ്ഞെടുക്കുക'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('largest system text scale renders the route picker', (
    tester,
  ) async {
    tester.binding.platformDispatcher.textScaleFactorTestValue = 3;
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      ShuttleApp(
        shuttleRepository: MockShuttleRepository(
          MockShuttleApi(
            failureRate: 0,
            minLatency: Duration.zero,
            maxLatency: Duration.zero,
            clock: () => now,
          ),
        ),
        selectionRepository: MemorySelectionRepository(),
        clock: () => now,
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    tester.binding.platformDispatcher.clearTextScaleFactorTestValue();
  });
}
