# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.1.0] - 2026-01-04

### Added

- Initial release
- `Saveable<T>` class for automatic variable-level persistence
  - Auto-hydration from storage on creation
  - Auto-persistence when value changes
  - Debounced writes to prevent excessive storage operations
  - `ValueListenable` implementation for easy UI binding
  - `update()` method for functional updates
  - `persistNow()` for immediate persistence
  - `clear()` and `reset()` methods
- `StateSaver` mixin for convenient factory creation
  - `saveable<T>()` factory method with automatic lifecycle tracking
  - `storagePrefix` for key namespacing
  - `disposeSaveables()` for cleanup
  - `clearAllSaveables()` for clearing all stored data
  - `persistAllNow()` for forcing immediate persistence
- `Storage` interface for custom storage backends
  - Bring-your-own-storage design
  - Compatible with HydratedBloc, Hive, SharedPreferences, etc.
- Comprehensive documentation and examples
- Full test coverage
