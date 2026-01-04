/// Automatic variable-level state persistence for Flutter.
///
/// This library provides a simple way to persist individual values
/// automatically, similar to HydratedBloc but at the variable level
/// instead of entire states.
///
/// ## Getting Started
///
/// 1. Implement the [Storage] interface with your preferred storage backend
/// 2. Create [Saveable] instances for values you want to persist
/// 3. Use [StateSaver] mixin for convenient factory methods and lifecycle management
///
/// ## Example
///
/// ```dart
/// import 'package:saveable/saveable.dart';
///
/// class SettingsProvider with StateSaver {
///   late final Saveable<bool> darkMode;
///   late final Saveable<String> locale;
///
///   @override
///   Storage get storage => myStorage;
///
///   @override
///   String get storagePrefix => 'settings';
///
///   SettingsProvider() {
///     darkMode = saveable<bool>(key: 'dark_mode', defaultValue: false);
///     locale = saveable<String>(key: 'locale', defaultValue: 'en');
///   }
///
///   void dispose() => disposeSaveables();
/// }
/// ```
///
/// See the [Saveable] class for standalone usage without the mixin.
library;

export 'src/saveable.dart';
export 'src/state_saver.dart';
export 'src/storage.dart';
