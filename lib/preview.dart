import 'dart:typed_data' show BytesBuilder;
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dock_frame.dart';
import 'style.dart';

class DockPreview extends StatefulWidget {
  const DockPreview({
    super.key,
    required this.active,
    required this.slot,
    required this.selectSlot,
    required this.anchor,
    required this.status,
    required this.busy,
    required this.lock,
  });
  final int slot;
  final ValueChanged<int> selectSlot;
  final GlobalKey anchor;
  final Map? status;
  final bool active, busy;
  final ValueChanged<bool> lock;
  @override
  State<DockPreview> createState() => _DockPreviewState();
}

class _DockPreviewState extends State<DockPreview> {
  static const channel = MethodChannel('ajazz/control');
  Artwork? art;
  int frame = 0;
  int get slot => widget.slot;
  int? progress;
  Timer? timer;
  double zoom = 1;
  Offset shift = Offset.zero;
  bool cover = true, playing = false, working = false;
  int get count => art?.frames.length ?? 0;
  bool get animated => count > 1;
  Map? get mouse => widget.status?['mouse'];
  bool get valid => art != null;
  @override
  void initState() {
    super.initState();
    channel.setMethodCallHandler((call) async {
      if (mounted && call.method == 'displayProgress' && progress != null) {
        setState(() => progress = call.arguments as int);
      }
    });
    schedule();
  }

  @override
  void didUpdateWidget(DockPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) schedule();
  }

  void schedule() {
    timer?.cancel();
    if (!widget.active || working) return;
    if (animated && playing) {
      timer = Timer(Duration(milliseconds: art!.times[frame]), () {
        setState(() => frame = (frame + 1) % count);
        schedule();
      });
    }
  }

  @override
  void dispose() {
    channel.setMethodCallHandler(null);
    timer?.cancel();
    art?.dispose();
    super.dispose();
  }

  void notify(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context)
        ..removeCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(text)));
    }
  }

  void reset() {
    zoom = 1;
    shift = Offset.zero;
    cover = true;
  }

  void changeArt(Artwork? next) {
    final previous = art;
    setState(() {
      art = next;
      frame = 0;
      playing = animated;
      reset();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      previous?.dispose();
    });
    schedule();
  }

  Future<void> run(Future<void> Function() task) async {
    if (working || widget.busy) return;
    setState(() => working = true);
    schedule();
    widget.lock(true);
    try {
      await task();
    } catch (e) {
      notify(e is PlatformException ? e.message ?? 'Ошибка дока' : '$e');
    } finally {
      if (mounted) {
        widget.lock(false);
        setState(() {
          working = false;
          progress = null;
        });
        schedule();
      }
    }
  }

  Future<void> pick() => run(() async {
    final data = await channel.invokeMethod<Uint8List>('pick');
    if (data == null) return;
    final next = await Artwork.decode(data);
    if (!mounted) {
      next.dispose();
      return;
    }
    changeArt(next);
  });
  Face face(int i) =>
      Face(image: art?.frames[i], shift: shift, cover: cover, zoom: zoom);
  Future<void> export() => run(() async {
    final bytes = BytesBuilder(copy: false);
    for (int i = 0; i < (animated ? count : 1); i++) {
      bytes.add(await face(i).rgba());
    }
    final saved = await channel.invokeMethod<bool>('exportFrames', {
      'frames': bytes.takeBytes(),
      'ms': animated ? art!.times : [0],
    });
    if (saved == true) notify('Сохранено на Mac • 128 × 128');
  });
  Future<void> send() async {
    if (!valid || mouse == null || widget.busy || working) return;
    setState(() => playing = false);
    schedule();
    final snapshot = face(frame);
    final target = slot;
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Заменить изображение в слоте №$target?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomPaint(painter: snapshot, size: const Size.square(128)),
            const SizedBox(height: 12),
            Text(
              '${animated ? "Только кадр ${frame + 1} из $count. " : ""}На доке останется статичная картинка. Предыдущее содержимое слота будет потеряно. Не отключайте док до конца передачи.',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Записать кадр'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    await run(() async {
      setState(() => progress = 0);
      final sent = await channel.invokeMethod<int>('display', {
        'slot': target,
        'rgba': await snapshot.rgba(),
      });
      if (sent != 586) {
        throw const FormatException('Данные отправлены не полностью');
      }
      notify('Отправлено 586 пакетов. Проверьте слот №$target на доке.');
    });
  }

  @override
  Widget build(BuildContext context) {
    final locked = working || widget.busy;
    final picture = GestureDetector(
      onPanUpdate: art == null
          ? null
          : (d) => setState(() {
              final next = shift + d.delta * (128 / 180);
              shift = Offset(next.dx.clamp(-63, 63), next.dy.clamp(-63, 63));
            }),
      child: Container(
        width: 192,
        height: 192,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(13),
          border: Border.all(width: 6, color: line),
        ),
        child: CustomPaint(painter: face(frame)),
      ),
    );
    return IgnorePointer(
      ignoring: locked,
      child: Column(
        spacing: 12,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 18,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              art == null
                  ? SizedBox.square(
                      dimension: 192,
                      child: OutlinedButton(
                        onPressed: pick,
                        child: const Icon(
                          Icons.add_photo_alternate_outlined,
                          size: 38,
                        ),
                      ),
                    )
                  : picture,
              SizedBox(
                width: 184,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: [
                    const Text('128 × 128   /   RGB565', style: eyebrow),
                    if (art != null)
                      Text('${art!.width} × ${art!.height} px', style: caption),
                    OutlinedButton.icon(
                      onPressed: pick,
                      icon: const Icon(Icons.folder_open, size: 16),
                      label: const Text('Открыть файл'),
                    ),
                    if (art == null)
                      const Text(
                        'GIF, PNG, JPEG, WebP, BMP, HEIC и TIFF • до 16 МБ',
                        style: caption,
                      )
                    else ...[
                      segments(
                        ['Обрезать', 'Вписать'],
                        cover ? 0 : 1,
                        (i) => setState(() {
                          reset();
                          cover = i == 0;
                        }),
                      ),
                      TextButton(
                        onPressed: () => changeArt(null),
                        child: const Text('Очистить редактор'),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (art != null)
            Row(
              children: [
                Text('${(zoom * 100).round()}%', style: caption),
                Expanded(
                  child: Slider(
                    value: zoom,
                    min: 1,
                    max: 4,
                    onChanged: (v) => setState(() => zoom = v),
                  ),
                ),
                TextButton(
                  onPressed: () => setState(reset),
                  child: const Text('Сбросить'),
                ),
              ],
            ),
          if (animated)
            Row(
              children: [
                IconButton(
                  tooltip: playing ? 'Пауза' : 'Воспроизвести',
                  onPressed: () {
                    setState(() => playing = !playing);
                    schedule();
                  },
                  icon: Icon(playing ? Icons.pause : Icons.play_arrow),
                ),
                Expanded(
                  child: Slider(
                    value: frame.toDouble(),
                    max: (count - 1).toDouble(),
                    divisions: count - 1,
                    onChanged: (v) {
                      setState(() {
                        playing = false;
                        frame = v.round();
                      });
                      schedule();
                    },
                  ),
                ),
                Text(
                  '${frame + 1} / $count  ·  ${art!.times[frame]} мс',
                  style: caption,
                ),
              ],
            ),
          const Divider(),
          const Text(
            'На доке нажимайте кнопку у USB-C. После часов идут картинки 1–5 и GIF. Пустые слоты пропускаются. Выбор ниже задаёт только адрес записи.',
            style: caption,
          ),
          Row(
            children: [
              Text(
                'Запись в слот\n⌘1 – ⌘5',
                key: widget.anchor,
                style: caption,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: segments(
                  ['1', '2', '3', '4', '5'],
                  slot - 1,
                  (v) => widget.selectSlot(v + 1),
                ),
              ),
            ],
          ),
          Text(
            !valid
                ? 'Откройте изображение или GIF для предпросмотра.'
                : animated
                ? 'На Mac сохраняется вся анимация. На док можно отправить выбранный кадр.'
                : 'Для перемещения перетащите картинку в области просмотра.',
            style: caption,
          ),
          if (progress != null) LinearProgressIndicator(value: progress! / 586),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 6,
            runSpacing: 6,
            children: [
              OutlinedButton(
                onPressed: valid && !locked ? export : null,
                child: Text(animated ? 'Сохранить GIF' : 'Сохранить PNG'),
              ),
              FilledButton(
                onPressed: valid && mouse != null && !locked ? send : null,
                child: Text(
                  progress == null ? 'На док • слот №$slot' : '$progress / 586',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
