import 'language.dart';
import 'dart:async';
import 'style.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'desktop.dart';
import 'package:flutter/cupertino.dart'
    show CupertinoIcons, CupertinoActivityIndicator;
import 'hardware.dart';
import 'device_panel.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'profile.dart';
import 'preview.dart';

const bridge = MethodChannel('ajazz/control');
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  String? language;
  try {
    language = await bridge.invokeMethod<String>('language');
  } on PlatformException {
    language = null;
  }
  runApp(Control(initialLanguage: language ?? 'ru'));
}

class Control extends StatefulWidget {
  const Control({super.key, this.initialLanguage = 'ru'});
  final String initialLanguage;
  @override
  State<Control> createState() => _ControlState();
}

class _ControlState extends State<Control> {
  late String language = languageNames.containsKey(widget.initialLanguage)
      ? widget.initialLanguage
      : 'ru';
  final messenger = GlobalKey<ScaffoldMessengerState>();
  Future<void> changeLanguage(String code) async {
    if (code == language || !languageNames.containsKey(code)) return;
    setState(() => language = code);
    try {
      await bridge.invokeMethod<void>('setLanguage', code);
    } on PlatformException {
      final state = messenger.currentState;
      if (state != null && state.mounted) {
        state.showSnackBar(
          SnackBar(
            content: Text(state.context.tr('Не удалось сохранить язык')),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'AJAZZ Control',
    theme: language == 'zh' ? chineseTheme : theme,
    scaffoldMessengerKey: messenger,
    locale: Locale(language),
    supportedLocales: const [Locale('ru'), Locale('en'), Locale('zh')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: Dashboard(changeLanguage: changeLanguage),
  );
}

class Dashboard extends StatefulWidget {
  const Dashboard({super.key, required this.changeLanguage});
  final ValueChanged<String> changeLanguage;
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

  List<FoundMouse> devices = [];
  FoundMouse? active;
  bool get canRead => active?.supported == true;
  Map<String, String> get target => {'device': active!.id};
  Future<void> scan(int seq, {String? requested}) async {
    final results = await bridge.invokeListMethod<Map>('devices');
    if (!mounted || operation != seq) return;
    final next = (results ?? []).map(FoundMouse.new).toList();
    final selected =
        next.where((d) => d.id == (requested ?? active?.id)).firstOrNull ??
        next.firstOrNull;
    final changed =
        active?.id != selected?.id || selected?.supported != active?.supported;
    setState(() {
      devices = next;
      active = selected;
      if (changed || !canRead) {
        status = null;
        lastSample = null;
        lastClock = null;
        clockError = null;
        error = null;
      }
    });
  }

  Future<void> poll() async {
    if (!mounted ||
        busy ||
        polling ||
        ModalRoute.of(context)?.isCurrent == false) {
      return;
    }
    polling = true;
    final seq = operation;
    try {
      await scan(seq);
      if (!mounted || busy || seq != operation || !canRead) return;
      final fresh = await bridge.invokeMapMethod('telemetry', target);
      if (!mounted || busy || seq != operation || fresh == null) return;
      final awake = fresh['ready'] == true;
      final current = mouse;
      final identifiedOnly =
          awake && status?['radioID'] != null && status?['radioID'] != 1755;
      final previous = status;
      setState(() {
        lastSample = fresh['charge'] == null ? null : DateTime.now();
        status = {
          ...fresh,
          if (identifiedOnly) ...{
            'radioID': previous?['radioID'],
            'modelHint': previous?['modelHint'],
            'mouseError': previous?['mouseError'],
          },
          if (awake && current != null) 'mouse': current,
          if (!awake)
            'mouseError':
                'Мышь не отвечает. Проверьте режим 2,4 ГГц и разбудите её движением.',
        };
        error = null;
      });
      if (awake && current == null && !identifiedOnly) {
        final full = await bridge.invokeMapMethod('status', target);
        if (!mounted || busy || seq != operation) return;
        setState(() {
          status = full;
          lastSample = full?['charge'] == null ? null : DateTime.now();
        });
      }
    } catch (e) {
      if (mounted && !busy && seq == operation) {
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
      if (!mounted) return;
      message(
        context.tr(
          'Профили недоступны. Сохранение отключено. @1',
          context.failure(e),
        ),
      );
    }
  }

  Future<void> save() async {
    try {
      await bridge.invokeMethod('save', jsonEncode(profiles));
      if (!mounted) return;
      message(context.tr('Три профиля сохранены на Mac'));
    } catch (e) {
      if (!mounted) return;
      message(context.tr('Не удалось сохранить: @1', context.failure(e)));
    }
  }

  Future<void> refresh({String? requested}) async {
    if (busy) return;
    operation++;
    lastSample = null;
    setState(() {
      busy = true;
      status = null;
      error = null;
    });
    try {
      final seq = operation;
      await scan(seq, requested: requested);
      if (!mounted || seq != operation || !canRead) return;
      status = await bridge.invokeMapMethod('status', target);

      if (status?['charge'] != null) lastSample = DateTime.now();
    } catch (e) {
      error = e is PlatformException ? e.message : e.toString();
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Map? get mouse => status?['mouse'] as Map?;
  Future<void> apply(bool isDpi, int next) async {
    if (busy || !canRead || mouse == null) return;
    operation++;
    final token = mouse!['token'];
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final response = await bridge.invokeMapMethod(
        isDpi ? 'applyDpi' : 'applyRate',
        {...target, 'value': next, 'token': token},
      );
      if (response == null || response[isDpi ? 'dpi' : 'rate'] != next) {
        throw const FormatException('Нет подтверждения мыши');
      }
      if (!mounted) return;
      status = {...?status, 'mouse': response};
      message(
        context.tr(
          'Проверено чтением: @1 @2',
          next,
          isDpi ? "DPI" : context.tr("Гц"),
        ),
      );
    } catch (e) {
      status = null;
      error = e is PlatformException ? e.message : e.toString();
      if (mounted) {
        message(
          error == null
              ? context.tr(context.tr('Ошибка связи'))
              : context.failure(error!),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> sync() async {
    if (busy || !canRead || mouse == null) return;
    final device = active!.id;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.tr('Отправить время Mac?')),
        content: Text(
          context.tr(
            'Две проверки на этом доке не подтвердили изменение штатных часов. Отправить время один раз? Содержимое слотов не изменится.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.tr('Отмена')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(context.tr('Установить')),
          ),
        ],
      ),
    );
    if (ok != true ||
        !mounted ||
        busy ||
        active?.id != device ||
        mouse == null) {
      return;
    }

    await sendClock();
  }

  Future<void> sendClock() async {
    operation++;
    setState(() => busy = true);
    try {
      final ms = await bridge.invokeMethod<int>('syncClock', target);
      lastClock = ms == null
          ? DateTime.now()
          : DateTime.fromMillisecondsSinceEpoch(ms);
      clockError = null;
      if (mounted) {
        message(
          context.tr(
            'Отправлено @1. Сверьте штатный экран дока.',
            stamp(lastClock),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      clockError = 'Не удалось отправить время.';
      message(context.tr('Ошибка синхронизации: @1', context.failure(e)));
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
          section(Icons.schedule, context.tr('Главная страница')),
          Text(
            context.tr(
              'Ниже показано время Mac. Синхронизация на этом доке не подтверждена. Изменить оформление встроенных страниц пока нельзя.',
            ),
            style: caption,
          ),
          Row(
            children: [
              Expanded(child: ClockReference()),
              OutlinedButton(
                onPressed: busy || !canRead || mouse == null ? null : sync,
                child: Text(context.tr('Синхронизировать часы')),
              ),
            ],
          ),
          Text(
            clockError != null
                ? context.failure(clockError!)
                : context.tr(
                    'Последняя отправка за сеанс  @1   ·   Обратного чтения часов нет',
                    stamp(lastClock),
                  ),
            style: caption,
          ),
        ], gap: 12),
        Panel([
          section(
            Icons.tune,
            context.tr('Параметры мыши'),
            end: IconButton(
              tooltip: context.tr('Прочитать параметры'),
              onPressed: busy ? null : refresh,
              icon: const Icon(Icons.refresh, size: 19),
            ),
          ),
          Text(
            context.tr(
              'Дважды нажмите кнопку возле USB-C для показа параметров по очереди. Одно короткое нажатие завершит показ.',
            ),
            style: caption,
          ),
          Row(
            children: [
              for (final v in [
                ('DPI', m?['dpi'] ?? '—'),
                (
                  context.tr('Частота'),
                  m == null ? '—' : context.tr('@1 Гц', m["rate"]),
                ),
                (
                  context.tr('Отрыв'),
                  lod is int && lod >= 0 && lod <= 2
                      ? context.tr('@1 мм', lod + 1)
                      : '—',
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
                  context.tr(
                    'Заряд по USB   @1@2',
                    charge ?? "—",
                    charge == null ? "" : "%",
                  ),
                ),
              ),
              Text(stamp(lastSample), style: caption),
            ],
          ),
          Text(
            context.tr(
              'Док сам показывает зарядку и состояние связи. Здесь отображается ответ ресивера раз в 5 секунд.',
            ),
            style: caption,
          ),
        ], gap: 11),
        Panel([
          section(Icons.photo_library_outlined, context.tr('Картинки на доке')),
          Text(
            context.tr(
              'Короткое нажатие кнопки возле USB-C переключает часы → слоты 1–5 → GIF → часы. Пустые слоты пропускаются. ⌘1–⌘5 открывают слот в редакторе без записи.',
            ),
            style: caption,
          ),
        ], gap: 10),
      ],
    );
  }

  void navigate(int n) {
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    FocusManager.instance.primaryFocus?.unfocus();
    if (scroll.hasClients) scroll.jumpTo(0);
    setState(() => page = n);
  }

  void details() => showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(context.tr('Подключение')),
      content: SingleChildScrollView(
        child: SelectableText(
          [
            if (active != null) ...[
              context.tr(active!.name),
              '${active!.link}   ·   ${active!.pair}',
              if (active!.family.isNotEmpty)
                context.tr('Семейство по ID   @1', context.tr(active!.family)),
              if (active!.tentative)
                context.tr('Определение по косвенным признакам'),
              if (!canRead)
                context.tr('Только обнаружение. Команды не отправляются.'),
              if (canRead) ...[
                context.tr('HID FFFF:0002   ·   64 байта'),
                context.tr(
                  'ID мыши   @1',
                  mouse?["model"] ?? status?["radioID"] ?? "—",
                ),
                'F7   ${status?["header"] ?? "—"}',
                context.tr('Заряд получен   @1', stamp(lastSample)),
                context.tr('Время отправлено   @1', stamp(lastClock)),
              ],
            ] else
              context.tr('Совместимые устройства не найдены.'),
            '',
            error ??
                status?['mouseError'] ??
                status?['telemetryError'] ??
                context.tr('Поиск устройств каждые 5 секунд.'),
            '',
            'AJAZZ Control   $release',
          ].map((text) => context.failure(text)).join('\n'),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(context.tr('Закрыть')),
        ),
      ],
    ),
  );
  void openEditor() {
    setState(() => dockTab = 1);
    navigate(3);
  }

  Widget overview() => Overview(
    device: active,
    modelHint: status?["modelHint"],
    mouse: mouse,
    charge: status?['charge'],
    stamp: stamp(lastSample),
    note: error ?? status?['mouseError'],
    busy: busy,
    search: refresh,
  );

  Widget shortcuts() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SizedBox(height: 12),
      Text(context.tr('ДОСТУПНО БЕЗ МЫШИ'), style: eyebrow),
      const SizedBox(height: 12),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: QuickLink(
              context.tr('Мои профили'),
              context.tr('Настроить DPI и частоту'),
              CupertinoIcons.square_stack,
              () => navigate(2),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: QuickLink(
              context.tr('Открыть редактор'),
              context.tr('Картинки и GIF для дока'),
              CupertinoIcons.photo,
              openEditor,
            ),
          ),
        ],
      ),
      const SizedBox(height: 20),
      Text(
        context.tr(
          'Настройка по USB проверена для AJ159 APEX через док 2,4 ГГц. Другие мыши AJAZZ могут отображаться без доступа к параметрам.',
        ),
        style: caption,
      ),
    ],
  );

  Widget mappingPage() => LayoutBuilder(
    builder: (context, box) {
      final diagram = RepaintBoundary(
        child: MouseArt(
          active: selected,
          choose: (i) => setState(() => selected = i),
        ),
      );
      if (box.maxWidth < 670) {
        return Column(
          spacing: 12,
          children: [
            SizedBox(height: 235, child: diagram),
            local(true),
          ],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 36,
            child: SizedBox(
              height: 440,
              child: Center(child: SizedBox(height: 350, child: diagram)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(flex: 64, child: local(true)),
        ],
      );
    },
  );

  Widget pageTitle() => Row(
    children: [
      Expanded(
        child: Text(
          [
            context.tr('Мышь'),
            context.tr('Схема кнопок'),
            context.tr('Профили на Mac'),
            context.tr('Экран дока'),
          ][page],
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 23,
            letterSpacing: -.6,
          ),
        ),
      ),
      if (page != 0 && mouse != null)
        Padding(
          padding: const EdgeInsets.only(right: 10),
          child: Text(
            context.tr(
              'AJ159 APEX  ·  @1',
              status?['charge'] == null
                  ? context.tr('2,4 ГГц')
                  : "${status!['charge']}%",
            ),
            style: caption,
          ),
        ),
      if (busy) const CupertinoActivityIndicator(radius: 8),
      const SizedBox(width: 6),
      IconButton(
        tooltip: context.tr('Обновить  ⌘R'),
        onPressed: busy ? null : refresh,
        icon: const Icon(CupertinoIcons.arrow_clockwise, size: 18),
      ),
    ],
  );

  Widget local(bool mapping) => Panel([
    section(
      mapping ? Icons.mouse_outlined : Icons.layers_outlined,
      mapping
          ? context.tr('Локальные назначения')
          : context.tr('Параметры профиля'),
    ),
    segments(
      List.generate(3, (i) => context.tr('Профиль @1', i + 1)),
      index,
      (i) => setState(() => index = i),
    ),
    Text(
      mapping
          ? context.tr(
              'Назначения сохраняются только на Mac. Выберите кнопку на схеме или в списке.',
            )
          : context.tr(
              'Изменения сохраняются на Mac. Запись в мышь подтверждается отдельно.',
            ),
      style: caption,
    ),
    if (mapping)
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: () => setState(() => p.mapping.setAll(0, actions.take(6))),
          icon: const Icon(Icons.restart_alt),
          label: Text(context.tr('Сбросить назначения в черновике')),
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
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              child: Row(
                children: [
                  Text(
                    '0${i + 1}',
                    style: digits.copyWith(color: i == selected ? aqua : muted),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text(context.tr(buttons[i]))),
                  PopupMenuButton<String>(
                    tooltip: context.tr(
                      'Назначение • @1',
                      context.tr(buttons[i]),
                    ),
                    position: PopupMenuPosition.under,
                    onOpened: () => setState(() => selected = i),
                    onSelected: (v) => setState(() => p.mapping[i] = v),
                    itemBuilder: (context) => [
                      for (final name in actions)
                        PopupMenuItem(
                          value: name,
                          height: 30,
                          child: Row(
                            children: [
                              SizedBox(
                                width: 20,
                                child: name == p.mapping[i]
                                    ? const Icon(
                                        CupertinoIcons.checkmark,
                                        size: 14,
                                        color: aqua,
                                      )
                                    : null,
                              ),
                              Text(context.tr(name), style: smallText),
                            ],
                          ),
                        ),
                    ],
                    child: Container(
                      width: 155,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xff363a40),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              context.tr(p.mapping[i]),
                              style: smallText,
                            ),
                          ),
                          const Icon(
                            CupertinoIcons.chevron_up_chevron_down,
                            size: 12,
                          ),
                        ],
                      ),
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
                message(
                  context.tr(
                    'DPI и частота скопированы. Сохраните профиль на Mac.',
                  ),
                );
              },
        icon: const Icon(Icons.download_outlined),
        label: Text(context.tr('Скопировать DPI и частоту с мыши')),
      ),
      DpiControl(
        key: ValueKey(index),
        value: p.dpi,
        onChange: (v) => setState(() => p.dpi = v),
        label: context.tr('Чувствительность, DPI'),
      ),
      Text(context.tr('Частота опроса, Гц'), style: caption),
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
        child: Text(context.tr('Подставить в параметры мыши')),
      ),
    ],
    FilledButton(
      onPressed: loaded ? save : null,
      child: Text(context.tr('Сохранить профили на Mac')),
    ),
  ], gap: mapping ? 10 : 16);
  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {
      const SingleActivator(LogicalKeyboardKey.keyR, meta: true): () {
        if (ModalRoute.of(context)?.isCurrent == true && !busy) {
          refresh();
        }
      },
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
    final small = MediaQuery.sizeOf(context).width < 900;
    return Scaffold(
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Rail(
            page: page,
            navigate: navigate,
            devices: devices,
            active: active,
            connected: mouse != null,
            busy: busy,
            details: details,
            changeLanguage: widget.changeLanguage,
            choose: (d) {
              navigate(0);
              if (d.id != active?.id) {
                refresh(requested: d.id);
              }
            },
          ),
          Expanded(
            child: SingleChildScrollView(
              controller: scroll,
              padding: EdgeInsets.fromLTRB(
                small ? 16 : 28,
                18,
                small ? 16 : 28,
                24,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 930),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      pageTitle(),
                      const SizedBox(height: 16),
                      if (page == 0) ...[
                        overview(),
                        const SizedBox(height: 14),
                        if (mouse == null && !busy) shortcuts(),
                      ],
                      if (mouse != null)
                        Offstage(
                          key: const ValueKey('live'),
                          offstage: page != 0,
                          child: DevicePanel(
                            key: ValueKey(active?.id),
                            mouse: mouse!,
                            draft: p,
                            revision: revision,
                            busy: busy,
                            apply: apply,
                          ),
                        ),
                      if (page == 1) mappingPage(),
                      if (page == 2) local(false),
                      Offstage(
                        key: const ValueKey('dock'),
                        offstage: page != 3,
                        child: TickerMode(
                          enabled: page == 3,
                          child: Column(
                            spacing: 16,
                            children: [
                              segments(
                                [
                                  context.tr('Штатные страницы'),
                                  context.tr('Картинки и GIF'),
                                ],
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
                                    context.tr('Редактор изображений'),
                                  ),
                                  DockPreview(
                                    active: page == 3 && dockTab == 1,
                                    slot: writeSlot,
                                    anchor: slotAnchor,
                                    selectSlot: (v) =>
                                        setState(() => writeSlot = v),
                                    status: status,
                                    device: canRead ? active?.id : null,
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
            'Mac  ·  ${MaterialLocalizations.of(context).formatShortDate(d)}',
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
