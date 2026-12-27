import 'package:ajazz_control/style.dart';
import 'package:ajazz_control/main.dart';
import 'package:ajazz_control/language.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'devices_test.dart' show receiver, mockMouse;

void main() {
  test('All translations preserve positional parameters', () {
    for (final entry in translations.entries) {
      List<String> slots(String s) =>
          RegExp('@[1-3]').allMatches(s).map((m) => m[0]!).toList()..sort();
      for (final s in [entry.value.$1, entry.value.$2]) {
        expect(s.trim(), isNotEmpty);
        expect(slots(s), slots(entry.key), reason: entry.key);
        expect(RegExp('[а-яА-ЯёЁ]').hasMatch(s), isFalse, reason: entry.key);
      }
    }
  });
  testWidgets('Switch locale without losing drafts or changing the mouse', (
    t,
  ) async {
    final saved = <String>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(bridge, (call) async {
          switch (call.method) {
            case 'devices':
              return [receiver];
            case 'load':
              return null;
            case 'setLanguage':
              saved.add(call.arguments);
              return null;
            case 'status':
              return {'mouse': mockMouse, 'charge': 73, 'ready': true};
            case 'telemetry':
              return {'charge': 73, 'ready': true};
            default:
              throw StateError(call.method);
          }
        });
    await t.pumpWidget(const Control());
    await t.pumpAndSettle();
    Future<void> tap(Finder f) async {
      await t.ensureVisible(f);
      await t.tap(f);
      await t.pumpAndSettle();
    }

    Future<void> switchTo(String name) async {
      await tap(find.byKey(const ValueKey('language')));
      await tap(find.text(name));
    }

    void checkDialogActions() {
      final buttons = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byWidgetPredicate(
          (w) => w is TextButton || w is FilledButton,
        ),
      );
      expect(buttons, findsNWidgets(2));
      final cancel = t.getRect(buttons.first);
      final confirm = t.getRect(buttons.last);
      expect(cancel.size, actionSize);
      expect(confirm.size, actionSize);
      expect(confirm.top, cancel.top);
      expect(confirm.left - cancel.right, 8);
    }

    await tap(find.byTooltip('+50 DPI'));
    await switchTo('English');
    expect(find.text('Settings'), findsOneWidget);
    expect(
      t.widget<TextField>(find.byType(TextField)).controller!.text,
      '1250',
    );
    await tap(find.text('Apply DPI'));
    checkDialogActions();
    expect(find.text('Write to mouse'), findsOneWidget);
    expect(find.textContaining('Both axes of stage 1'), findsOneWidget);
    await tap(find.text('Cancel'));
    await switchTo('简体中文');
    await tap(find.text('应用 DPI'));
    checkDialogActions();
    expect(find.text('写入鼠标'), findsOneWidget);
    expect(find.textContaining('档位 1 的 X 和 Y 轴'), findsOneWidget);
    await tap(find.text('取消'));
    expect(
      t
          .element(find.byType(Dashboard))
          .failure('Обрыв на пакете 10 из 586. Ошибка кадров'),
      '传输在第 10 个包中断，共 586 个包。图片帧错误',
    );
    await switchTo('Русский');
    expect(find.text('Применить DPI'), findsOneWidget);
    expect(saved, ['en', 'zh', 'ru']);
    await t.pumpWidget(const SizedBox());
  });
}
