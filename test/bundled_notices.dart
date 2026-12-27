import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

// TestWidgetsFlutterBinding disables the registry even though flutter test builds
// a real NOTICES.Z. Read the actual artifacts of this build, not a package list.
void withBundledNotices() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final asset = await rootBundle.load('NOTICES.Z');
    final bytes = asset.buffer.asUint8List(
      asset.offsetInBytes,
      asset.lengthInBytes,
    );
    final records = utf8.decode(gzip.decode(bytes)).split(RegExp(r'\n-{80}\n'));
    LicenseRegistry.addLicense(() async* {
      for (final record in records) {
        final header = record.indexOf('\n\n');
        if (header <= 0) continue;
        final names = const LineSplitter().convert(record.substring(0, header));
        yield LicenseEntryWithLineBreaks(names, record.substring(header + 2));
      }
    });
  });
  tearDownAll(LicenseRegistry.reset);
}
