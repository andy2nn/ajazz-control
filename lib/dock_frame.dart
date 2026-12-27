import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class Artwork {
  final List<ui.Image> frames = [];
  final List<int> times = [];
  final int width, height;
  Artwork(this.width, this.height);
  void dispose() {
    for (final f in frames) {
      f.dispose();
    }
  }

  static Future<Artwork> decode(Uint8List data) async {
    if (data.isEmpty || data.length > 16 * 1024 * 1024) {
      throw const FormatException('Файл должен быть не больше 16 МБ');
    }
    final buffer = await ui.ImmutableBuffer.fromUint8List(data);
    try {
      final d = await ui.ImageDescriptor.encoded(buffer);
      try {
        if (d.width * d.height > 16000000) {
          throw const FormatException('Максимальный размер — 16 Мп');
        }
        final result = Artwork(d.width, d.height);
        final codec = await d.instantiateCodec(
          targetWidth: d.width >= d.height && d.width > 512 ? 512 : null,
          targetHeight: d.height > d.width && d.height > 512 ? 512 : null,
        );
        try {
          if (codec.frameCount > 120) {
            throw const FormatException('Выберите анимацию до 120 кадров');
          }
          for (int i = 0; i < codec.frameCount; i++) {
            final frame = await codec.getNextFrame();
            result.frames.add(frame.image);
            result.times.add(frame.duration.inMilliseconds.clamp(20, 655350));
          }
          return result;
        } catch (_) {
          result.dispose();
          rethrow;
        } finally {
          codec.dispose();
        }
      } finally {
        d.dispose();
      }
    } finally {
      buffer.dispose();
    }
  }
}

class Face extends CustomPainter {
  final ui.Image? image;
  final Offset shift;
  final double zoom;
  final bool cover;
  Face({
    this.image,
    this.shift = Offset.zero,
    this.zoom = 1,
    this.cover = true,
  });
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 128, size.height / 128);
    const square = Rect.fromLTWH(0, 0, 128, 128);
    canvas.clipRect(square);
    canvas.drawColor(Colors.black, BlendMode.src);
    final bg = image;
    if (bg != null) {
      final raw = Size(bg.width.toDouble(), bg.height.toDouble());
      final dest = applyBoxFit(
        cover ? BoxFit.cover : BoxFit.contain,
        raw,
        square.size,
      );
      final scale = zoom * dest.destination.width / dest.source.width;
      canvas.drawImageRect(
        bg,
        Offset.zero & raw,
        Rect.fromCenter(
          center: square.center + shift,
          width: raw.width * scale,
          height: raw.height * scale,
        ),
        Paint()..filterQuality = FilterQuality.medium,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(Face old) => true;
  Future<Uint8List> rgba() async {
    final recorder = ui.PictureRecorder();
    paint(Canvas(recorder), const Size.square(128));
    final picture = recorder.endRecording();
    try {
      final bitmap = await picture.toImage(128, 128);
      try {
        return (await bitmap.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!.buffer.asUint8List();
      } finally {
        bitmap.dispose();
      }
    } finally {
      picture.dispose();
    }
  }
}
