import 'language.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'style.dart';
import 'profile.dart';

class MouseArt extends StatelessWidget {
  const MouseArt({super.key, this.active, this.choose});
  final int? active;
  final ValueChanged<int>? choose;
  static const points = [
    Offset(75, 84),
    Offset(165, 84),
    Offset(120, 72),
    Offset(18, 175),
    Offset(20, 123),
    Offset(120, 139),
  ];
  @override
  Widget build(BuildContext context) => Center(
    child: FittedBox(
      child: Transform.rotate(
        angle: choose == null ? .20 : 0,
        child: SizedBox(
          width: 240,
          height: 366,
          child: Stack(
            children: [
              const Positioned.fill(
                child: CustomPaint(painter: ShellPainter()),
              ),
              if (choose != null)
                for (int i = 0; i < points.length; i++)
                  Positioned(
                    left: points[i].dx - 15,
                    top: points[i].dy - 15,
                    child: Tooltip(
                      message: context.tr(buttons[i]),
                      child: Material(
                        color: active == i ? aqua : ink,
                        shape: const CircleBorder(
                          side: BorderSide(color: aqua, width: 1.3),
                        ),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => choose!(i),
                          child: SizedBox.square(
                            dimension: 30,
                            child: Center(
                              child: Text(
                                '${i + 1}',
                                style: digits.copyWith(
                                  color: active == i ? ink : aqua,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
            ],
          ),
        ),
      ),
    ),
  );
}

class ShellPainter extends CustomPainter {
  const ShellPainter();
  @override
  void paint(Canvas c, Size s) {
    final shell = Path()
      ..moveTo(120, 10)
      ..cubicTo(174, 10, 208, 3, 215, 36)
      ..cubicTo(224, 90, 207, 146, 219, 205)
      ..cubicTo(244, 315, 201, 356, 120, 357)
      ..cubicTo(37, 357, -3, 310, 21, 205)
      ..cubicTo(32, 148, 13, 87, 24, 36)
      ..cubicTo(31, 3, 66, 10, 120, 10)
      ..close();
    Paint paint(int color) => Paint()..color = Color(color);
    Paint shine(
      Rect rect,
      List<int> colors, {
      Alignment end = Alignment.centerRight,
    }) => Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: end,
        colors: colors.map(Color.new).toList(),
      ).createShader(rect);
    c.drawPath(
      shell,
      Paint()
        ..color = aqua.withValues(alpha: .22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 27),
    );
    c.drawPath(
      shell.shift(const Offset(2, 9)),
      paint(0xff020709)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
    );
    c.drawPath(
      shell,
      shine(shell.getBounds(), [
        0xff1a767c,
        0xff12171b,
        0xff282e34,
        0xff17191c,
        0xff090b0e,
        0xff214349,
      ]),
    );
    c.drawPath(
      shell,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xffe6f4f4), Color(0xff1e2d36), aqua],
        ).createShader(shell.getBounds()),
    );
    final top = Path()
      ..moveTo(120, 13)
      ..cubicTo(190, 13, 207, 3, 210, 41)
      ..cubicTo(215, 105, 192, 132, 212, 222)
      ..cubicTo(232, 304, 189, 350, 120, 350)
      ..cubicTo(47, 350, 9, 304, 28, 222)
      ..cubicTo(46, 132, 25, 105, 30, 41)
      ..cubicTo(32, 4, 50, 13, 120, 13)
      ..close();
    c.drawPath(
      top,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-.22, -.27),
          radius: .79,
          colors: [
            Color(0xff58616a),
            Color(0xff383f48),
            Color(0xff20252b),
            Color(0xff11151b),
          ],
        ).createShader(top.getBounds()),
    );
    c.save();
    c.clipPath(top);
    final rng = math.Random(24);
    final dust = paint(0x10ffffff);
    for (int i = 0; i < 9500; i++) {
      c.drawCircle(
        Offset(rng.nextDouble() * 240, rng.nextDouble() * 366),
        .38,
        dust,
      );
    }
    for (final side in [false, true]) {
      c.save();
      if (side) {
        c.translate(240, 0);
        c.scale(-1, 1);
      }
      final key = Path()
        ..moveTo(118, 7)
        ..lineTo(118, 39)
        ..quadraticBezierTo(101, 39, 103, 63)
        ..lineTo(108, 150)
        ..quadraticBezierTo(84, 148, 24, 127)
        ..lineTo(24, 5)
        ..close();
      c.drawPath(
        key,
        shine(
          key.getBounds(),
          side
              ? [0xff22272f, 0xff444b54, 0xff333941]
              : [0xff58636d, 0xff424a53, 0xff505861],
        ),
      );
      c.drawPath(
        key,
        paint(0xff090d11)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      c.restore();
    }
    c.restore();
    c.drawPath(
      top,
      paint(0x50cde7ee)
        ..style = PaintingStyle.stroke
        ..strokeWidth = .7,
    );
    void box(double x, double y, double w, double h, double radius, Paint p) =>
        c.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, w, h),
            Radius.circular(radius),
          ),
          p,
        );
    box(106, 39, 28, 77, 13, paint(0xff090e13));
    box(
      108,
      47,
      24,
      59,
      9,
      shine(const Rect.fromLTWH(108, 47, 24, 59), [
        0xff272c31,
        0xff919ba1,
        0xff34383e,
        0xff111417,
      ]),
    );
    for (int j = 0; j < 14; j++) {
      box(112, 50 + j * 3.8, 16, 2, 1, paint(0xff151b21));
    }
    for (final x in [109.0, 130.0]) {
      box(x, 54, 1.2, 45, 1, paint(0xff46ebec));
    }
    box(113, 125, 14, 25, 6, paint(0xff0e1114));
    box(115, 127, 10, 21, 5, paint(0xff323943));
    for (final y in [101.0, 150.0]) {
      box(17, y, 10, 44, 4, paint(0xff030608));
      box(18, y + 2, 6, 39, 3, paint(0xff49525a));
    }
    c.save();
    c.translate(101, 272);
    c.scale(.38);
    const Emblem().paint(c, const Size.square(100));
    c.restore();
  }

  @override
  bool shouldRepaint(ShellPainter oldDelegate) => false;
}

class Halo extends CustomPainter {
  const Halo();
  @override
  void paint(Canvas c, Size size) {
    final mid = size.center(Offset.zero), r = size.shortestSide * .43;
    c.drawCircle(
      mid,
      r * 1.6,
      Paint()
        ..shader = RadialGradient(
          colors: [aqua.withValues(alpha: .12), aqua.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: mid, radius: r * 1.6)),
    );
    for (final factor in [.8, 1.0, 1.2]) {
      c.drawCircle(
        mid,
        r * factor,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = aqua.withValues(alpha: .09),
      );
    }
    for (int i = 0; i < 96; i++) {
      final a = i * math.pi / 48;
      c.drawLine(
        mid + Offset.fromDirection(a, r),
        mid + Offset.fromDirection(a, r + (i % 8 == 0 ? 7 : 3)),
        Paint()..color = aqua.withValues(alpha: i % 8 == 0 ? .48 : .16),
      );
    }
  }

  @override
  bool shouldRepaint(Halo oldDelegate) => false;
}
