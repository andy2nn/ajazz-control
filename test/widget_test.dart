import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ajazz_control/main.dart';
import 'package:ajazz_control/profile.dart';

void main() {
  test('local profile round trip and bounds', () {
    final p = Profile(dpi: 3200, rate: 8000);
    expect(Profile.decode(jsonDecode(jsonEncode(p))).dpi, 3200);
    expect(
      () => Profile.decode({...p.toJson(), 'rate': 123}),
      throwsFormatException,
    );
  });
  testWidgets('refresh, profile, RTC consent and display', (t) async {
    final calls = <String>[];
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
          calls.add(call.method);
          if (call.method == 'status') {
            return {
              'charge': 72,
              'mouse': {
                'model': 1755,
                'profile': 0,
                'slot': 0,
                'rate': 1000,
                'dpi': 1200,
                'vertical': 1200,
                'levels': [1200, 1600],
                'token': 'sample',
              },
              'ready': true,
              'header': '00 00 48 01 00 01 02 00',
            };
          }
          if (call.method == 'pick') {
            return base64Decode(
              'R0lGODlhAQABAIAAAAAAAP///ywAAAAAAQABAAACAUwAOw==',
            );
          }
          return null;
        });
    await t.pumpWidget(const Control());
    await t.pumpAndSettle();
    expect(find.text('72%'), findsOneWidget);
    Future<void> tap(String label) async {
      final item = find.text(label).first;
      await t.ensureVisible(item);
      await t.tap(item);
      await t.pumpAndSettle();
    }

    await tap('Профили');
    await tap('Профиль 2');
    await tap('8000');
    await tap('Сохранить на Mac');
    expect(calls, contains('save'));
    await tap('Кнопки');
    expect(find.text('Левая'), findsOneWidget);
    await tap('Левый клик');
    await tap('Отключена');
    expect(find.text('Отключена'), findsOneWidget);
    await tap('Сбросить назначения');
    expect(find.text('Левый клик'), findsOneWidget);
    expect(find.text('Отключена'), findsNothing);
    await tap('Док-станция');
    await tap('Синхронизировать часы');
    await tap('Отмена');
    expect(calls, isNot(contains('syncClock')));
    await tap('Синхронизировать часы');
    await tap('Установить');
    expect(calls.where((s) => s == 'syncClock'), hasLength(1));
    await tap('Картинки и GIF');
    await t.ensureVisible(find.text('Открыть файл'));
    await t.tap(find.text('Открыть файл'));
    await t.pump();
    await t.runAsync(
      () async => Future<void>.delayed(const Duration(milliseconds: 150)),
    );
    await t.pumpAndSettle();
    expect(find.text('1 × 1 px'), findsOneWidget);
    await tap('Вписать');
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('disconnect', (t) async {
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
          if (call.method == 'status') {
            throw PlatformException(code: 'hid', message: 'Нет USB');
          }
          return null;
        });
    await t.pumpWidget(const Control());
    await t.pumpAndSettle();
    expect(find.text('Нет USB'), findsOneWidget);
  });
}
