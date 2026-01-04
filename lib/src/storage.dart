/// A storage interface for persisting key-value pairs.
///
/// Implement this interface to provide a custom storage backend for
/// [Saveable] instances. Common implementations might wrap:
/// - `hydrated_bloc`'s HydratedStorage
/// - `hive` boxes
/// - `shared_preferences`
/// - `sqflite` databases
///
/// Example implementation using `shared_preferences`:
/// ```dart
/// class SharedPreferencesStorage implements Storage {
///   final SharedPreferences _prefs;
///
///   SharedPreferencesStorage(this._prefs);
///
///   @override
///   dynamic read(String key) {
///     final value = _prefs.getString(key);
///     if (value == null) return null;
///     return jsonDecode(value);
///   }
///
///   @override
///   Future<void> write(String key, dynamic value) async {
///     await _prefs.setString(key, jsonEncode(value));
///   }
///
///   @override
///   Future<void> delete(String key) async {
///     await _prefs.remove(key);
///   }
///
///   @override
///   Future<void> clear() async {
///     await _prefs.clear();
///   }
///
///   @override
///   Future<void> close() async {
///     // SharedPreferences doesn't need to be closed
///   }
/// }
/// ```
abstract class Storage {
  /// Reads a value from storage by its [key].
  ///
  /// Returns `null` if the key doesn't exist.
  /// The returned value should be JSON-compatible (primitives, Map, List).
  dynamic read(String key);

  /// Writes a [value] to storage with the given [key].
  ///
  /// The value should be JSON-compatible (primitives, Map, List).
  Future<void> write(String key, dynamic value);

  /// Deletes a value from storage by its [key].
  Future<void> delete(String key);

  /// Clears all values from storage.
  Future<void> clear();

  /// Closes the storage and releases any resources.
  Future<void> close();
}
