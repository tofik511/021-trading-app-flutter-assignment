import 'package:shared_preferences/shared_preferences.dart';

/// The small part of local storage that repositories need.
abstract interface class KeyValueStore {
  /// False when nothing can be saved on this device.
  bool get isAvailable;

  String? getString(String key);

  Future<void> setString(String key, String value);
}

class SharedPreferencesStore implements KeyValueStore {
  SharedPreferencesStore._(this._preferences);

  static Future<SharedPreferencesStore> open() async {
    return SharedPreferencesStore._(
      await SharedPreferencesWithCache.create(
        cacheOptions: const SharedPreferencesWithCacheOptions(),
      ),
    );
  }

  final SharedPreferencesWithCache _preferences;

  @override
  bool get isAvailable => true;

  @override
  String? getString(String key) => _preferences.getString(key);

  @override
  Future<void> setString(String key, String value) =>
      _preferences.setString(key, value);
}

/// Used when preferences cannot be opened. The app still runs, and every save
/// fails loudly instead of appearing to work.
class UnavailableStore implements KeyValueStore {
  const UnavailableStore();

  @override
  bool get isAvailable => false;

  @override
  String? getString(String key) => null;

  @override
  Future<void> setString(String key, String value) async {
    throw StateError('Local storage is unavailable');
  }
}
