import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ajazz_control/main.dart';
import 'package:ajazz_control/style.dart';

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
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          bridge,
          (call) async => call.method != 'status'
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
    await t.pumpWidget(RepaintBoundary(key: key, child: const Control()));
    await t.pumpAndSettle();
    for (final size in [const Size(1080, 720), const Size(720, 500)]) {
      t.view.physicalSize = size;
      await t.pumpAndSettle();
      for (final tab in ['Параметры', 'Кнопки', 'Профили', 'Док-станция']) {
        await t.tap(find.text(tab));
        await t.pumpAndSettle();
        final b =
            key.currentContext!.findRenderObject() as RenderRepaintBoundary;
        await t.runAsync(() async {
          final img = await b.toImage();
          File('build/${size.width.toInt()}-$tab.png').writeAsBytesSync(
            (await img.toByteData(
              format: ui.ImageByteFormat.png,
            ))!.buffer.asUint8List(),
          );
          img.dispose();
        });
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
