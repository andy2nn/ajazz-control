import 'dart:async';
import 'style.dart';
import 'hardware.dart';
import 'device_panel.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'profile.dart';
import 'preview.dart';

void main() => runApp(const Control());
const bridge = MethodChannel('ajazz/control');

class Control extends StatelessWidget {
  const Control({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'AJAZZ Control',
    theme: theme,
    home: const Dashboard(),
  );
}

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});
  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> with WidgetsBindingObserver {
  Timer? pulse;
  int writeSlot = 5, dockTab = 0;
  final slotAnchor = GlobalKey();
  void jumpToSlot(int number) {
    if (busy || ModalRoute.of(context)?.isCurrent != true) return;
    navigate(3);
    setState(() {
      writeSlot = number;
      dockTab = 1;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final anchor = slotAnchor.currentContext;
      if (anchor != null && anchor.mounted) {
        Scrollable.ensureVisible(anchor, alignment: .5);
      }
    });
  }

  bool polling = false;
  int operation = 0;
  DateTime? lastSample, lastClock;
  String? clockError;
  String stamp(DateTime? t) => t == null
      ? '—'
      : [
          t.hour,
          t.minute,
          t.second,
        ].map((v) => v.toString().padLeft(2, '0')).join(':');
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) poll();
  }

  Future<void> poll() async {
    if (!mounted || busy || polling) return;
    polling = true;
    final seq = operation;

    try {
      final fresh = await bridge.invokeMapMethod('telemetry');
      if (!mounted || busy || seq != operation || fresh == null) return;
      final now = DateTime.now();

      final awake = fresh['ready'] == true;
      final current = mouse;
      setState(() {
        lastSample = fresh['charge'] == null ? null : now;
        status = {
          ...fresh,
          if (awake && current != null) 'mouse': current,
          if (!awake)
            'mouseError': 'Мышь не отвечает. Ожидаю связь с ресивером…',
        };
        error = null;
      });
      if (awake && current == null) {
        final full = await bridge.invokeMapMethod('status');
        if (!mounted || busy || seq != operation) return;
        setState(() {
          status = full;
          lastSample = full?['charge'] == null ? null : DateTime.now();
        });
      }
    } catch (e) {
      if (mounted && !busy && operation == seq) {
        setState(() {
          lastSample = null;
          status = null;
          error = e is PlatformException ? e.message : e.toString();
        });
      }
    } finally {
      polling = false;
    }
  }

  final scroll = ScrollController();
  @override
  void dispose() {
    pulse?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    scroll.dispose();
    super.dispose();
  }

  int page = 0, index = 0, selected = 0, revision = 0;
  bool busy = false, loaded = false;
  String? error;
  Map? status;
  List<Profile> profiles = List.generate(3, (_) => Profile());
  Profile get p => profiles[index];
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    pulse = Timer.periodic(const Duration(seconds: 5), (_) => poll());
    refresh();
    load();
  }

  void message(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(text)));
    }
  }

  Future<void> load() async {
    try {
      final json = await bridge.invokeMethod<String>('load');
      if (json != null) {
        final items = jsonDecode(json) as List;
        if (items.length != 3) throw const FormatException();
        profiles = items.map((e) => Profile.decode(e)).toList();
      }
      if (mounted) setState(() => loaded = true);
    } catch (e) {
      message('Профили недоступны. Сохранение отключено. $e');
    }
  }

  Future<void> save() async {
    try {
      await bridge.invokeMethod('save', jsonEncode(profiles));
      message('Три профиля сохранены на Mac');
    } catch (e) {
      message('Не удалось сохранить: $e');
    }
  }

  Future<void> refresh() async {
    if (busy) return;
    operation++;
    lastSample = null;
    setState(() {
      busy = true;
      status = null;
      error = null;
    });
    try {
      status = await bridge.invokeMapMethod('status');

      if (status?['charge'] != null) lastSample = DateTime.now();
    } catch (e) {
      error = e is PlatformException ? e.message : e.toString();
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Map? get mouse => status?['mouse'] as Map?;
  Future<void> apply(bool isDpi, int next) async {
    if (busy || mouse == null) return;
    operation++;
    final token = mouse!['token'];
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final response = await bridge.invokeMapMethod(
        isDpi ? 'applyDpi' : 'applyRate',
        {'value': next, 'token': token},
      );
      if (response == null || response[isDpi ? 'dpi' : 'rate'] != next) {
        throw const FormatException('Нет подтверждения мыши');
      }
      if (!mounted) return;
      status = {...?status, 'mouse': response};
      message('Проверено чтением: $next ${isDpi ? "DPI" : "Гц"}');
    } catch (e) {
      status = null;
      error = e is PlatformException ? e.message : e.toString();
      message(error ?? 'Ошибка связи');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> sync() async {
    if (busy) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Отправить время Mac?'),
        content: const Text(
          'Две проверки на этом доке не подтвердили изменение штатных часов. Отправить время один раз? Содержимое слотов не изменится.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Установить'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted || busy) return;

    await sendClock();
  }

  Future<void> sendClock() async {
    operation++;
    setState(() => busy = true);
    try {
      final ms = await bridge.invokeMethod<int>('syncClock');
      lastClock = ms == null
          ? DateTime.now()
          : DateTime.fromMillisecondsSinceEpoch(ms);
      clockError = null;
      if (mounted) {
        message('Отправлено ${stamp(lastClock)}. Сверьте штатный экран дока.');
      }
    } catch (e) {
      clockError = 'Не удалось отправить время.';
      message('Ошибка синхронизации: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget stockPages() {
    final m = mouse;
    final charge = status?['charge'];
    final lod = m?['liftCode'];
    return Column(
      spacing: 14,
      children: [
        Panel([
          section(Icons.schedule, 'Главная страница'),
          const Text(
            'Ниже показано время Mac. Синхронизация на этом доке не подтверждена. Изменить оформление встроенных страниц пока нельзя.',
            style: caption,
          ),
          Row(
            children: [
              Expanded(child: ClockReference()),
              OutlinedButton(
                onPressed: busy || status == null ? null : sync,
                child: const Text('Синхронизировать часы'),
              ),
            ],
          ),
          Text(
            clockError ??
                'Последняя отправка за сеанс  ${stamp(lastClock)}   ·   Обратного чтения часов нет',
            style: caption,
          ),
        ], gap: 12),
        Panel([
          section(
            Icons.tune,
            'Параметры мыши',
            end: IconButton(
              tooltip: 'Прочитать параметры',
              onPressed: busy ? null : refresh,
              icon: const Icon(Icons.refresh, size: 19),
            ),
          ),
          const Text(
            'Дважды нажмите кнопку возле USB-C для показа параметров по очереди. Одно короткое нажатие завершит показ.',
            style: caption,
          ),
          Row(
            children: [
              for (final v in [
                ('DPI', m?['dpi'] ?? '—'),
                ('Частота', m == null ? '—' : '${m["rate"]} Гц'),
                (
                  'Отрыв',
                  lod is int && lod >= 0 && lod <= 2 ? '${lod + 1} мм' : '—',
                ),
              ])
                Expanded(
                  child: Column(
                    spacing: 4,
                    children: [
                      Text(v.$1, style: caption),
                      Text(
                        '${v.$2}',
                        style: digits.copyWith(fontSize: 18, color: aqua),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const Divider(),
          Row(
            children: [
              const Icon(Icons.battery_charging_full, size: 18, color: aqua),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Заряд по USB   ${charge ?? "—"}${charge == null ? "" : "%"}',
                ),
              ),
              Text(stamp(lastSample), style: caption),
            ],
          ),
          const Text(
            'Док сам показывает зарядку и состояние связи. Здесь отображается ответ ресивера раз в 5 секунд.',
            style: caption,
          ),
        ], gap: 11),
        Panel([
          section(Icons.photo_library_outlined, 'Картинки на доке'),
          const Text(
            'Короткое нажатие кнопки возле USB-C переключает часы → слоты 1–5 → GIF → часы. Пустые слоты пропускаются. ⌘1–⌘5 открывают слот в редакторе без записи.',
            style: caption,
          ),
        ], gap: 10),
      ],
    );
  }

  static const tabs = ['Параметры', 'Кнопки', 'Профили', 'Док-станция'];
  void navigate(int n) {
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    FocusManager.instance.primaryFocus?.unfocus();
    if (scroll.hasClients) scroll.jumpTo(0);
    setState(() => page = n);
  }

  void details() => showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Подключение'),
      content: SelectableText(
        'AJAZZ 2.4G 8K\nUSB 3151:5007   ·   HID FFFF:0002\nFeature 64 байта\n\nID мыши   ${mouse?["model"] ?? "—"}\nF7   ${status?["header"] ?? "—"}\n\n${error ?? status?["mouseError"] ?? status?["telemetryError"] ?? "Опрос заряда каждые 5 секунд."}\n\nЗаряд получен   ${stamp(lastSample)}\nВремя отправлено   ${stamp(lastClock)}\nAJAZZ Control   1.5.0',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Закрыть'),
        ),
      ],
    ),
  );
  Widget header(bool small) => Container(
    height: 64,
    padding: EdgeInsets.symmetric(horizontal: small ? 12 : 26),
    decoration: const BoxDecoration(
      color: Color(0xff12161b),
      border: Border(bottom: BorderSide(color: line)),
    ),
    child: Row(
      children: [
        const CustomPaint(size: Size.square(32), painter: Emblem()),
        if (!small) ...[
          const SizedBox(width: 10),
          const Text(
            'AJAZZ',
            style: TextStyle(
              fontSize: 19,
              letterSpacing: 1.6,
              fontWeight: FontWeight.w900,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
        const Spacer(),
        for (int i = 0; i < tabs.length; i++)
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => navigate(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 170),
                alignment: Alignment.center,
                padding: EdgeInsets.symmetric(horizontal: small ? 10 : 17),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      width: 2,
                      color: page == i ? aqua : Colors.transparent,
                    ),
                  ),
                ),
                child: Text(
                  tabs[i],
                  style: TextStyle(
                    color: page == i ? aqua : muted,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        const Spacer(),
        IconButton(
          tooltip: 'Обновить',
          onPressed: busy ? null : refresh,
          icon: const Icon(Icons.refresh, size: 21),
        ),
        IconButton(
          tooltip: 'Подключение',
          onPressed: details,
          icon: const Icon(Icons.info_outline, size: 20),
        ),
      ],
    ),
  );
  Widget hero(bool small) {
    final charge = status?['charge'];
    final m = mouse;
    return Container(
      decoration: const BoxDecoration(
        border: Border(right: BorderSide(color: line)),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xff181f26), Color(0xff10161b)],
        ),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: small ? 12 : 25,
        vertical: small ? 20 : 28,
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.circle, size: 7, color: m == null ? muted : aqua),
              const SizedBox(width: 8),
              Text(
                m != null
                    ? '2,4 ГГц'
                    : busy
                    ? 'Поиск…'
                    : 'Нет связи',
                style: caption,
              ),
              if (charge != null) ...[
                const SizedBox(width: 16),
                Icon(
                  charge >= 95
                      ? Icons.battery_full
                      : charge >= 75
                      ? Icons.battery_5_bar_rounded
                      : charge >= 55
                      ? Icons.battery_4_bar_rounded
                      : charge >= 35
                      ? Icons.battery_3_bar_rounded
                      : charge >= 15
                      ? Icons.battery_2_bar_rounded
                      : Icons.battery_alert,
                  size: 17,
                  color: charge < 15 ? Colors.orange : aqua,
                ),
                const SizedBox(width: 3),
                Text('$charge%', style: caption.copyWith(color: Colors.white)),
              ],
            ],
          ),
          const SizedBox(height: 5),
          Text(
            charge == null
                ? 'Заряд недоступен'
                : 'Заряд получен в ${stamp(lastSample)}',
            style: caption.copyWith(fontSize: 11),
          ),
          const SizedBox(height: 10),
          FittedBox(
            child: Text(
              'AJ159 APEX',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: small ? 25 : 32,
                letterSpacing: 1.2,
              ),
            ),
          ),
          Expanded(
            child: ClipRect(
              child: CustomPaint(
                painter: const Halo(),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    vertical: small ? 16 : 30,
                    horizontal: small ? 25 : 46,
                  ),
                  child: RepaintBoundary(
                    child: MouseArt(
                      active: page == 1 ? selected : null,
                      choose: page == 1
                          ? (i) => setState(() => selected = i)
                          : null,
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (m != null) ...[
            Text(
              'ПРОФИЛЬ ${m["profile"] + 1}   /   СТУПЕНЬ ${m["slot"] + 1}',
              style: eyebrow,
            ),
            const SizedBox(height: 9),
            FittedBox(
              child: Text(
                '${m["dpi"]} DPI   ·   ${m["rate"]} Гц',
                style: digits.copyWith(fontSize: small ? 16 : 20),
              ),
            ),
          ] else
            Text(
              status == null ? 'AJAZZ 2.4G 8K' : 'Ресивер подключён',
              style: caption,
            ),
        ],
      ),
    );
  }

  Widget local(bool mapping) => Panel([
    section(
      mapping ? Icons.mouse_outlined : Icons.layers_outlined,
      mapping ? 'Кнопки · черновик на Mac' : 'Локальные профили',
    ),
    segments(
      List.generate(3, (i) => 'Профиль ${i + 1}'),
      index,
      (i) => setState(() => index = i),
    ),
    Text(
      mapping
          ? 'Выберите кнопку на схеме или в списке. Чтение и запись назначений на мыши пока недоступны.'
          : 'Профиль хранится на Mac. Перенос значений в редактор требует отдельного подтверждения для записи на мышь.',
      style: caption,
    ),
    if (mapping)
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: () => setState(() => p.mapping.setAll(0, actions.take(6))),
          icon: const Icon(Icons.restart_alt),
          label: const Text('Сбросить назначения в черновике'),
        ),
      ),
    if (mapping)
      for (int i = 0; i < buttons.length; i++)
        Material(
          color: i == selected ? aqua.withValues(alpha: .08) : ink,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            onTap: () => setState(() => selected = i),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  Text(
                    '0${i + 1}',
                    style: digits.copyWith(color: i == selected ? aqua : muted),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text(buttons[i])),
                  DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: p.mapping[i],
                      items: [
                        for (final name in actions)
                          DropdownMenuItem(
                            value: name,
                            child: Text(
                              name,
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                      ],
                      onTap: () => setState(() => selected = i),
                      onChanged: (v) => setState(() => p.mapping[i] = v!),
                    ),
                  ),
                ],
              ),
            ),
          ),
        )
    else ...[
      OutlinedButton.icon(
        onPressed: mouse == null || busy || mouse!['vertical'] != mouse!['dpi']
            ? null
            : () {
                setState(() {
                  p.dpi = mouse!['dpi'];
                  p.rate = mouse!['rate'];
                });
                message('DPI и частота скопированы. Сохраните профиль на Mac.');
              },
        icon: const Icon(Icons.download_outlined),
        label: const Text('Скопировать DPI и частоту с мыши'),
      ),
      DpiControl(
        key: ValueKey(index),
        value: p.dpi,
        onChange: (v) => setState(() => p.dpi = v),
        label: 'Чувствительность, DPI',
      ),
      const Text('Частота опроса, Гц', style: caption),
      segments(
        rates.map((v) => '$v').toList(),
        rates.indexOf(p.rate),
        (i) => setState(() => p.rate = rates[i]),
      ),
      OutlinedButton(
        onPressed: mouse == null || busy
            ? null
            : () {
                setState(() => revision++);
                navigate(0);
              },
        child: const Text('Подставить в параметры мыши'),
      ),
    ],
    FilledButton(
      onPressed: loaded ? save : null,
      child: const Text('Сохранить профили на Mac'),
    ),
  ], gap: mapping ? 10 : 16);
  Widget unavailable() => Panel([
    section(Icons.usb_off, 'Параметры недоступны'),
    Text(
      error ??
          status?['mouseError'] ??
          'Проверьте ресивер и разбудите мышь движением.',
      style: caption,
    ),
    const Text(
      'Подключите док к Mac по USB и включите 2,4 ГГц. Связь проверяется каждые 5 секунд. Без дока доступны локальные профили и редактор изображений.',
      style: caption,
    ),
    Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        OutlinedButton(
          onPressed: () => navigate(2),
          child: const Text('Мои профили'),
        ),
        OutlinedButton(
          onPressed: () {
            setState(() => dockTab = 1);
            navigate(3);
          },
          child: const Text('Открыть редактор'),
        ),
      ],
    ),
    Align(
      alignment: Alignment.centerLeft,
      child: FilledButton.icon(
        onPressed: refresh,
        icon: const Icon(Icons.refresh),
        label: const Text('Повторить подключение'),
      ),
    ),
  ]);
  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {
      for (final (i, key) in [
        LogicalKeyboardKey.digit1,
        LogicalKeyboardKey.digit2,
        LogicalKeyboardKey.digit3,
        LogicalKeyboardKey.digit4,
        LogicalKeyboardKey.digit5,
      ].indexed)
        SingleActivator(key, meta: true): () => jumpToSlot(i + 1),
    },
    child: Focus(autofocus: true, child: dashboard(context)),
  );
  Widget dashboard(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final small = size.width < 900;
    final padding = small ? 14.0 : 26.0;
    return Scaffold(
      body: Column(
        children: [
          header(small),
          SizedBox(
            height: 2,
            child: busy ? const LinearProgressIndicator() : null,
          ),
          Expanded(
            child: Row(
              children: [
                SizedBox(
                  width: (size.width * .37).clamp(240, 480),
                  child: hero(small),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    controller: scroll,
                    padding: EdgeInsets.all(padding),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 780),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (mouse != null)
                              Offstage(
                                offstage: page != 0,
                                child: DevicePanel(
                                  mouse: mouse!,
                                  draft: p,
                                  revision: revision,
                                  busy: busy,
                                  apply: apply,
                                ),
                              )
                            else if (page == 0) ...[
                              if (busy)
                                const Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(48),
                                    child: Text(
                                      'Читаю настройки мыши…',
                                      style: caption,
                                    ),
                                  ),
                                )
                              else
                                unavailable(),
                            ],
                            if (page == 1 || page == 2) local(page == 1),
                            Offstage(
                              key: const ValueKey('dock'),
                              offstage: page != 3,
                              child: TickerMode(
                                enabled: page == 3,
                                child: Column(
                                  spacing: 16,
                                  children: [
                                    segments(
                                      ['Штатные страницы', 'Картинки и GIF'],
                                      dockTab,
                                      (v) {
                                        setState(() => dockTab = v);
                                        scroll.jumpTo(0);
                                      },
                                    ),
                                    if (dockTab == 0 && page == 3) stockPages(),
                                    Offstage(
                                      key: const ValueKey('editor'),
                                      offstage: dockTab != 1,
                                      child: Panel([
                                        section(
                                          Icons.desktop_windows_outlined,
                                          'Редактор изображений',
                                        ),
                                        DockPreview(
                                          active: page == 3 && dockTab == 1,
                                          slot: writeSlot,
                                          anchor: slotAnchor,
                                          selectSlot: (v) =>
                                              setState(() => writeSlot = v),
                                          status: status,
                                          busy: busy,
                                          lock: (v) => setState(() {
                                            operation++;
                                            busy = v;
                                          }),
                                        ),
                                      ]),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ClockReference extends StatefulWidget {
  const ClockReference({super.key});
  @override
  State<ClockReference> createState() => _ClockReferenceState();
}

class _ClockReferenceState extends State<ClockReference> {
  final ticks = Stream.periodic(const Duration(seconds: 1), (i) => i);
  @override
  Widget build(BuildContext context) => StreamBuilder<int>(
    stream: ticks,
    builder: (_, _) {
      final d = DateTime.now();
      String two(int n) => n.toString().padLeft(2, '0');
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Mac  ·  ${two(d.day)}.${two(d.month)}.${d.year}',
            style: caption,
          ),
          Text(
            '${two(d.hour)}:${two(d.minute)}:${two(d.second)}',
            style: digits.copyWith(color: aqua, fontSize: 23),
          ),
        ],
      );
    },
  );
}
