import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:saveable/saveable.dart';

/// Mock storage for testing
class MockStorage implements Storage {
  final Map<String, dynamic> data = {};
  int writeCount = 0;
  int readCount = 0;

  @override
  dynamic read(String key) {
    readCount++;
    return data[key];
  }

  @override
  Future<void> write(String key, dynamic value) async {
    writeCount++;
    data[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    data.remove(key);
  }

  @override
  Future<void> clear() async {
    data.clear();
  }

  @override
  Future<void> close() async {}
}

/// Test model
class TestUser {
  final String name;
  final int age;

  const TestUser({required this.name, required this.age});

  factory TestUser.fromJson(Map<String, dynamic> json) {
    return TestUser(
      name: json['name'] as String,
      age: json['age'] as int,
    );
  }

  Map<String, dynamic> toJson() => {'name': name, 'age': age};

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TestUser && name == other.name && age == other.age;

  @override
  int get hashCode => name.hashCode ^ age.hashCode;
}

/// Test provider using StateSaver
class TestProvider with StateSaver {
  final Storage _storage;

  @override
  Storage get storage => _storage;

  @override
  String get storagePrefix => 'test';

  late final Saveable<int> counter;
  late final Saveable<TestUser> user;

  TestProvider(this._storage) {
    counter = saveable<int>(
      key: 'counter',
      defaultValue: 0,
    );

    user = saveable<TestUser>(
      key: 'user',
      defaultValue: const TestUser(name: '', age: 0),
      fromJson: TestUser.fromJson,
      toJson: (u) => u.toJson(),
    );
  }
}

void main() {
  group('Saveable', () {
    late MockStorage storage;

    setUp(() {
      storage = MockStorage();
    });

    test('should use default value when storage is empty', () {
      final saveable = Saveable<int>(
        key: 'test',
        storage: storage,
        defaultValue: 42,
      );

      expect(saveable.value, equals(42));
      saveable.dispose();
    });

    test('should hydrate from storage on creation', () {
      storage.data['test'] = 100;

      final saveable = Saveable<int>(
        key: 'test',
        storage: storage,
        defaultValue: 0,
      );

      expect(saveable.value, equals(100));
      expect(saveable.isHydrated, isTrue);
      saveable.dispose();
    });

    test('should persist value changes after debounce', () async {
      final saveable = Saveable<int>(
        key: 'test',
        storage: storage,
        defaultValue: 0,
        debounceTime: const Duration(milliseconds: 50),
      );

      saveable.value = 42;

      // Value should be updated immediately
      expect(saveable.value, equals(42));

      // Storage should not be updated yet (debounce)
      expect(storage.data['test'], isNull);

      // Wait for debounce
      await Future<void>.delayed(const Duration(milliseconds: 100));

      // Now storage should be updated
      expect(storage.data['test'], equals(42));

      saveable.dispose();
    });

    test('should debounce multiple rapid updates', () async {
      final saveable = Saveable<int>(
        key: 'test',
        storage: storage,
        defaultValue: 0,
        debounceTime: const Duration(milliseconds: 50),
      );

      // Rapid updates
      saveable.value = 1;
      saveable.value = 2;
      saveable.value = 3;
      saveable.value = 4;
      saveable.value = 5;

      // Wait for debounce
      await Future<void>.delayed(const Duration(milliseconds: 100));

      // Only the final value should be persisted
      expect(storage.data['test'], equals(5));
      // Write should only happen once due to debouncing
      expect(storage.writeCount, equals(1));

      saveable.dispose();
    });

    test('should notify listeners on value change', () {
      final saveable = Saveable<int>(
        key: 'test',
        storage: storage,
        defaultValue: 0,
      );

      var notifyCount = 0;
      saveable.addListener(() => notifyCount++);

      saveable.value = 1;
      saveable.value = 2;
      saveable.value = 3;

      expect(notifyCount, equals(3));

      saveable.dispose();
    });

    test('should not notify when value is same', () {
      final saveable = Saveable<int>(
        key: 'test',
        storage: storage,
        defaultValue: 42,
      );

      var notifyCount = 0;
      saveable.addListener(() => notifyCount++);

      saveable.value = 42; // Same as default

      expect(notifyCount, equals(0));

      saveable.dispose();
    });

    test('should update value using update()', () {
      final saveable = Saveable<int>(
        key: 'test',
        storage: storage,
        defaultValue: 10,
      );

      saveable.update((current) => current * 2);

      expect(saveable.value, equals(20));

      saveable.dispose();
    });

    test('should clear from storage', () async {
      storage.data['test'] = 42;

      final saveable = Saveable<int>(
        key: 'test',
        storage: storage,
        defaultValue: 0,
      );

      await saveable.clear();

      expect(storage.data.containsKey('test'), isFalse);
      // In-memory value should remain unchanged
      expect(saveable.value, equals(42));

      saveable.dispose();
    });

    test('should reset value and clear storage', () async {
      storage.data['test'] = 42;

      final saveable = Saveable<int>(
        key: 'test',
        storage: storage,
        defaultValue: 0,
      );

      await saveable.reset(0);

      expect(storage.data.containsKey('test'), isFalse);
      expect(saveable.value, equals(0));

      saveable.dispose();
    });

    test('should persist immediately with persistNow()', () async {
      final saveable = Saveable<int>(
        key: 'test',
        storage: storage,
        defaultValue: 0,
        debounceTime: const Duration(seconds: 10), // Long debounce
      );

      saveable.value = 42;

      // Storage should not be updated yet
      expect(storage.data['test'], isNull);

      // Force immediate persist
      await saveable.persistNow();

      // Now storage should be updated
      expect(storage.data['test'], equals(42));

      saveable.dispose();
    });

    group('with complex types', () {
      test('should serialize and deserialize complex types', () async {
        final saveable = Saveable<TestUser>(
          key: 'user',
          storage: storage,
          defaultValue: const TestUser(name: '', age: 0),
          fromJson: TestUser.fromJson,
          toJson: (u) => u.toJson(),
          debounceTime: const Duration(milliseconds: 10),
        );

        saveable.value = const TestUser(name: 'John', age: 30);

        await Future<void>.delayed(const Duration(milliseconds: 50));

        expect(storage.data['user'], equals({'name': 'John', 'age': 30}));

        saveable.dispose();
      });

      test('should hydrate complex types from storage', () {
        storage.data['user'] = {'name': 'Jane', 'age': 25};

        final saveable = Saveable<TestUser>(
          key: 'user',
          storage: storage,
          defaultValue: const TestUser(name: '', age: 0),
          fromJson: TestUser.fromJson,
          toJson: (u) => u.toJson(),
        );

        expect(saveable.value.name, equals('Jane'));
        expect(saveable.value.age, equals(25));

        saveable.dispose();
      });
    });
  });

  group('StateSaver', () {
    late MockStorage storage;

    setUp(() {
      storage = MockStorage();
    });

    test('should create saveables with prefixed keys', () {
      final provider = TestProvider(storage);

      expect(provider.counter.key, equals('test_counter'));
      expect(provider.user.key, equals('test_user'));

      provider.disposeSaveables();
    });

    test('should dispose all saveables', () {
      final provider = TestProvider(storage);

      // Verify saveables are working
      expect(provider.counter.value, equals(0));

      provider.disposeSaveables();

      // After dispose, we shouldn't use them, but they should be disposed
      // This is more of a coverage test
    });

    test('should clear all saveables from storage', () async {
      final provider = TestProvider(storage);

      provider.counter.value = 42;
      provider.user.value = const TestUser(name: 'Test', age: 20);

      // Use persistAllNow() to ensure data is saved before testing clear
      await provider.persistAllNow();

      // Verify data is in storage
      expect(storage.data.containsKey('test_counter'), isTrue);
      expect(storage.data.containsKey('test_user'), isTrue);

      await provider.clearAllSaveables();

      expect(storage.data.containsKey('test_counter'), isFalse);
      expect(storage.data.containsKey('test_user'), isFalse);

      provider.disposeSaveables();
    });

    test('should persist all immediately', () async {
      final provider = TestProvider(storage);

      // Set values but don't wait for debounce
      provider.counter.value = 99;
      provider.user.value = const TestUser(name: 'Immediate', age: 50);

      // Storage should be empty due to debounce
      expect(storage.data['test_counter'], isNull);
      expect(storage.data['test_user'], isNull);

      // Force immediate persist
      await provider.persistAllNow();

      // Now storage should have values
      expect(storage.data['test_counter'], equals(99));
      expect(
        storage.data['test_user'],
        equals({'name': 'Immediate', 'age': 50}),
      );

      provider.disposeSaveables();
    });
  });

  group('Storage', () {
    test('MockStorage should implement all methods', () async {
      final storage = MockStorage();

      // Write
      await storage.write('key', 'value');
      expect(storage.data['key'], equals('value'));

      // Read
      expect(storage.read('key'), equals('value'));

      // Delete
      await storage.delete('key');
      expect(storage.data.containsKey('key'), isFalse);

      // Write multiple
      await storage.write('a', 1);
      await storage.write('b', 2);

      // Clear
      await storage.clear();
      expect(storage.data.isEmpty, isTrue);

      // Close (no-op for mock)
      await storage.close();
    });
  });
}
