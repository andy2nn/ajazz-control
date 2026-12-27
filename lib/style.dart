import 'package:flutter/cupertino.dart' show CupertinoIcons;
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
// Keep action geometry independent of the platform's default visual density,
// icon presence, translation and enabled state.
const controlHeight = 34.0;
const actionWidth = 188.0;
const controlCorners = BorderRadius.all(Radius.circular(8));
const controlShape = RoundedRectangleBorder(borderRadius: controlCorners);
const actionSize = Size(actionWidth, controlHeight);
const iconSize = Size.square(controlHeight);
const secondaryFill = Color(0xff33383e);
const secondaryBorder = Color(0xff464c53);

class DesktopMenu extends StatelessWidget {
  const DesktopMenu({
    super.key,
    required this.label,
    required this.tooltip,
    required this.itemBuilder,
    required this.onSelected,
    this.onOpened,
    this.leading,
    this.width = actionWidth,
    this.position = PopupMenuPosition.under,
  });
  final String label, tooltip;
  final Widget? leading;
  final double? width;
  final PopupMenuItemBuilder<String> itemBuilder;
  final ValueChanged<String> onSelected;
  final VoidCallback? onOpened;
  final PopupMenuPosition position;

  @override
  Widget build(BuildContext context) => Material(
    color: secondaryFill,
    shape: const RoundedRectangleBorder(
      side: BorderSide(color: secondaryBorder),
      borderRadius: controlCorners,
    ),
    child: PopupMenuButton<String>(
      tooltip: tooltip,
      borderRadius: controlCorners,
      position: position,
      onSelected: onSelected,
      onOpened: onOpened,
      itemBuilder: itemBuilder,
      child: SizedBox(
        width: width,
        height: controlHeight,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11),
          child: Row(
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: 9)],
              Expanded(
                child: Text(
                  label,
                  style: smallText.copyWith(color: snow),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const Icon(
                CupertinoIcons.chevron_up_chevron_down,
                size: 12,
                color: snow,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class ActionRow extends StatelessWidget {
  const ActionRow(
    this.children, {
    super.key,
    this.alignment = WrapAlignment.end,
  });
  final List<Widget> children;
  final WrapAlignment alignment;
  @override
  Widget build(BuildContext context) =>
      Wrap(alignment: alignment, spacing: 8, runSpacing: 8, children: children);
}

ButtonStyle desktopButton(
  String family, {
  bool primary = false,
  bool icon = false,
}) {
  final size = icon ? iconSize : actionSize;
  return ButtonStyle(
    visualDensity: VisualDensity.standard,
    fixedSize: WidgetStatePropertyAll(size),
    minimumSize: WidgetStatePropertyAll(size),
    maximumSize: WidgetStatePropertyAll(size),
    padding: WidgetStatePropertyAll(
      EdgeInsets.symmetric(horizontal: icon ? 0 : 10),
    ),
    alignment: Alignment.center,
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    textStyle: WidgetStatePropertyAll(
      smallText.copyWith(
        fontFamily: family,
        fontFamilyFallback: cjkFallback,
        fontWeight: FontWeight.w600,
        height: 1.2,
      ),
    ),
    foregroundBuilder: icon
        ? null
        : (context, states, child) =>
              FittedBox(fit: BoxFit.scaleDown, child: child),
    foregroundColor: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.disabled)
          ? const Color(0xff959da7)
          : primary
          ? ink
          : snow,
    ),
    backgroundColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.disabled)) return const Color(0xff282c31);
      if (states.contains(WidgetState.pressed)) {
        return primary ? const Color(0xff35cabb) : const Color(0xff24292f);
      }
      if (states.contains(WidgetState.hovered)) {
        return primary ? const Color(0xff74f0e5) : const Color(0xff424951);
      }
      return primary ? aqua : secondaryFill;
    }),
    side: WidgetStateProperty.resolveWith(
      (states) => BorderSide(
        color: states.contains(WidgetState.focused)
            ? (primary ? snow : aqua)
            : states.contains(WidgetState.disabled)
            ? line
            : primary
            ? Colors.transparent
            : states.contains(WidgetState.hovered)
            ? const Color(0xff606a74)
            : secondaryBorder,
      ),
    ),
    shape: const WidgetStatePropertyAll(controlShape),
    overlayColor: const WidgetStatePropertyAll(Colors.transparent),
    animationDuration: const Duration(milliseconds: 110),
    iconSize: const WidgetStatePropertyAll(16),
    elevation: const WidgetStatePropertyAll(0),
  );
}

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
    textButtonTheme: TextButtonThemeData(style: desktopButton(family)),
    iconButtonTheme: IconButtonThemeData(
      style: desktopButton(family, icon: true),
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

double panelInset(BuildContext context) =>
    MediaQuery.sizeOf(context).width < 900 ? 14 : 18;

class Panel extends StatelessWidget {
  const Panel(this.children, {super.key, this.gap = 12});
  final List<Widget> children;
  final double gap;
  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(panelInset(context)),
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
      height: controlHeight,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: const Color(0xff121417),
        borderRadius: controlCorners,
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
                  height: controlHeight - 6,
                  decoration: BoxDecoration(
                    color: selected == i
                        ? const Color(0xff344749)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(
                      color: selected == i
                          ? const Color(0x3350e6d9)
                          : Colors.transparent,
                    ),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(5),
                      hoverColor: Colors.white10,
                      focusColor: aqua.withValues(alpha: .17),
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
