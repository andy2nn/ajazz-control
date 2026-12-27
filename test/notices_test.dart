import 'bundled_notices.dart';
import 'dart:io';
import 'package:ajazz_control/notices.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _MissingBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async => throw StateError('missing asset');
}

void main() {
  withBundledNotices();

  test(
    'Packaged notices preserve attribution and include the SDK registry',
    () async {
      final file = File(noticeAsset).readAsStringSync();
      expect(await rootBundle.loadString(noticeAsset), file);
      final data = await NoticeCatalog.load(
        rootBundle,
        LicenseRegistry.licenses,
      );
      expect(data.warnings, isEmpty);
      final entries = data.entries;
      expect(
        entries['Flutter']!.first,
        contains('Copyright 2014 The Flutter Authors.'),
      );
      expect(
        entries['Cupertino Icons']!.first,
        contains('The MIT License (MIT)'),
      );
      expect(
        entries['Material Icons']!.first,
        contains('Copyright 2019 Google LLC.'),
      );
      expect(
        entries['Apache License 2.0']!.single,
        contains('END OF TERMS AND CONDITIONS'),
      );
      expect(
        entries['CC BY 4.0']!.single,
        contains('Creative Commons may be contacted'),
      );
      expect(
        entries['Protocol references']!.single,
        contains('GPL-3.0-or-later'),
      );
      expect(entries['Protocol references']!.single, contains('x6-hid'));
      expect(entries['intl'], isNotEmpty);
      expect(entries['vector_math'], isNotEmpty);
      expect(entries['dart'], isNotEmpty);
      for (final license in RegExp(
        r'```text\n([\s\S]*?)\n```',
      ).allMatches(file)) {
        expect(
          entries.values
              .expand((values) => values)
              .any((text) => text.contains(license[1]!.trim())),
          isTrue,
        );
      }
      expect(
        entries.values
            .expand((values) => values)
            .where((text) => text.contains('Vladimir Kharlampidi'))
            .length,
        1,
      );
    },
  );

  test('Readable notices survive a missing project document', () async {
    final result = await NoticeCatalog.load(
      _MissingBundle(),
      Stream.value(
        const LicenseEntryWithLineBreaks(['one', 'two'], 'shared license'),
      ),
    );
    expect(result.entries['one'], ['shared license']);
    expect(result.entries['two'], ['shared license']);
    expect(result.warnings, hasLength(1));
  });

  test('Project notices survive a registry error', () async {
    final result = await NoticeCatalog.load(
      rootBundle,
      Stream<LicenseEntry>.error(StateError('bad registry')),
    );
    expect(result.entries['Flutter'], isNotEmpty);
    expect(result.warnings, hasLength(1));
  });
}
