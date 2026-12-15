import '../database/database_helper.dart';

abstract interface class SettingsRepository {
  Future<bool> getFloatingTimerEnabled();

  Future<void> setFloatingTimerEnabled(bool value);
}

class SqliteSettingsRepository implements SettingsRepository {
  SqliteSettingsRepository({DatabaseHelper? databaseHelper})
    : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _databaseHelper;

  @override
  Future<bool> getFloatingTimerEnabled() async {
    return await _databaseHelper.getSetting('floating_timer_enabled') == 'true';
  }

  @override
  Future<void> setFloatingTimerEnabled(bool value) {
    return _databaseHelper.setSetting(
      'floating_timer_enabled',
      value ? 'true' : 'false',
    );
  }
}
