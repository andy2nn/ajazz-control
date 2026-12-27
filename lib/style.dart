import 'package:flutter/material.dart';

const aqua = Color(0xff35e2e0),
    ink = Color(0xff0c1014),
    surface = Color(0xff191e24),
    line = Color(0xff2b323a),
    muted = Color(0xffa3afba);
const caption = TextStyle(color: muted, fontSize: 13, height: 1.4);
const eyebrow = TextStyle(
  color: muted,
  fontSize: 11,
  fontWeight: FontWeight.w600,
  letterSpacing: 1.4,
);
const digits = TextStyle(
  fontFeatures: [FontFeature.tabularFigures()],
  fontWeight: FontWeight.w600,
);
final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(8));
final theme = ThemeData(
  brightness: Brightness.dark,
  scaffoldBackgroundColor: ink,
  colorScheme: const ColorScheme.dark(
    primary: aqua,
    onPrimary: ink,
    surface: surface,
    onSurface: Color(0xffeff5fb),
    outline: line,
    secondary: aqua,
  ),
  splashFactory: NoSplash.splashFactory,
  dividerColor: line,
  dividerTheme: const DividerThemeData(color: line, space: 1),
  sliderTheme: const SliderThemeData(
    trackHeight: 4,
    thumbShape: RoundSliderThumbShape(enabledThumbRadius: 7),
    overlayShape: RoundSliderOverlayShape(overlayRadius: 16),
    inactiveTrackColor: Color(0xff39444f),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      shape: shape,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      minimumSize: const Size(64, 39),
      textStyle: const TextStyle(
        fontFamily: '.AppleSystemUIFont',
        fontWeight: FontWeight.w600,
        fontSize: 13,
      ),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      shape: shape,
      side: const BorderSide(color: Color(0xff43515d)),
    ),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(shape: shape),
  ),
  dialogTheme: DialogThemeData(
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
    backgroundColor: surface,
  ),
  snackBarTheme: const SnackBarThemeData(
    behavior: SnackBarBehavior.floating,
    width: 360,
    backgroundColor: Color(0xff34434e),
    contentTextStyle: TextStyle(color: Colors.white),
  ),
);

class Panel extends StatelessWidget {
  const Panel(this.children, {super.key, this.gap = 16});
  final List<Widget> children;
  final double gap;
  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(MediaQuery.sizeOf(context).width < 900 ? 16 : 22),
    decoration: BoxDecoration(
      color: surface,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: line),
    ),
    child: Column(
      spacing: gap,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}

Widget section(IconData icon, String name, {Widget? end}) => Row(
  children: [
    Icon(icon, size: 21, color: aqua),
    const SizedBox(width: 10),
    Expanded(
      child: Text(
        name,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 18,
          letterSpacing: -.3,
        ),
      ),
    ),
    ?end,
  ],
);

Widget segments(List<String> labels, int selected, ValueChanged<int> pick) =>
    Row(
      children: [
        for (int i = 0; i < labels.length; i++)
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: i == labels.length - 1 ? 0 : 4),
              child: Semantics(
                selected: selected == i,
                button: true,
                child: Material(
                  color: selected == i ? aqua.withValues(alpha: .11) : ink,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(7),
                    side: BorderSide(color: selected == i ? aqua : line),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(7),
                    onTap: () => pick(i),
                    child: SizedBox(
                      height: 42,
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            labels[i],
                            style: digits.copyWith(
                              fontSize: 13,
                              color: selected == i ? aqua : Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );

class Emblem extends CustomPainter {
  const Emblem();
  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 100, s.height / 100);
    final p = Paint()..color = aqua;
    c.drawPath(
      Path()
        ..moveTo(1, 86)
        ..lineTo(44, 13)
        ..lineTo(65, 13)
        ..lineTo(23, 86)
        ..close(),
      p,
    );
    c.drawPath(
      Path()
        ..moveTo(43, 86)
        ..lineTo(55, 66)
        ..lineTo(67, 66)
        ..lineTo(58, 50)
        ..lineTo(69, 31)
        ..lineTo(100, 86)
        ..close(),
      p,
    );
  }

  @override
  bool shouldRepaint(Emblem oldDelegate) => false;
}
