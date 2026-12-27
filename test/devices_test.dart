import 'package:ajazz_control/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const receiver = {
  'id': 'dock',
  'pair': '3151:5007',
  'name': 'AJAZZ 2.4G 8K',
  'transport': 'USB',
  'supported': true,
};
const other = {
  'id': 'bt',
  'pair': '0000:0001',
  'name': 'AJ199 MAX',
  'transport': 'Bluetooth',
  'supported': false,
};
const mockMouse = {
  'model': 1755,
  'profile': 0,
  'slot': 0,
  'rate': 1000,
  'dpi': 1200,
  'vertical': 1200,
  'levels': [1200, 1600],
  'token': 'sample',
};
void main() {
  testWidgets(
    'Only the selected verified dock receives queries. Switch, remove and reattach.',
    (t) async {
      final commands = <String>[];
      var devices = <Map>[other];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(bridge, (call) async {
            if (call.method == 'devices') return devices;
            if (call.method == 'load') return null;
            commands.add(call.method);
            expect(call.arguments['device'], 'dock');
            return {'ready': true, 'mouse': mockMouse, 'charge': 75};
          });
      await t.pumpWidget(const Control());
      await t.pumpAndSettle();
      Future<void> cycle() async {
        await t.pump(const Duration(seconds: 5));
        await t.pumpAndSettle();
      }

      expect(find.text('AJ199 MAX'), findsWidgets);
      expect(find.text('Применить DPI'), findsNothing);
      await t.tap(find.text('Док-станция'));
      await t.pumpAndSettle();
      expect(
        t
            .widget<OutlinedButton>(
              find.widgetWithText(OutlinedButton, 'Синхронизировать часы'),
            )
            .onPressed,
        isNull,
      );
      devices = [receiver, other];
      await cycle();
      expect(commands, isEmpty);
      await t.tap(find.text('AJAZZ 2.4G 8K').first);
      await t.pumpAndSettle();
      expect(commands, ['status']);
      expect(find.text('75%'), findsOneWidget);
      await t.tap(find.text('AJ199 MAX').first);
      await t.pumpAndSettle();
      expect(find.text('75%'), findsNothing);
      await cycle();
      expect(commands, ['status']);
      devices = [];
      await cycle();
      expect(find.text('Подключите мышь'), findsOneWidget);
      await t.tap(find.text('Открыть редактор'));
      await t.pumpAndSettle();
      expect(find.text('Открыть файл'), findsOneWidget);
      devices = [receiver];
      await cycle();
      expect(commands, ['status', 'telemetry', 'status']);
      expect(find.text('Применить DPI'), findsNothing);
      await t.tap(find.text('Параметры'));
      await t.pumpAndSettle();
      expect(find.text('Применить DPI'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'Other model behind a compatible receiver is identified without settings',
    (t) async {
      final calls = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(bridge, (call) async {
            if (call.method == 'devices') return [receiver];
            if (call.method == 'load') return null;
            calls.add(call.method);
            if (call.method == 'status') {
              return {
                'modelHint': 'AJ179 APEX',
                'radioID': 1852,
                'mouseError': 'Настройки этой модели пока недоступны.',
              };
            }
            if (call.method == 'telemetry') {
              return {'ready': true, 'charge': 63};
            }
            throw StateError(call.method);
          });
      await t.pumpWidget(const Control(initialLanguage: 'en'));
      await t.pumpAndSettle();
      await t.pump(const Duration(seconds: 5));
      await t.pumpAndSettle();
      expect(find.text('AJ179 APEX'), findsOneWidget);
      expect(
        find.text('Controls for this model are not available yet.'),
        findsOneWidget,
      );
      expect(find.text('Apply DPI'), findsNothing);
      expect(calls, ['status', 'telemetry']);
      await t.pumpWidget(const SizedBox());
    },
  );
}
