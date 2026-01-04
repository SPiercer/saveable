import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

import 'storage.dart';

/// A wrapper class that provides automatic persistence for a single value.
///
/// Similar to HydratedBloc but at the variable level instead of the whole
/// state. When the value changes, it's automatically persisted to storage.
/// When instantiated, it automatically hydrates from storage if available.
///
/// ## Features
///
/// - **Auto-hydration**: Automatically loads the last saved value on creation
/// - **Auto-persistence**: Automatically saves when the value changes
/// - **Debounced writes**: Prevents excessive storage writes during rapid updates
/// - **Type-safe**: Full generic support with optional JSON serialization
/// - **UI-ready**: Implements [ValueListenable] for easy widget binding
///
/// ## Usage
///
/// For simple types (int, String, bool, etc.):
/// ```dart
/// final counter = Saveable<int>(
///   key: 'counter',
///   storage: myStorage,
///   defaultValue: 0,
/// );
///
/// // Read value
/// print(counter.value); // 0
///
/// // Update value (auto-persists)
/// counter.value = 42;
///
/// // Use with ValueListenableBuilder
/// ValueListenableBuilder<int>(
///   valueListenable: counter,
///   builder: (context, value, child) => Text('Count: $value'),
/// );
/// ```
///
/// For complex types:
/// ```dart
/// final user = Saveable<User>(
///   key: 'user',
///   storage: myStorage,
///   defaultValue: User.empty(),
///   fromJson: User.fromJson,
///   toJson: (u) => u.toJson(),
/// );
/// ```
class Saveable<T> extends ChangeNotifier implements ValueListenable<T> {
  /// Creates a [Saveable] instance.
  ///
  /// - [key]: Unique identifier for storage
  /// - [storage]: The storage implementation to use
  /// - [defaultValue]: Default value if nothing is stored
  /// - [fromJson]: Optional deserializer for complex types
  /// - [toJson]: Optional serializer for complex types
  /// - [debounceTime]: Duration to debounce persist operations (default: 300ms)
  Saveable({
    required String key,
    required Storage storage,
    required T defaultValue,
    T Function(Map<String, dynamic> json)? fromJson,
    Map<String, dynamic> Function(T value)? toJson,
    Duration debounceTime = const Duration(milliseconds: 300),
  })  : _key = key,
        _storage = storage,
        _fromJson = fromJson,
        _toJson = toJson,
        _debounceTime = debounceTime,
        _value = defaultValue {
    _hydrate();
  }

  final String _key;
  final Storage _storage;
  final T Function(Map<String, dynamic> json)? _fromJson;
  final Map<String, dynamic> Function(T value)? _toJson;
  final Duration _debounceTime;

  T _value;
  bool _isHydrated = false;
  Timer? _persistTimer;

  /// The current value.
  ///
  /// Setting this will trigger persistence and notify listeners.
  @override
  T get value => _value;

  set value(T newValue) {
    if (_value == newValue) return;
    _value = newValue;
    _persist();
    notifyListeners();
  }

  /// Whether the value has been hydrated from storage.
  bool get isHydrated => _isHydrated;

  /// The storage key for this saveable.
  String get key => _key;

  /// Updates the value using a function, useful for immutable types.
  ///
  /// Example:
  /// ```dart
  /// saveable.update((current) => current.copyWith(name: 'New Name'));
  /// ```
  void update(T Function(T current) updater) {
    value = updater(_value);
  }

  /// Forces an immediate persist operation, bypassing debounce.
  ///
  /// Useful when you need to ensure data is saved immediately,
  /// such as before app termination.
  Future<void> persistNow() async {
    _persistTimer?.cancel();
    await _doPersist();
  }

  void _hydrate() {
    try {
      final stored = _storage.read(_key);
      if (stored != null) {
        if (_fromJson != null) {
          _value = _fromJson(Map<String, dynamic>.from(stored as Map));
        } else if (stored is T) {
          _value = stored;
        }
        developer.log(
          'Hydrated $_key',
          name: 'Saveable',
        );
      }
    } on Exception catch (error, stackTrace) {
      developer.log(
        'Error hydrating $_key',
        name: 'Saveable',
        error: error,
        stackTrace: stackTrace,
        level: 1000,
      );
    }
    _isHydrated = true;
  }

  void _persist() {
    if (!_isHydrated) return;

    // Cancel any existing timer
    _persistTimer?.cancel();

    // Debounce the persist operation
    _persistTimer = Timer(_debounceTime, _doPersist);
  }

  Future<void> _doPersist() async {
    try {
      final valueToStore = _toJson != null ? _toJson(_value) : _value;
      await _storage.write(_key, valueToStore);
      developer.log(
        'Persisted $_key',
        name: 'Saveable',
      );
    } on Exception catch (error, stackTrace) {
      developer.log(
        'Error persisting $_key',
        name: 'Saveable',
        error: error,
        stackTrace: stackTrace,
        level: 1000,
      );
    }
  }

  /// Clears the stored value from storage.
  ///
  /// Note: This does not reset the in-memory value. Use [reset] for that.
  Future<void> clear() async {
    _persistTimer?.cancel();
    await _storage.delete(_key);
    developer.log(
      'Cleared $_key',
      name: 'Saveable',
    );
  }

  /// Resets the value to the provided [defaultValue] and clears storage.
  Future<void> reset(T defaultValue) async {
    await clear();
    _value = defaultValue;
    notifyListeners();
  }

  @override
  void dispose() {
    _persistTimer?.cancel();
    super.dispose();
  }
}
