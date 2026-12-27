import 'package:flutter/cupertino.dart'
    show CupertinoActivityIndicator, CupertinoIcons;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'language.dart';
import 'style.dart';

Future<void> showNotices(BuildContext context, String version) =>
    showDialog<void>(
      context: context,
      builder: (_) => NoticesDialog(version: version),
    );

const noticeAsset = 'THIRD_PARTY_NOTICES.md';
const _references = 'Protocol references';

/// Keep the bundled texts available even if the SDK registry fails, and vice versa.
class NoticeCatalog {
  final entries = <String, List<String>>{};
  final warnings = <String>[];

  static Future<NoticeCatalog> load(
    AssetBundle bundle,
    Stream<LicenseEntry> registry,
  ) async {
    final catalog = NoticeCatalog();
    try {
      final markdown = await bundle.loadString(noticeAsset);
      for (final section in markdown.split('\n## ').skip(1)) {
        final split = section.indexOf('\n');
        if (split < 1) continue;
        final name = section.substring(0, split);
        final body = section
            .substring(split + 1)
            .replaceAll(RegExp(r'^```(text)?$', multiLine: true), '')
            .trim();
        if (body.isNotEmpty) catalog.entries[name] = [body];
      }
      if (catalog.entries.isEmpty) throw const FormatException();
    } catch (_) {
      catalog.warnings.add('Не удалось загрузить уведомления проекта.');
    }

    final packages = <String, List<String>>{};
    try {
      var hasEntries = false;
      await for (final entry in registry) {
        hasEntries = true;
        final text = entry is LicenseEntryWithLineBreaks
            ? entry.text.trim()
            : entry.paragraphs.map((p) => p.text).join('\n\n');
        if (text.isEmpty) continue;
        for (final package in entry.packages) {
          final name = switch (package) {
            'cupertino_icons' => 'Cupertino Icons',
            'flutter' => 'Flutter',
            _ => package,
          };
          // The two primary licenses already include their full texts in the document.
          if (catalog.entries[name]?.first.endsWith(text) ?? false) continue;
          (packages[name] ??= []).add(text);
        }
      }
      if (!hasEntries) throw const FormatException();
    } catch (_) {
      catalog.warnings.add('Не удалось загрузить лицензии зависимостей.');
    }
    final names = packages.keys.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    for (final name in names) {
      (catalog.entries[name] ??= []).addAll(packages[name]!);
    }
    return catalog;
  }
}

class NoticesDialog extends StatefulWidget {
  const NoticesDialog({super.key, required this.version});
  final String version;

  @override
  State<NoticesDialog> createState() => _NoticesDialogState();
}

class _NoticesDialogState extends State<NoticesDialog> {
  late final catalog = NoticeCatalog.load(rootBundle, LicenseRegistry.licenses);
  final search = TextEditingController();
  String? selected;

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  String title(String name) =>
      name == _references ? context.tr('Источники протокола') : name;

  @override
  Widget build(BuildContext context) => Dialog(
    constraints: const BoxConstraints(maxWidth: 880, maxHeight: 610),
    insetPadding: const EdgeInsets.all(24),
    backgroundColor: surface,
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            children: [
              const Icon(CupertinoIcons.book, color: aqua, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  context.tr('Лицензии'),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 20,
                  ),
                ),
              ),
              Text('AJAZZ Control   ${widget.version}', style: caption),
              const SizedBox(width: 12),
              IconButton(
                tooltip: context.tr('Закрыть'),
                onPressed: () => Navigator.pop(context),
                icon: const Icon(CupertinoIcons.xmark),
              ),
            ],
          ),
          Text(
            context.tr(
              'AJAZZ Control — независимое приложение. Оно не связано с производителем AJAZZ и не является его официальным продуктом.',
            ),
            style: caption,
          ),
          const Divider(),
          Expanded(
            child: FutureBuilder<NoticeCatalog>(
              future: catalog,
              builder: (_, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      context.tr('Не удалось загрузить уведомления проекта.'),
                    ),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CupertinoActivityIndicator());
                }
                final data = snapshot.requireData;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final warning in data.warnings)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(context.tr(warning), style: caption),
                      ),
                    if (data.entries.isNotEmpty)
                      Expanded(child: reader(data.entries)),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    ),
  );

  Widget reader(Map<String, List<String>> entries) {
    String normalize(String s) =>
        s.toLowerCase().replaceAll(RegExp(r'[\s_-]+'), '');
    final query = normalize(search.text);
    final includeIconLicenses = normalize('Material Icons').contains(query);
    final names = entries.keys
        .where(
          (name) =>
              (includeIconLicenses &&
                  (name == 'Apache License 2.0' || name == 'CC BY 4.0')) ||
              normalize(name).contains(query) ||
              normalize(title(name)).contains(query),
        )
        .toList();
    final current = names.contains(selected) ? selected : names.firstOrNull;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        SizedBox(
          width: MediaQuery.sizeOf(context).width < 900 ? 190 : 220,
          child: Column(
            children: [
              TextField(
                controller: search,
                style: smallText,
                onChanged: (_) => setState(() => selected = null),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: ink,
                  hintText: context.tr('Поиск по названию'),
                  hintStyle: caption,
                  prefixIcon: const Icon(
                    CupertinoIcons.search,
                    size: 15,
                    color: muted,
                  ),
                  prefixIconConstraints: const BoxConstraints.tightFor(
                    width: controlHeight,
                    height: controlHeight,
                  ),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 8),
                  enabledBorder: const OutlineInputBorder(
                    borderRadius: controlCorners,
                    borderSide: BorderSide(color: line),
                  ),
                  focusedBorder: const OutlineInputBorder(
                    borderRadius: controlCorners,
                    borderSide: BorderSide(color: aqua),
                  ),
                  suffixIconConstraints: const BoxConstraints.tightFor(
                    width: controlHeight,
                    height: controlHeight,
                  ),
                  suffixIcon: search.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: context.tr('Очистить поиск'),
                          onPressed: () => setState(() {
                            search.clear();
                            selected = null;
                          }),
                          icon: const Icon(CupertinoIcons.xmark_circle),
                        ),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.builder(
                  key: ValueKey(query),
                  primary: false,
                  itemCount: names.length,
                  itemBuilder: (_, i) {
                    final name = names[i];
                    final picked = name == current;
                    final label = title(name);
                    return Semantics(
                      selected: picked,
                      button: true,
                      child: Material(
                        color: picked
                            ? const Color(0xff263c3e)
                            : Colors.transparent,
                        borderRadius: controlCorners,
                        child: InkWell(
                          onTap: () => setState(() => selected = name),
                          borderRadius: controlCorners,
                          child: Container(
                            height: controlHeight,
                            alignment: Alignment.centerLeft,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Tooltip(
                              message: label,
                              child: Text(
                                label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: smallText.copyWith(
                                  color: picked ? aqua : snow,
                                  fontWeight: picked
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        const VerticalDivider(width: 1, color: line),
        Expanded(
          child: current == null
              ? Center(
                  child: Text(context.tr('Нет совпадений'), style: caption),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      title(current),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: SelectionArea(
                        child: ListView.separated(
                          key: ValueKey(current),
                          primary: false,
                          padding: const EdgeInsets.only(right: 14),
                          itemCount: entries[current]!.length,
                          separatorBuilder: (_, index) =>
                              const Divider(height: 32),
                          itemBuilder: (_, index) => Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (index == 0 && current == 'Material Icons')
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: Text(
                                    context.tr(
                                      'Значки Google. При сборке Flutter оставляет в шрифте только используемые символы. Документация Google указывает Apache 2.0, а архив Flutter содержит CC BY 4.0. Оба текста доступны в списке слева.',
                                    ),
                                    style: caption.copyWith(color: aqua),
                                  ),
                                ),
                              Text(
                                entries[current]![index],
                                style: caption.copyWith(
                                  color: const Color(0xffd5dbe0),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}
