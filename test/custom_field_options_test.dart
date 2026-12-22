import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hospmaster/surgery/custom_field_options.dart';

void main() {
  test('concurrent option loads complete and a later load can run', () async {
    final firstFetch = Completer<void>();
    var calls = 0;
    final options = CustomFieldOptions.forTesting(
      isGuest: () => false,
      fetch: (_) {
        calls++;
        return calls == 1 ? firstFetch.future : Future<void>.value();
      },
    );
    final first = options.load('obgyn', reportErrors: true);
    final second = options.load('obgyn', reportErrors: true);
    expect(calls, 1);
    firstFetch.complete();
    await Future.wait([first, second]).timeout(const Duration(seconds: 2));
    await options
        .load('obgyn', reportErrors: true)
        .timeout(const Duration(seconds: 2));
    expect(calls, 2);
  });

  test('failed option loads can be retried', () async {
    var calls = 0;
    final options = CustomFieldOptions.forTesting(
      isGuest: () => false,
      fetch: (_) async {
        calls++;
        if (calls == 1) throw StateError('unavailable');
      },
    );
    await expectLater(
      options
          .load('obgyn', reportErrors: true)
          .timeout(const Duration(seconds: 2)),
      throwsStateError,
    );
    await options
        .load('obgyn', reportErrors: true)
        .timeout(const Duration(seconds: 2));
    expect(calls, 2);
  });

  test(
    'explicit guest options stay in guest memory without remote access',
    () async {
      var calls = 0;
      final options = CustomFieldOptions.forTesting(
        isGuest: () => false,
        fetch: (_) async => calls++,
      );
      await options.add('obgyn', 'drugs', 'Medicine', guest: true);
      expect(options.of('obgyn', 'drugs', guest: true), ['Medicine']);
      expect(calls, 0);
    },
  );
}
