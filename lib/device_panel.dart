import 'dart:math' as math;
import 'style.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'profile.dart';

class DevicePanel extends StatefulWidget {
  const DevicePanel({
    super.key,
    required this.mouse,
    required this.draft,
    required this.revision,
    required this.busy,
    required this.apply,
  });
  final Map mouse;
  final Profile draft;
  final int revision;
  final bool busy;
  final Future<void> Function(bool, int) apply;
  @override
  State<DevicePanel> createState() => _DevicePanelState();
}

class _DevicePanelState extends State<DevicePanel> {
  late int dpi = widget.mouse['dpi'], rate = widget.mouse['rate'];
  @override
  void didUpdateWidget(DevicePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.revision != oldWidget.revision) {
      dpi = widget.draft.dpi;
      rate = widget.draft.rate;
    }
    if (widget.mouse['token'] != oldWidget.mouse['token']) {
      if (widget.mouse['dpi'] != oldWidget.mouse['dpi']) {
        dpi = widget.mouse['dpi'];
      }
      if (widget.mouse['rate'] != oldWidget.mouse['rate']) {
        rate = widget.mouse['rate'];
      }
    }
  }

  Future<void> restoreDraft() async {
    final m = widget.mouse;
    try {
      final rows =
          await const MethodChannel('ajazz/control').invokeListMethod<Map>(
            'history',
            {'profile': m['profile'], 'slot': m['slot']},
          ) ??
          [];
      if (!mounted || widget.busy || widget.mouse['token'] != m['token']) {
        return;
      }
      final item = await showDialog<Map>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Резервные копии'),
          content: SizedBox(
            width: 410,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                Text(
                  'Профиль ${m["profile"] + 1}   ·   Ступень ${m["slot"] + 1}',
                  style: eyebrow,
                ),
                Text(
                  rows.isEmpty
                      ? 'Подходящих копий пока нет. Копия создаётся перед каждой записью DPI или частоты.'
                      : 'Выберите копию для редактора. Применение каждого параметра нужно подтвердить отдельно.',
                  style: caption,
                ),
                if (rows.isNotEmpty)
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          for (final row in rows)
                            ListTile(
                              title: Text(
                                '${row["dpi"]} DPI   ·   ${row["rate"]} Гц',
                              ),
                              subtitle: Text(
                                DateTime.fromMillisecondsSinceEpoch(
                                  row['date'],
                                ).toString().split('.').first,
                              ),
                              trailing: const Icon(
                                Icons.arrow_forward,
                                color: aqua,
                              ),
                              onTap: () => Navigator.pop(ctx, row),
                            ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Отмена'),
            ),
          ],
        ),
      );
      if (item == null ||
          !mounted ||
          widget.busy ||
          widget.mouse['token'] != m['token']) {
        return;
      }
      final draft = Profile.decode({
        ...Profile().toJson(),
        'dpi': item['dpi'],
        'rate': item['rate'],
      });
      setState(() {
        dpi = draft.dpi;
        rate = draft.rate;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Копия открыта в редакторе. Мышь не изменена.'),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Не удалось прочитать копии на Mac.')),
        );
      }
    }
  }

  Future<void> confirm(bool isDpi) async {
    final m = widget.mouse;
    final old = isDpi ? m['dpi'] : m['rate'];
    final next = isDpi ? dpi : rate;
    final unit = isDpi ? 'DPI' : 'Гц';
    final detail = isDpi
        ? 'Изменятся обе оси ступени ${m["slot"] + 1}.'
        : 'Изменится только частота опроса.';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('$old → $next $unit'),
        content: Text(
          'AJ159 APEX  •  Профиль ${m["profile"] + 1}\n$detail\n\nЗначение сохранится в мыши. Приложение создаст резервную копию и прочитает настройки после записи. Оставьте ресивер подключённым.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Записать в мышь'),
          ),
        ],
      ),
    );
    if (ok == true &&
        mounted &&
        !widget.busy &&
        widget.mouse['token'] == m['token']) {
      await widget.apply(isDpi, next);
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.mouse;
    final levels = m['levels'] as List;
    final axes = m['dpi'] == m['vertical'];
    final slot = m['slot'] as int;
    return IgnorePointer(
      ignoring: widget.busy,
      child: Column(
        spacing: 16,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Panel([
            section(
              Icons.center_focus_strong,
              'Чувствительность',
              end: Text('DPI', style: eyebrow),
            ),
            Row(
              children: [
                for (int i = 0; i < levels.length; i++)
                  Expanded(
                    child: Tooltip(
                      message: i == slot
                          ? 'Текущая ступень'
                          : 'Значение ступени ${i + 1}',
                      child: Container(
                        margin: EdgeInsets.only(
                          right: i == levels.length - 1 ? 0 : 4,
                        ),
                        decoration: BoxDecoration(
                          color: i == slot ? aqua.withValues(alpha: .09) : ink,
                          borderRadius: BorderRadius.circular(7),
                          border: Border.all(color: i == slot ? aqua : line),
                        ),
                        padding: const EdgeInsets.symmetric(
                          vertical: 9,
                          horizontal: 2,
                        ),
                        child: Column(
                          spacing: 4,
                          children: [
                            Text(
                              '0${i + 1}',
                              style: eyebrow.copyWith(
                                fontSize: 10,
                                color: i == slot ? aqua : muted,
                              ),
                            ),
                            FittedBox(
                              child: Text(
                                '${levels[i]}',
                                style: digits.copyWith(
                                  fontSize: 14,
                                  color: i == slot ? aqua : Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            if (!axes)
              Text(
                'Ось Y — ${m["vertical"]} DPI. Раздельные оси доступны только для чтения.',
                style: caption,
              ),
            DpiControl(
              value: dpi,
              onChange: axes ? (v) => setState(() => dpi = v) : null,
              label: 'Ступень ${slot + 1}   ·   X / Y',
            ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    dpi != m['dpi'] ? 'Сейчас  ${m["dpi"]} DPI' : 'Шаг 50 DPI',
                    style: caption,
                  ),
                ),
                if (dpi != m['dpi'])
                  IconButton(
                    onPressed: () => setState(() => dpi = m['dpi']),
                    tooltip: 'Отменить правку DPI',
                    icon: const Icon(Icons.undo, size: 18),
                  ),
                FilledButton(
                  onPressed: axes && !widget.busy && dpi != m['dpi']
                      ? () => confirm(true)
                      : null,
                  child: const Text('Применить DPI'),
                ),
              ],
            ),
          ]),
          Panel([
            section(
              Icons.graphic_eq,
              'Частота опроса',
              end: const Text('ГЦ', style: eyebrow),
            ),
            segments(
              rates.map((hz) => '$hz').toList(),
              rates.indexOf(rate),
              (i) => setState(() => rate = rates[i]),
            ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Интервал  ${(1000 / rate).toString().replaceAll(RegExp(r'\.0$'), '').replaceAll('.', ',')} мс',
                    style: caption,
                  ),
                ),
                if (rate != m['rate'])
                  IconButton(
                    onPressed: () => setState(() => rate = m['rate']),
                    tooltip: 'Отменить правку частоты',
                    icon: const Icon(Icons.undo, size: 18),
                  ),
                FilledButton(
                  onPressed: !widget.busy && rate != m['rate']
                      ? () => confirm(false)
                      : null,
                  child: const Text('Применить частоту'),
                ),
              ],
            ),
          ]),
          OutlinedButton.icon(
            onPressed: widget.busy || !axes ? null : restoreDraft,
            icon: const Icon(Icons.history),
            label: const Text('Восстановить из копии…'),
          ),
        ],
      ),
    );
  }
}

class DpiControl extends StatefulWidget {
  const DpiControl({
    super.key,
    required this.value,
    required this.onChange,
    required this.label,
  });
  final int value;
  final ValueChanged<int>? onChange;
  final String label;
  @override
  State<DpiControl> createState() => _DpiControlState();
}

class _DpiControlState extends State<DpiControl> {
  late final input = TextEditingController(text: '${widget.value}');
  final focus = FocusNode();
  @override
  void initState() {
    super.initState();
    focus.addListener(() {
      if (!focus.hasFocus) commit();
    });
  }

  @override
  void dispose() {
    input.dispose();
    focus.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(DpiControl oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value && input.text != '${widget.value}') {
      input.text = '${widget.value}';
    }
  }

  void commit() {
    final n = int.tryParse(input.text);
    if (n != null && n % 50 == 0 && n >= 50 && n <= 42000) {
      widget.onChange?.call(n);
    } else {
      input.text = '${widget.value}';
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Введите от 50 до 42 000 с шагом 50.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.value, change = widget.onChange;
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: Text(widget.label, style: caption)),
            IconButton(
              tooltip: '−50 DPI',
              onPressed: change != null && v > 50 ? () => change(v - 50) : null,
              icon: const Icon(Icons.remove, size: 18),
            ),
            SizedBox(
              width: 86,
              height: 38,
              child: TextField(
                focusNode: focus,
                controller: input,
                enabled: change != null,
                textAlign: TextAlign.center,
                style: digits.copyWith(fontSize: 18),
                onChanged: (text) {
                  final n = int.tryParse(text);
                  if (n != null && n % 50 == 0 && n >= 50 && n <= 42000) {
                    change?.call(n);
                  }
                },
                onTapOutside: (_) => focus.unfocus(),
                onSubmitted: (_) => focus.unfocus(),
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(5),
                ],
                decoration: InputDecoration(
                  isDense: true,
                  filled: true,
                  fillColor: ink,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(7),
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: '+50 DPI',
              onPressed: change != null && v < 42000
                  ? () => change(v + 50)
                  : null,
              icon: const Icon(Icons.add, size: 18),
            ),
          ],
        ),
        Slider(
          value: (math.log(v / 50) / math.log(840)).clamp(0, 1),
          semanticFormatterCallback: (_) => '$v DPI',
          onChanged: change == null
              ? null
              : (x) => change(math.pow(840, x).round() * 50),
        ),
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('50', style: caption),
            Text('42 000', style: caption),
          ],
        ),
      ],
    );
  }
}
