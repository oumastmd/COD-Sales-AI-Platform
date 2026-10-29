import '../models/settings.dart';

abstract interface class SettingsRepository {
  Stream<AiSettings> watchSettings();
  Future<void> saveSettings(AiSettings settings);

  /// Applies [change] to the settings as they are in the database *now* and writes only what it changed: two changes made one
  /// after the other (a switch, then a text) never undo each other, even when the screen has not received the first yet.
  Future<void> updateSettings(AiSettings Function(AiSettings settings) change);
}
