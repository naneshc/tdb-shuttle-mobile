import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/repositories/language_repository.dart';

class SharedPreferencesLanguageRepository implements LanguageRepository {
  const SharedPreferencesLanguageRepository();

  static const _languageCodeKey = 'selected_language_code';

  @override
  Future<String?> loadLanguageCode() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getString(_languageCodeKey);
  }

  @override
  Future<void> saveLanguageCode(String languageCode) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_languageCodeKey, languageCode);
  }
}
