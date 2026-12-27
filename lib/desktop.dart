import 'language.dart';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'style.dart';
import 'hardware.dart';

const release = '1.6.0';

class FoundMouse {
  final String id, name, pair, transport, family;
  final bool supported, tentative, ambiguous;
  FoundMouse(Map row)
    : id = row['id'],
      name = row['name'],
      pair = row['pair'],
      transport = row['transport'],
      family = row['family'] ?? '',
      supported = row['supported'] == true,
      tentative = row['tentative'] == true,
      ambiguous = row['ambiguous'] == true;
  String get link => transport.isEmpty ? 'HID' : transport;
  String get label => tentative
      ? 'Возможно AJAZZ'
      : supported
      ? 'Ресивер'
      : 'Обнаружено';
}

class Rail extends StatelessWidget {
  const Rail({
    super.key,
    required this.page,
    required this.navigate,
    required this.devices,
    required this.active,
    required this.choose,
    required this.details,
    required this.changeLanguage,
    required this.connected,
    required this.busy,
  });
  final int page;
  final List<FoundMouse> devices;
  final FoundMouse? active;
  final bool busy, connected;
  final ValueChanged<int> navigate;
  final ValueChanged<FoundMouse> choose;
  final VoidCallback details;
  final ValueChanged<String> changeLanguage;
  List<String> tabs(BuildContext context) => [
    context.tr('Параметры'),
    context.tr('Кнопки'),
    context.tr('Профили'),
    context.tr('Док-станция'),
  ];
  static const icons = [
    CupertinoIcons.slider_horizontal_3,
    CupertinoIcons.command,
    CupertinoIcons.square_stack,
    CupertinoIcons.rectangle_on_rectangle,
  ];
  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).height < 620;
    return Container(
      width: MediaQuery.sizeOf(context).width < 900 ? 192 : 222,
      decoration: const BoxDecoration(
        color: Color(0xff191b1f),
        border: Border(right: BorderSide(color: Color(0xff2a2d31))),
      ),
      padding: const EdgeInsets.fromLTRB(12, 18, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 8),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CustomPaint(size: Size.square(28), painter: Emblem()),
                  SizedBox(width: 9),
                  Text(
                    'AJAZZ',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: .5,
                    ),
                  ),
                  Text(
                    ' Control',
                    style: TextStyle(
                      fontSize: 15,
                      color: muted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: compact ? 22 : 34),
          Padding(
            padding: const EdgeInsets.fromLTRB(9, 0, 0, 9),
            child: Text(context.tr('УПРАВЛЕНИЕ'), style: eyebrow),
          ),
          for (int i = 0; i < tabs(context).length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Semantics(
                selected: page == i,
                button: true,
                child: Material(
                  color: page == i
                      ? const Color(0xff263c3e)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  child: InkWell(
                    onTap: () => navigate(i),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      height: compact ? 34 : 38,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Row(
                        children: [
                          Icon(
                            icons[i],
                            size: 17,
                            color: page == i ? aqua : muted,
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                tabs(context)[i],
                                style: smallText.copyWith(
                                  color: page == i ? aqua : snow,
                                  fontSize: 14,
                                  fontWeight: page == i
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          SizedBox(height: compact ? 18 : 32),
          Padding(
            padding: const EdgeInsets.fromLTRB(9, 0, 8, 9),
            child: Row(
              children: [
                Expanded(child: Text(context.tr('УСТРОЙСТВА'), style: eyebrow)),
                Text('${devices.length}', style: eyebrow),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                if (devices.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    child: Text(
                      busy
                          ? context.tr('Идёт поиск…')
                          : context.tr('Нет подключённых мышей AJAZZ'),
                      style: caption,
                    ),
                  ),
                for (final d in devices)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Tooltip(
                      message:
                          '${context.tr(d.name)}  ·  ${d.link}  ·  ${d.pair}',
                      child: Material(
                        color: active?.id == d.id
                            ? const Color(0xff292d32)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                        child: InkWell(
                          onTap: busy ? null : () => choose(d),
                          borderRadius: BorderRadius.circular(8),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 10,
                              horizontal: 9,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  CupertinoIcons.circle_fill,
                                  size: 7,
                                  color: active?.id == d.id && connected
                                      ? aqua
                                      : muted,
                                ),
                                const SizedBox(width: 9),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        active?.id == d.id && connected
                                            ? 'AJ159 APEX'
                                            : context.tr(d.name),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: smallText,
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        '${d.link}  ·  ${d.pair}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: caption.copyWith(fontSize: 11),
                                      ),
                                    ],
                                  ),
                                ),
                                if (active?.id == d.id)
                                  const Icon(
                                    CupertinoIcons.checkmark,
                                    size: 14,
                                    color: aqua,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            key: const ValueKey('language'),
            tooltip: context.tr('Язык'),
            onSelected: changeLanguage,
            itemBuilder: (context) => [
              for (final entry in languageNames.entries)
                PopupMenuItem(
                  value: entry.key,
                  height: 33,
                  child: Row(
                    children: [
                      SizedBox(
                        width: 23,
                        child: entry.key == context.language
                            ? const Icon(
                                CupertinoIcons.checkmark,
                                size: 15,
                                color: aqua,
                              )
                            : null,
                      ),
                      Text(
                        entry.value,
                        style: smallText.copyWith(
                          fontFamily: entry.key == 'zh'
                              ? 'PingFang SC'
                              : '.AppleSystemUIFont',
                          fontFamilyFallback: cjkFallback,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
            child: Padding(
              padding: const EdgeInsets.fromLTRB(9, 8, 7, 10),
              child: Row(
                children: [
                  const Icon(CupertinoIcons.globe, size: 16, color: muted),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      languageNames[context.language]!,
                      style: smallText,
                    ),
                  ),
                  const Icon(
                    CupertinoIcons.chevron_up_chevron_down,
                    size: 11,
                    color: muted,
                  ),
                ],
              ),
            ),
          ),

          const Divider(),
          const SizedBox(height: 10),
          Row(
            children: [
              const SizedBox(width: 9),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    context.tr('Версия  @1', release),
                    style: caption.copyWith(fontSize: 12),
                  ),
                ),
              ),
              IconButton(
                onPressed: details,
                tooltip: context.tr('Подключение'),
                icon: const Icon(CupertinoIcons.info, size: 17),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class Overview extends StatelessWidget {
  const Overview({
    super.key,
    required this.device,
    required this.modelHint,
    required this.mouse,
    required this.charge,
    required this.stamp,
    required this.note,
    required this.busy,
    required this.search,
  });
  final FoundMouse? device;
  final Map? mouse;
  final int? charge;
  final String? note, modelHint;
  final String stamp;
  final bool busy;
  final VoidCallback search;
  @override
  Widget build(BuildContext context) {
    final m = mouse, d = device;
    final connected = m != null;
    final title = connected
        ? 'AJ159 APEX'
        : modelHint != null
        ? modelHint!
        : d != null
        ? context.tr(d.name)
        : (busy
              ? context.tr('Поиск устройств…')
              : context.tr('Подключите мышь'));
    final subtitle = d == null
        ? context.tr('Поиск по USB и Bluetooth')
        : connected
        ? context.tr(
            '2,4 ГГц  ·  Профиль @1  ·  Ступень @2',
            m["profile"] + 1,
            m["slot"] + 1,
          )
        : '${d.link}   /   ${d.pair}';
    final description = d == null
        ? context.tr(
            'Подключите ресивер или кабель к Mac. Для Bluetooth сначала выполните сопряжение в macOS.',
          )
        : d.ambiguous
        ? context.tr(
            'Обнаружено несколько доков. Для настройки оставьте подключённым один.',
          )
        : d.supported
        ? context.tr('Разбудите мышь и проверьте режим 2,4 ГГц.')
        : d.tentative
        ? context.tr(
            'Совпадение по имени или USB ID. Марка и модель не подтверждены. Управление недоступно.',
          )
        : context.tr(
            'Мышь обнаружена. Для этой модели пока доступна только информация о подключении.',
          );
    return LayoutBuilder(
      builder: (context, box) {
        final narrow = box.maxWidth < 590;
        final width = narrow
            ? 116.0
            : connected
            ? 190.0
            : 224.0;
        return Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: const Color(0xff304045)),
            gradient: const LinearGradient(
              colors: [Color(0xff1a2226), Color(0xff172427), Color(0xff172023)],
            ),
          ),
          child: Stack(
            alignment: Alignment.centerRight,
            children: [
              Positioned.fill(child: CustomPaint(painter: const Grid())),
              if (d == null || (d.supported && modelHint == null))
                Positioned(
                  right: narrow ? 0 : 12,
                  top: 0,
                  bottom: 0,
                  width: width,
                  child: CustomPaint(
                    painter: const Halo(),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        vertical: connected ? 9 : 19,
                        horizontal: 12,
                      ),
                      child: const RepaintBoundary(child: MouseArt()),
                    ),
                  ),
                )
              else
                Positioned(
                  right: 12,
                  width: width - 24,
                  child: Icon(
                    CupertinoIcons.device_desktop,
                    size: narrow ? 48 : 78,
                    color: aqua.withValues(alpha: .5),
                  ),
                ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  narrow ? 16 : 22,
                  connected ? 14 : 22,
                  width + 10,
                  connected ? 14 : 22,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          CupertinoIcons.circle_fill,
                          size: 7,
                          color: connected ? aqua : muted,
                        ),
                        const SizedBox(width: 7),
                        Flexible(
                          child: Text(
                            connected
                                ? context.tr('ПОДКЛЮЧЕНО')
                                : d != null
                                ? context.tr(d.label).toUpperCase()
                                : context.tr('АВТОПОИСК'),
                            style: eyebrow.copyWith(
                              color: connected ? aqua : muted,
                            ),
                          ),
                        ),
                        if (charge != null) ...[
                          const SizedBox(width: 15),
                          Tooltip(
                            message: context.tr('Ответ ресивера в @1', stamp),
                            child: Row(
                              children: [
                                Container(
                                  width: 22,
                                  height: 11,
                                  padding: const EdgeInsets.all(1.5),
                                  decoration: BoxDecoration(
                                    border: Border.all(color: muted),
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: FractionallySizedBox(
                                      widthFactor: (charge! / 100).clamp(0, 1),
                                      heightFactor: 1,
                                      child: ColoredBox(
                                        color: charge! < 15
                                            ? Colors.orange
                                            : aqua,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Text('$charge%', style: smallText),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: narrow ? 22 : 26,
                        letterSpacing: -.7,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(subtitle, style: caption),
                    if (connected) ...[
                      const SizedBox(height: 6),
                      Text(
                        context.tr('@1 DPI   ·   @2 Гц', m["dpi"], m["rate"]),
                        style: digits.copyWith(color: aqua, fontSize: 14),
                      ),
                    ] else ...[
                      const SizedBox(height: 12),
                      Text(
                        note == null ? description : context.failure(note!),
                        style: caption.copyWith(color: const Color(0xffc7d0d5)),
                      ),
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        onPressed: busy ? null : search,
                        icon: const Icon(CupertinoIcons.arrow_clockwise),
                        label: Text(context.tr('Искать снова')),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class Grid extends CustomPainter {
  const Grid();
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint();
    for (double x = size.width; x > size.width * .48; x -= 14) {
      p.color = aqua.withValues(alpha: (x / size.width - .48) * .24);
      for (double y = 8; y < size.height; y += 14) {
        canvas.drawCircle(Offset(x, y), .8, p);
      }
    }
  }

  @override
  bool shouldRepaint(Grid old) => false;
}

class QuickLink extends StatelessWidget {
  const QuickLink(this.title, this.subtitle, this.icon, this.open, {super.key});
  final String title, subtitle;
  final IconData icon;
  final VoidCallback open;
  @override
  Widget build(BuildContext context) => Material(
    color: surface,
    borderRadius: BorderRadius.circular(12),
    child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: open,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: aqua, size: 21),
                const Spacer(),
                const Icon(
                  CupertinoIcons.arrow_up_right,
                  size: 15,
                  color: muted,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: smallText.copyWith(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(subtitle, style: caption),
          ],
        ),
      ),
    ),
  );
}
