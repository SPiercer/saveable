import 'saveable.dart';
import 'storage.dart';

/// A mixin that provides easy creation of [Saveable] instances.
///
/// Classes using this mixin get access to the [saveable] factory method
/// which simplifies creating [Saveable] instances with proper storage
/// and lifecycle management.
///
/// ## Usage
///
/// ```dart
/// class OnboardingProvider with StateSaver {
///   late final Saveable<UserData> userData;
///   late final Saveable<int> currentStep;
///
///   @override
///   Storage get storage => myStorageImplementation;
///
///   @override
///   String get storagePrefix => 'onboarding';
///
///   OnboardingProvider() {
///     userData = saveable<UserData>(
///       key: 'user_data',
///       defaultValue: UserData.empty(),
///       fromJson: UserData.fromJson,
///       toJson: (data) => data.toJson(),
///     );
///
///     currentStep = saveable<int>(
///       key: 'step',
///       defaultValue: 0,
///     );
///   }
///
///   void dispose() {
///     disposeSaveables();
///   }
/// }
/// ```
///
/// ## Storage Prefix
///
/// The [storagePrefix] is automatically prepended to all keys created by
/// this instance. This is useful for namespacing storage keys to avoid
/// collisions between different providers or features.
///
/// For example, with `storagePrefix = 'onboarding'` and `key = 'step'`,
/// the actual storage key will be `'onboarding_step'`.
mixin StateSaver {
  final List<Saveable<dynamic>> _saveables = [];

  /// The storage implementation to use for all [Saveable] instances.
  ///
  /// Override this getter to provide your storage implementation.
  ///
  /// Example:
  /// ```dart
  /// @override
  /// Storage get storage => MyStorageImplementation();
  /// ```
  Storage get storage;

  /// Optional prefix for all keys created by this instance.
  ///
  /// Useful for namespacing storage keys to avoid collisions.
  /// Defaults to empty string (no prefix).
  ///
  /// Example:
  /// ```dart
  /// @override
  /// String get storagePrefix => 'settings';
  /// // Keys will be: 'settings_theme', 'settings_locale', etc.
  /// ```
  String get storagePrefix => '';

  /// Creates a [Saveable] instance with the configured storage.
  ///
  /// - [key]: Unique identifier for storage (will be prefixed with [storagePrefix])
  /// - [defaultValue]: Default value if nothing is stored
  /// - [fromJson]: Optional deserializer for complex types
  /// - [toJson]: Optional serializer for complex types
  /// - [debounceTime]: Duration to debounce persist operations (default: 300ms)
  ///
  /// The created [Saveable] is automatically tracked for disposal via
  /// [disposeSaveables].
  Saveable<T> saveable<T>({
    required String key,
    required T defaultValue,
    T Function(Map<String, dynamic> json)? fromJson,
    Map<String, dynamic> Function(T value)? toJson,
    Duration debounceTime = const Duration(milliseconds: 300),
  }) {
    final fullKey = storagePrefix.isEmpty ? key : '${storagePrefix}_$key';
    final instance = Saveable<T>(
      key: fullKey,
      storage: storage,
      defaultValue: defaultValue,
      fromJson: fromJson,
      toJson: toJson,
      debounceTime: debounceTime,
    );
    _saveables.add(instance);
    return instance;
  }

  /// Disposes all [Saveable] instances created by this mixin.
  ///
  /// Call this in your class's dispose method to properly clean up resources.
  ///
  /// Example:
  /// ```dart
  /// @override
  /// void dispose() {
  ///   disposeSaveables();
  ///   super.dispose();
  /// }
  /// ```
  void disposeSaveables() {
    for (final saveable in _saveables) {
      saveable.dispose();
    }
    _saveables.clear();
  }

  /// Clears all stored values for [Saveable] instances created by this mixin.
  ///
  /// This removes the data from storage but does not reset the in-memory values.
  /// Useful for implementing "clear data" or logout functionality.
  Future<void> clearAllSaveables() async {
    for (final saveable in _saveables) {
      await saveable.clear();
    }
  }

  /// Forces all [Saveable] instances to persist immediately.
  ///
  /// Useful before app termination to ensure all pending changes are saved.
  Future<void> persistAllNow() async {
    for (final saveable in _saveables) {
      await saveable.persistNow();
    }
  }
}
