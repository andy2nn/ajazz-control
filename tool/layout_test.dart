import '../test/bundled_notices.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ajazz_control/main.dart';
import 'package:ajazz_control/style.dart';
import 'package:ajazz_control/language.dart';

void main() {
  withBundledNotices();
  testWidgets('Desktop layout snapshots', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(1080, 720);
    final key = GlobalKey();
    await t.runAsync(() async {
      final icons = FontLoader('MaterialIcons')
        ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
      await icons.load();
      final bytes = File('/System/Library/Fonts/SFNS.ttf').readAsBytesSync();
      final cjk = File('/System/Library/Fonts/Hiragino Sans GB.ttc');
      final chinese = FontLoader('PingFang SC')
        ..addFont(Future.value(ByteData.sublistView(cjk.readAsBytesSync())));
      await chinese.load();
      for (final name in [
        'Roboto',
        '.AppleSystemUIFont',
        '.SF UI Text',
        '.SF UI Display',
      ]) {
        final loader = FontLoader(name)
          ..addFont(Future.value(ByteData.sublistView(bytes)));
        await loader.load();
      }
    });
    await t.runAsync(() async {
      final icons = FontLoader('packages/cupertino_icons/CupertinoIcons')
        ..addFont(
          rootBundle.load('packages/cupertino_icons/assets/CupertinoIcons.ttf'),
        );
      await icons.load();
    });
    bool online = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          bridge,
          (call) async => call.method == 'devices'
              ? (online
                    ? [
                        {
                          'id': 'dock',
                          'pair': '3151:5007',
                          'name': 'AJAZZ 2.4G 8K',
                          'transport': 'USB',
                          'supported': true,
                        },
                      ]
                    : [])
              : call.method != 'status'
              ? null
              : {
                  'mouse': {
                    'profile': 0,
                    'model': 1755,
                    'dpi': 2300,
                    'vertical': 2300,
                    'slot': 2,
                    'levels': [400, 800, 2300, 1600, 2400, 3200, 6250, 42000],
                    'rate': 8000,
                    'liftCode': 1,
                    'token': 'sample',
                  },
                  'ready': true,
                  'charge': 69,
                },
        );
    for (final code in ['ru', 'en', 'zh']) {
      await t.pumpWidget(
        RepaintBoundary(
          key: key,
          child: Control(key: ValueKey(code), initialLanguage: code),
        ),
      );
      await t.pumpAndSettle();
      final ctx = t.element(find.byType(Dashboard));
      String translated(String key) => ctx.tr(key);
      for (final size in [const Size(1080, 720), const Size(720, 500)]) {
        t.view.physicalSize = size;
        await t.pumpAndSettle();
        for (final tab in [
          'Параметры',
          'Кнопки',
          'Профили',
          'Док-станция',
          'Картинки и GIF',
          'Офлайн',
          'Лицензии',
        ]) {
          final notices = tab == 'Лицензии';
          online = !notices && tab != 'Офлайн';
          if (tab == 'Параметры' || tab == 'Офлайн') {
            await t.tap(find.byTooltip(translated('Обновить  ⌘R')));
            await t.pumpAndSettle();
          }
          if (notices) {
            await t.tap(find.byTooltip(translated(tab)));
            await t.pump();
            await t.pumpAndSettle();
            expect(find.text('Flutter'), findsWidgets);
            expect(find.text(translated(tab)), findsOneWidget);
            await t.tap(find.text('Material Icons'));
          } else if (tab == 'Док-станция') {
            await t.tap(find.text(translated(tab)));
            await t.pumpAndSettle();
            await t.tap(find.text(translated('Штатные страницы')));
          } else {
            await t.tap(find.text(translated(online ? tab : 'Параметры')));
          }
          await t.pumpAndSettle();
          if (tab == 'Кнопки') {
            final menus = find.byWidgetPredicate(
              (w) => w is DesktopMenu && w.width != null,
            );
            expect(menus, findsNWidgets(6));
            final save = t.getRect(find.byType(FilledButton));
            for (var i = 0; i < 6; i++) {
              final menu = t.getRect(menus.at(i));
              expect(menu.size, actionSize);
              expect(menu.right, save.right);
            }
          }
          // Validate actual layout constraints, including inherited desktop density.
          for (final element
              in find
                  .byWidgetPredicate(
                    (w) =>
                        w is FilledButton ||
                        w is OutlinedButton ||
                        w is TextButton ||
                        w is IconButton,
                  )
                  .evaluate()) {
            final button = element.widget;
            final bounds = (element.renderObject! as RenderBox).size;
            final expected = button is IconButton ? iconSize : actionSize;
            expect(bounds, expected, reason: '$code $tab • $button');
            for (final box
                in find
                    .descendant(
                      of: find.byWidget(button),
                      matching: find.byType(FittedBox),
                    )
                    .evaluate()) {
              final fitted = box.renderObject! as RenderFittedBox;
              expect(
                fitted.child!.size.width,
                lessThanOrEqualTo(fitted.size.width * 1.04),
                reason: '$code $tab • $button',
              );
            }
          }
          if (code != 'ru') {
            for (final node in t.widgetList<Text>(find.byType(Text))) {
              final label = node.data ?? '';
              if (!languageNames.values.contains(label)) {
                expect(
                  label,
                  isNot(matches(RegExp('[а-яА-ЯёЁ]|@[123]'))),
                  reason: '$code $tab • $label',
                );
              }
            }
          }
          final b =
              key.currentContext!.findRenderObject() as RenderRepaintBoundary;
          await t.runAsync(() async {
            final img = await b.toImage();
            File(
              'build/${code == 'ru' ? '' : '$code-'}${size.width.toInt()}-$tab.png',
            ).writeAsBytesSync(
              (await img.toByteData(
                format: ui.ImageByteFormat.png,
              ))!.buffer.asUint8List(),
            );
            img.dispose();
          });
          if (notices) {
            expect(
              find.textContaining('Copyright 2019 Google LLC.'),
              findsOneWidget,
            );
            final search = find.byType(TextField);
            await t.enterText(search, 'MaterialIcons');
            await t.pumpAndSettle();
            expect(find.text('CC BY 4.0'), findsOneWidget);
            expect(find.text('Apache License 2.0'), findsOneWidget);
            await t.tap(find.text('CC BY 4.0'));
            await t.pumpAndSettle();
            expect(
              find.textContaining('Attribution 4.0 International'),
              findsOneWidget,
            );
            await t.tap(find.text('Apache License 2.0'));
            await t.pumpAndSettle();
            expect(
              find.textContaining('END OF TERMS AND CONDITIONS'),
              findsOneWidget,
            );
            await t.enterText(search, 'cupertino_icons');
            await t.pumpAndSettle();
            expect(find.textContaining('Vladimir Kharlampidi'), findsOneWidget);
            await t.enterText(search, 'VECTOR_math');
            await t.pumpAndSettle();
            expect(find.text('vector_math'), findsNWidgets(2));
            await t.enterText(search, 'no_match_test');
            await t.pumpAndSettle();
            expect(find.text(translated('Нет совпадений')), findsOneWidget);
            await t.tap(find.byTooltip(translated('Очистить поиск')));
            await t.pumpAndSettle();
            expect(find.text('Flutter'), findsNWidgets(2));
            await t.tap(find.byTooltip(translated('Закрыть')));
            await t.pumpAndSettle();
            expect(find.text(translated(tab)), findsNothing);
          }
        }
      }
    }
    await t.runAsync(() async {
      for (final side in [16, 32, 64, 128, 256, 512, 1024]) {
        final rec = ui.PictureRecorder();
        final c = Canvas(rec);
        final s = side.toDouble();
        c.scale(s / 100, s / 100);
        final bounds = RRect.fromRectAndRadius(
          const Rect.fromLTWH(8, 8, 84, 84),
          const Radius.circular(19),
        );
        c.drawRRect(
          bounds,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xff2f454d), Color(0xff090e15)],
            ).createShader(bounds.outerRect),
        );
        c.drawRRect(
          bounds,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = const Color(0xff47616a),
        );
        c.translate(19, 16);
        const Emblem().paint(c, const Size(62, 62));
        final image = await rec.endRecording().toImage(side, side);
        File('build/app_icon_$side.png').writeAsBytesSync(
          (await image.toByteData(
            format: ui.ImageByteFormat.png,
          ))!.buffer.asUint8List(),
        );
        image.dispose();
      }
    });
  });
}
