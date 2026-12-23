import '../entities/saved_selection.dart';
import '../repositories/selection_repository.dart';

class LoadSelection {
  const LoadSelection(this.repository);

  final SelectionRepository repository;

  Future<SavedSelection?> call() => repository.load();
}

class SaveSelection {
  const SaveSelection(this.repository);

  final SelectionRepository repository;

  Future<void> call(SavedSelection selection) => repository.save(selection);
}
