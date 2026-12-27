import 'package:ajazz_control/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('charge polling, loss, return and Cmd+slot without writes', (
    t,
  ) async {
    final calls = <String>[];
    int reads = 0;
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
          if (call.method == 'load') return null;
          if (call.method == 'status') {
            return {
              'charge': reads == 0 ? 71 : 69,
              'ready': true,
              'mouse': {
                'profile': 0,
                'model': 1755,
                'slot': 2,
                'levels': [400, 800, 2300],
                'dpi': 2300,
                'vertical': 2300,
                'rate': 8000,
                'token': 'a',
              },
            };
          }
          if (call.method == 'telemetry') {
            reads++;
            if (reads == 2) return {'ready': false};
            if (reads == 3) {
              throw PlatformException(code: 'hid', message: 'Док отключён');
            }
            return {'charge': 70, 'ready': true};
          }
          throw StateError('unexpected write');
        });
    await t.pumpWidget(const Control());
    await t.pumpAndSettle();
    expect(find.text('71%'), findsOneWidget);
    Future<void> cycle() async {
      await t.pump(const Duration(seconds: 5));
      await t.pumpAndSettle();
    }

    await cycle();
    expect(find.text('70%'), findsOneWidget);
    await cycle();
    expect(find.text('70%'), findsNothing);
    await cycle();
    expect(find.text('Док отключён'), findsOneWidget);
    await cycle();
    expect(find.text('69%'), findsOneWidget);
    await t.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
    await t.sendKeyEvent(LogicalKeyboardKey.digit4);
    await t.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
    await t.pumpAndSettle();
    expect(find.text('На док • слот №4'), findsOneWidget);
    expect(calls.toSet(), {'load', 'status', 'telemetry'});
    await t.pumpWidget(const SizedBox());
  });
}
