import 'dart:io';
import 'dart:convert';
import 'package:ajazz_control/dock_frame.dart';
import 'package:ajazz_control/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'animated import preserves timing and creates independent opaque frames',
    (t) async {
      await t.runAsync(() async {
        final art = await Artwork.decode(
          File('test/fixtures/animation.gif').readAsBytesSync(),
        );
        try {
          expect(art.frames.length, 2);
          expect(art.times, [200, 500]);
          final outputs = <Uint8List>[];
          for (final image in art.frames) {
            final data = await Face(image: image).rgba();
            outputs.add(data);
            expect(data.length, 65536);
            expect(data[3], 255);
          }
          expect(outputs[0][0], isNot(outputs[1][0]));
        } finally {
          art.dispose();
        }
      });
    },
  );
  testWidgets(
    'user image prompts for selected slot and sends only after acceptance',
    (t) async {
      final writes = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(bridge, (call) async {
            if (call.method == 'devices') {
              return [
                {
                  'id': 'dock',
                  'pair': '3151:5007',
                  'name': 'AJAZZ 2.4G 8K',
                  'transport': 'USB',
                  'supported': true,
                },
              ];
            }
            switch (call.method) {
              case 'status':
                return {
                  'mouse': {
                    'profile': 0,
                    'model': 1755,
                    'dpi': 2300,
                    'vertical': 2300,
                    'slot': 2,
                    'levels': [400, 800, 2300, 1600, 2400, 3200, 6250, 42000],
                    'rate': 8000,
                    'token': 'sample',
                  },
                  'ready': true,
                  'charge': 72,
                };
              case 'pick':
                return base64Decode(
                  'R0lGODlhAQABAIAAAAAAAP///ywAAAAAAQABAAACAUwAOw==',
                );
              case 'display':
                writes.add(call);
                return 586;
            }
            return null;
          });
      await t.pumpWidget(const Control());
      await t.pumpAndSettle();
      Future<void> tap(String label) async {
        final f = find.text(label);
        await t.ensureVisible(f);
        await t.tap(f);
        await t.pumpAndSettle();
      }

      await tap('Док-станция');
      await tap('Картинки и GIF');
      for (final label in ['Часы', 'Заряд', 'DPI']) {
        expect(find.text(label), findsNothing);
      }
      expect(
        t
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'На док • слот №5'),
            )
            .onPressed,
        isNull,
      );
      await t.ensureVisible(find.text('Открыть файл'));
      await t.tap(find.text('Открыть файл'));
      await t.pump();
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 150)),
      );
      await t.pumpAndSettle();
      await tap('3');
      await tap('На док • слот №3');
      await tap('Отмена');
      expect(writes, isEmpty);
      await tap('На док • слот №3');
      await t.tap(find.text('Записать кадр'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      await t.runAsync(
        () async => Future<void>.delayed(const Duration(milliseconds: 150)),
      );
      await t.pumpAndSettle();
      expect(writes.single.arguments['slot'], 3);
      expect(writes.single.arguments['device'], 'dock');
      expect((writes.single.arguments['rgba'] as Uint8List).length, 65536);
      await t.pumpWidget(const SizedBox());
    },
  );
}
