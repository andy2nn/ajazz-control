import 'package:ajazz_control/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'hardware changes require confirmation, use fresh snapshot and fail closed',
    (t) async {
      final writes = <MethodCall>[];
      var data = <String, dynamic>{
        'model': 1755,
        'profile': 0,
        'slot': 2,
        'rate': 1000,
        'dpi': 1200,
        'vertical': 1200,
        'levels': [400, 800, 1200, 1600, 2400, 3200, 6250, 42000],
        'token': 'original',
      };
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
            if (call.method == 'load') return null;
            if (call.method == 'telemetry') {
              return {'charge': 71, 'ready': true};
            }
            if (call.method == 'status') {
              return {
                'mouse': data,
                'ready': true,
                'charge': 72,
                'header': 'F7',
              };
            }
            if (call.method == 'history') {
              expect(call.arguments, {'profile': 0, 'slot': 2});
              return [
                {'date': 1700000000000, 'dpi': 1600, 'rate': 500},
              ];
            }
            writes.add(call);
            if (call.method == 'applyDpi') {
              data = {...data, 'dpi': 1250, 'vertical': 1250, 'token': 'after'};
              return data;
            }
            throw PlatformException(
              code: 'operation',
              message: 'Настройки изменились',
            );
          });
      await t.pumpWidget(const Control());
      await t.pumpAndSettle();
      Future<void> tap(Finder item) async {
        await t.ensureVisible(item);
        await t.tap(item);
        await t.pumpAndSettle();
      }

      expect(find.text('1200 DPI   ·   1000 Гц'), findsOneWidget);
      await tap(find.text('Восстановить из копии…'));
      await tap(find.text('1600 DPI   ·   500 Гц'));
      expect(writes, isEmpty);
      expect(
        t.widget<TextField>(find.byType(TextField)).controller!.text,
        '1600',
      );
      await tap(find.byTooltip('Отменить правку частоты'));
      await t.enterText(find.byType(TextField), '1600');
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.pumpAndSettle();
      await tap(find.text('Применить DPI'));
      expect(find.text('1200 → 1600 DPI'), findsOneWidget);
      await tap(find.text('Отмена'));
      expect(writes, isEmpty);
      await tap(find.byTooltip('Отменить правку DPI'));
      await tap(find.byTooltip('+50 DPI'));
      await tap(find.text('Применить DPI'));
      await tap(find.text('Отмена'));
      expect(writes, isEmpty);
      await tap(find.text('Применить DPI'));
      await tap(find.text('Записать в мышь'));
      expect(writes.single.method, 'applyDpi');
      expect(writes.single.arguments, {
        'value': 1250,
        'token': 'original',
        'device': 'dock',
      });
      expect(find.text('1250 DPI   ·   1000 Гц'), findsOneWidget);
      await t.pump(const Duration(seconds: 5));
      await t.pumpAndSettle();
      await tap(find.text('500').first);
      await tap(find.text('Применить частоту'));
      await tap(find.text('Записать в мышь'));
      expect(writes.last.method, 'applyRate');
      expect(writes.last.arguments, {
        'value': 500,
        'token': 'after',
        'device': 'dock',
      });
      expect(find.text('Применить DPI'), findsNothing);
      expect(find.text('Настройки изменились'), findsWidgets);
      expect(find.byType(AlertDialog), findsNothing);
    },
  );
}
