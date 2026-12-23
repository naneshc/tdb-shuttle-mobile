import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/saved_selection.dart';
import '../../domain/repositories/selection_repository.dart';

class SharedPreferencesSelectionRepository implements SelectionRepository {
  const SharedPreferencesSelectionRepository();

  static const _routeKey = 'selected_route_id';
  static const _dateKey = 'selected_trip_date';

  @override
  Future<SavedSelection?> load() async {
    final preferences = await SharedPreferences.getInstance();
    final routeId = preferences.getString(_routeKey);
    final dateValue = preferences.getString(_dateKey);
    if (routeId == null || dateValue == null) return null;

    final date = DateTime.tryParse(dateValue);
    if (date == null) return null;
    return SavedSelection(routeId: routeId, date: date);
  }

  @override
  Future<void> save(SavedSelection selection) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_routeKey, selection.routeId);
    await preferences.setString(_dateKey, selection.date.toIso8601String());
  }
}
