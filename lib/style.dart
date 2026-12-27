import 'package:flutter/material.dart';

const aqua = Color(0xff50e6d9),
    ink = Color(0xff101215),
    surface = Color(0xff1d2024),
    line = Color(0xff33373d),
    muted = Color(0xffa0a9b2),
    snow = Color(0xfff0f3f5);
const caption = TextStyle(color: muted, fontSize: 13, height: 1.4);
const eyebrow = TextStyle(
  color: muted,
  fontSize: 10.5,
  fontWeight: FontWeight.w600,
  letterSpacing: 1.2,
);
const digits = TextStyle(
  fontFeatures: [FontFeature.tabularFigures()],
  fontWeight: FontWeight.w600,
);
const cjkFallback = ['PingFang SC', 'Hiragino Sans GB', 'Heiti SC'];
const smallText = TextStyle(
  fontWeight: FontWeight.w500,
  fontSize: 13,
  letterSpacing: -.1,
);
final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(7));
ButtonStyle desktopButton(
  String family, {
  bool primary = false,
  bool quiet = false,
}) => ButtonStyle(
  visualDensity: VisualDensity.standard,
  minimumSize: const WidgetStatePropertyAll(Size(28, 30)),
  padding: const WidgetStatePropertyAll(
    EdgeInsets.symmetric(horizontal: 13, vertical: 7),
  ),
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  textStyle: WidgetStatePropertyAll(
    smallText.copyWith(
      fontFamily: family,
      fontFamilyFallback: cjkFallback,
      fontWeight: primary ? FontWeight.w600 : FontWeight.w500,
    ),
  ),
  foregroundColor: WidgetStateProperty.resolveWith(
    (states) => states.contains(WidgetState.disabled)
        ? const Color(0xff7f878f)
        : primary
        ? ink
        : quiet
        ? aqua
        : snow,
  ),
  backgroundColor: WidgetStateProperty.resolveWith(
    (states) => quiet
        ? Colors.transparent
        : states.contains(WidgetState.disabled)
        ? const Color(0xff292d31)
        : primary
        ? aqua
        : const Color(0xff34383e),
  ),
  overlayColor: WidgetStateProperty.resolveWith(
    (s) => s.contains(WidgetState.pressed)
        ? Colors.black12
        : s.contains(WidgetState.hovered) || s.contains(WidgetState.focused)
        ? Colors.white10
        : Colors.transparent,
  ),
  side: WidgetStateProperty.resolveWith(
    (s) => s.contains(WidgetState.focused)
        ? const BorderSide(color: Colors.white70)
        : quiet || primary
        ? BorderSide.none
        : const BorderSide(color: Color(0x18ffffff)),
  ),
  shape: WidgetStatePropertyAll(shape),
  iconSize: const WidgetStatePropertyAll(16),
  elevation: const WidgetStatePropertyAll(0),
);
final theme = desktopTheme(false);
final chineseTheme = desktopTheme(true);
ThemeData desktopTheme(bool chinese) {
  final family = chinese ? 'PingFang SC' : '.AppleSystemUIFont';
  final label = smallText.copyWith(
    fontFamily: family,
    fontFamilyFallback: cjkFallback,
  );
  return ThemeData(
    brightness: Brightness.dark,
    fontFamily: family,
    fontFamilyFallback: cjkFallback,
    platform: TargetPlatform.macOS,
    scaffoldBackgroundColor: ink,
    colorScheme: const ColorScheme.dark(
      primary: aqua,
      onPrimary: ink,
      surface: surface,
      onSurface: snow,
      outline: line,
      secondary: aqua,
    ),
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    hoverColor: Colors.white.withValues(alpha: .055),
    dividerColor: line,
    dividerTheme: const DividerThemeData(color: line, space: 1),
    sliderTheme: const SliderThemeData(
      trackHeight: 3,
      thumbColor: snow,
      thumbShape: RoundSliderThumbShape(enabledThumbRadius: 7, elevation: 2),
      overlayShape: RoundSliderOverlayShape(overlayRadius: 11),
      inactiveTrackColor: Color(0xff41464e),
      trackShape: RoundedRectSliderTrackShape(),
      showValueIndicator: ShowValueIndicator.never,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: desktopButton(family, primary: true),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(style: desktopButton(family)),
    textButtonTheme: TextButtonThemeData(
      style: desktopButton(family, quiet: true),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        minimumSize: const Size(30, 30),
        padding: const EdgeInsets.all(6),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        foregroundColor: snow,
        shape: shape,
        hoverColor: Colors.white10,
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: const Color(0xff303338),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(9),
        side: const BorderSide(color: Color(0x24ffffff)),
      ),
      textStyle: label,
    ),
    tooltipTheme: TooltipThemeData(
      waitDuration: const Duration(milliseconds: 450),
      textStyle: label.copyWith(color: snow, fontSize: 12),
      decoration: BoxDecoration(
        color: const Color(0xff35383e),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: Colors.white12),
      ),
    ),
    dialogTheme: DialogThemeData(
      titleTextStyle: TextStyle(
        fontFamily: family,
        fontFamilyFallback: cjkFallback,
        color: snow,
        fontSize: 18,
        fontWeight: FontWeight.w600,
        letterSpacing: -.4,
      ),
      contentTextStyle: caption.copyWith(
        fontFamily: family,
        fontFamilyFallback: cjkFallback,
        color: const Color(0xffccd1d6),
        fontSize: 14,
      ),
      constraints: const BoxConstraints(maxWidth: 460),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0x20ffffff)),
      ),
      backgroundColor: const Color(0xff25292e),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      width: 360,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(9),
        side: const BorderSide(color: Colors.white12),
      ),
      backgroundColor: const Color(0xff30353c),
      contentTextStyle: label.copyWith(color: snow),
    ),
  );
}

class Panel extends StatelessWidget {
  const Panel(this.children, {super.key, this.gap = 12});
  final List<Widget> children;
  final double gap;
  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(MediaQuery.sizeOf(context).width < 900 ? 14 : 18),
    decoration: BoxDecoration(
      color: surface,
      borderRadius: BorderRadius.circular(13),
      border: Border.all(color: const Color(0xff2e3237)),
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
    Icon(icon, size: 17, color: aqua),
    const SizedBox(width: 8),
    Expanded(
      child: Text(
        name,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 15,
          letterSpacing: -.2,
        ),
      ),
    ),
    ?end,
  ],
);
Widget segments(List<String> labels, int selected, ValueChanged<int> pick) =>
    Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: const Color(0xff121417),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: const Color(0xff30343a)),
      ),
      child: Row(
        children: [
          for (int i = 0; i < labels.length; i++)
            Expanded(
              child: Semantics(
                selected: selected == i,
                button: true,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 140),
                  height: 29,
                  decoration: BoxDecoration(
                    color: selected == i
                        ? const Color(0xff344749)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: selected == i
                          ? const Color(0x3350e6d9)
                          : Colors.transparent,
                    ),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(6),
                      onTap: () => pick(i),
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              labels[i],
                              style: smallText.copyWith(
                                fontWeight: selected == i
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: selected == i
                                    ? aqua
                                    : const Color(0xffc7cdd3),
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
      ),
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
