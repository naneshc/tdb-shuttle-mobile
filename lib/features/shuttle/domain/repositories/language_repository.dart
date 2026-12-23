abstract interface class LanguageRepository {
  Future<String?> loadLanguageCode();

  Future<void> saveLanguageCode(String languageCode);
}
