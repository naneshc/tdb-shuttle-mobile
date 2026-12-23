import '../entities/saved_selection.dart';

abstract interface class SelectionRepository {
  Future<SavedSelection?> load();

  Future<void> save(SavedSelection selection);
}
