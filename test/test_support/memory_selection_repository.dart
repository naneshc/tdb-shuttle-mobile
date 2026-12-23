import 'package:tdb_shuttle_mobile/features/shuttle/domain/entities/saved_selection.dart';
import 'package:tdb_shuttle_mobile/features/shuttle/domain/repositories/selection_repository.dart';

class MemorySelectionRepository implements SelectionRepository {
  SavedSelection? _selection;

  @override
  Future<SavedSelection?> load() async => _selection;

  @override
  Future<void> save(SavedSelection selection) async {
    _selection = selection;
  }
}
