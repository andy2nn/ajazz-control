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
        ]) {
          online = tab != 'Офлайн';
          if (tab == 'Параметры' || !online) {
            await t.tap(find.byTooltip(translated('Обновить  ⌘R')));
            await t.pumpAndSettle();
          }
          if (tab == 'Док-станция') {
            await t.tap(find.text(translated(tab)));
            await t.pumpAndSettle();
            await t.tap(find.text(translated('Штатные страницы')));
          } else {
            await t.tap(find.text(translated(online ? tab : 'Параметры')));
          }
          await t.pumpAndSettle();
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
