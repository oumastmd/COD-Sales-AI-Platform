import '../models/settings.dart';

abstract interface class SettingsRepository {
  Stream<AiSettings> watchSettings();
  Future<void> saveSettings(AiSettings settings);
}
