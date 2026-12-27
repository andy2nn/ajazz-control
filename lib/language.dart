import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const languageNames = {'ru': 'Русский', 'en': 'English', 'zh': '简体中文'};

extension LocalUI on BuildContext {
  String get language => Localizations.localeOf(this).languageCode;

  String tr(String key, [Object? first, Object? second, Object? third]) {
    final row = translations[key];
    final value =
        switch (language) {
          'en' => row?.$1,
          'zh' => row?.$2,
          _ => null,
        } ??
        key;
    if (!value.contains('@')) return value;
    final args = [first, second, third];
    return value.replaceAllMapped(
      RegExp('@([123])'),
      (match) => args[int.parse(match[1]!) - 1].toString(),
    );
  }

  // Keep the original error code, byte count and underlying macOS error.
  String failure(Object error) {
    final text = switch (error) {
      PlatformException e => e.message ?? e.code,
      FormatException e => e.message,
      _ => error.toString(),
    };
    if (language == 'ru') return text;
    if (translations.containsKey(text)) return tr(text);
    const write = 'Результат записи не подтверждён. Обновите данные. ';
    if (text.startsWith(write)) {
      return tr(write) + failure(text.substring(write.length));
    }
    final packet = RegExp(
      r'^Обрыв на пакете (\d+) из (\d+)\. ',
    ).firstMatch(text);
    if (packet != null) {
      return tr('Обрыв на пакете @1 из @2. ', packet[1], packet[2]) +
          failure(text.substring(packet.end));
    }
    for (final key in [
      'Короткий ответ HID: @1',
      'Неизвестный ID мыши: @1',
      'Нет ответа на @1',
    ]) {
      final prefix = key.split('@1').first;
      if (text.startsWith(prefix)) {
        return tr(key, text.substring(prefix.length));
      }
    }
    return text.replaceFirst('Открытие HID', tr('Открытие HID'));
  }
}

// Russian source strings retain compatibility with existing profile action names.
// Placeholders are positional. Never translate user data or device identifiers.
const translations = <String, (String, String)>{
  'Левая': ('Left', '左键'),
  'Правая': ('Right', '右键'),
  'Колесо': ('Wheel', '滚轮'),
  'Назад': ('Back', '后退'),
  'Вперёд': ('Forward', '前进'),
  'Левый клик': ('Left click', '左键单击'),
  'Правый клик': ('Right click', '右键单击'),
  'Средний клик': ('Middle click', '中键单击'),
  'Смена DPI': ('Cycle DPI', '切换 DPI'),
  'Отключена': ('Disabled', '禁用'),
  'Некорректный профиль': ('Invalid profile', '配置文件无效'),
  'Возможно AJAZZ': ('Possible AJAZZ', '可能是 AJAZZ'),
  'Ресивер': ('Receiver', '接收器'),
  'Обнаружено': ('Detected', '已检测到'),
  'Параметры': ('Settings', '设置'),
  'Кнопки': ('Buttons', '按键'),
  'Профили': ('Profiles', '配置文件'),
  'Док-станция': ('Dock', '底座'),
  'УПРАВЛЕНИЕ': ('CONTROLS', '控制'),
  'УСТРОЙСТВА': ('DEVICES', '设备'),
  'Идёт поиск…': ('Scanning…', '正在搜索…'),
  'Нет подключённых мышей AJAZZ': ('No AJAZZ mice connected', '未连接 AJAZZ 鼠标'),
  'Версия  @1': ('Version  @1', '版本  @1'),
  'Подключение': ('Connection', '连接信息'),
  'Лицензии': ('Licenses', '许可证'),
  'AJAZZ Control — независимое приложение. Оно не связано с производителем AJAZZ и не является его официальным продуктом.': (
    'AJAZZ Control is an independent app. It is not affiliated with or endorsed by AJAZZ.',
    'AJAZZ Control 是独立开发的非官方应用，与 AJAZZ 无关联，也未获其背书。',
  ),
  'Поиск по названию': ('Search by name', '按名称搜索'),
  'Очистить поиск': ('Clear search', '清除搜索'),
  'Нет совпадений': ('No matches', '没有匹配项'),
  'Источники протокола': ('Protocol references', '协议参考资料'),
  'Значки Google. При сборке Flutter оставляет в шрифте только используемые символы. Документация Google указывает Apache 2.0, а архив Flutter содержит CC BY 4.0. Оба текста доступны в списке слева.': (
    'Icons by Google. Flutter keeps only the glyphs this app uses. Google lists Apache 2.0, while the Flutter archive includes CC BY 4.0. Both texts are available on the left.',
    '图标由 Google 提供。Flutter 构建时仅保留应用用到的字形。Google 文档标明 Apache 2.0，Flutter 压缩包则包含 CC BY 4.0。两份原文均可在左侧查看。',
  ),
  'Не удалось загрузить уведомления проекта.': (
    'Could not load the project notices.',
    '无法加载项目声明。',
  ),
  'Не удалось загрузить лицензии зависимостей.': (
    'Could not load dependency licenses.',
    '无法加载依赖项的许可证。',
  ),
  'Поиск устройств…': ('Finding devices…', '正在查找设备…'),
  'Подключите мышь': ('Connect a mouse', '连接鼠标'),
  'Поиск по USB и Bluetooth': ('Scanning USB and Bluetooth', '正在扫描 USB 和蓝牙设备'),
  '2,4 ГГц  ·  Профиль @1  ·  Ступень @2': (
    '2.4 GHz  ·  Profile @1  ·  Stage @2',
    '2.4 GHz  ·  配置 @1  ·  档位 @2',
  ),
  'Подключите ресивер или кабель к Mac. Для Bluetooth сначала выполните сопряжение в macOS.': (
    'Connect a receiver or USB cable to your Mac. For Bluetooth, pair the mouse in macOS first.',
    '将接收器或 USB 线连接到 Mac。使用蓝牙时，请先在 macOS 中配对鼠标。',
  ),
  'Обнаружено несколько доков. Для настройки оставьте подключённым один.': (
    'Multiple docks detected. Leave only one connected to adjust settings.',
    '检测到多个底座。请仅连接一个底座以更改设置。',
  ),
  'Разбудите мышь и проверьте режим 2,4 ГГц.': (
    'Wake the mouse and check that it is in 2.4 GHz mode.',
    '请唤醒鼠标，并确认已开启 2.4 GHz 模式。',
  ),
  'Совпадение по имени или USB ID. Марка и модель не подтверждены. Управление недоступно.': (
    'Name or USB ID match only. The brand and model are unverified. Controls are unavailable.',
    '仅名称或 USB ID 匹配。品牌和型号尚未确认，无法调整设置。',
  ),
  'Мышь обнаружена. Для этой модели пока доступна только информация о подключении.':
      (
        'Mouse detected. Only connection details are available for this model.',
        '已检测到鼠标。目前此型号仅支持查看连接信息。',
      ),
  'ПОДКЛЮЧЕНО': ('CONNECTED', '已连接'),
  'АВТОПОИСК': ('AUTO DISCOVERY', '自动搜索'),
  'Ответ ресивера в @1': ('Receiver response at @1', '接收器响应时间 @1'),
  '@1 DPI   ·   @2 Гц': ('@1 DPI   ·   @2 Hz', '@1 DPI   ·   @2 Hz'),
  'Искать снова': ('Scan again', '重新搜索'),
  'Файл должен быть не больше 16 МБ': (
    'Choose a file up to 16 MB',
    '请选择不超过 16 MB 的文件',
  ),
  'Максимальный размер — 16 Мп': (
    'Images must be 16 MP or smaller',
    '图片不能超过 1600 万像素',
  ),
  'Выберите анимацию до 120 кадров': (
    'Choose an animation with up to 120 frames',
    '请选择不超过 120 帧的动画',
  ),
  'Ошибка дока': ('Dock error', '底座错误'),
  'Сохранено на Mac • 128 × 128': (
    'Saved on Mac • 128 × 128',
    '已保存到 Mac • 128 × 128',
  ),
  'Заменить изображение в слоте №@1?': (
    'Replace the image in slot @1?',
    '替换槽位 @1 中的图片？',
  ),
  'Только кадр @1 из @2. ': (
    'Only frame @1 of @2 will be used. ',
    '仅使用第 @1 帧，共 @2 帧。',
  ),
  'На доке останется статичная картинка. Предыдущее содержимое слота будет потеряно. Не отключайте док до конца передачи.': (
    'The dock will display a still image. The previous image will be lost. Keep the dock connected until the transfer finishes.',
    '底座将显示静态图片。原图片将被覆盖。传输完成前请勿断开底座。',
  ),
  'Отмена': ('Cancel', '取消'),
  'Записать кадр': ('Write frame', '写入图片'),
  'Данные отправлены не полностью': ('Transfer incomplete', '传输未完成'),
  'Отправлено 586 пакетов. Проверьте слот №@1 на доке.': (
    'Sent 586 packets. Check slot @1 on the dock.',
    '已发送 586 个数据包。请检查底座的槽位 @1。',
  ),
  'Открыть файл': ('Open file', '打开文件'),
  'GIF, PNG, JPEG, WebP, BMP, HEIC и TIFF • до 16 МБ': (
    'GIF, PNG, JPEG, WebP, BMP, HEIC or TIFF • Up to 16 MB',
    'GIF、PNG、JPEG、WebP、BMP、HEIC 或 TIFF • 最大 16 MB',
  ),
  'Обрезать': ('Crop', '裁剪'),
  'Вписать': ('Fit', '适应'),
  'Очистить редактор': ('Clear editor', '清空编辑器'),
  'Сбросить': ('Reset', '重置'),
  'Пауза': ('Pause', '暂停'),
  'Воспроизвести': ('Play', '播放'),
  '@1 / @2  ·  @3 мс': ('@1 / @2  ·  @3 ms', '@1 / @2  ·  @3 毫秒'),
  'На доке нажимайте кнопку у USB-C. После часов идут картинки 1–5 и GIF. Пустые слоты пропускаются. Выбор ниже задаёт только адрес записи.': (
    'Press the button by USB-C to cycle through the clock, images 1–5 and GIF. Empty slots are skipped. The selection below sets the write destination only.',
    '按 USB-C 旁的按钮可在时钟、图片 1–5 和 GIF 间切换。空槽位会自动跳过。下方仅选择写入位置。',
  ),
  'Запись в слот\n⌘1 – ⌘5': ('Write to slot\n⌘1 – ⌘5', '写入槽位\nCmd 1–5'),
  'Откройте изображение или GIF для предпросмотра.': (
    'Open an image or GIF to preview it.',
    '打开图片或 GIF 进行预览。',
  ),
  'На Mac сохраняется вся анимация. На док можно отправить выбранный кадр.': (
    'The full animation can be saved on your Mac. Only the selected frame can be sent to the dock.',
    '完整动画可保存到 Mac。仅可将选中的单帧发送到底座。',
  ),
  'Для перемещения перетащите картинку в области просмотра.': (
    'Drag the image in the preview to reposition it.',
    '在预览区拖动图片以调整位置。',
  ),
  'Сохранить GIF': ('Save GIF', '保存 GIF'),
  'Сохранить PNG': ('Save PNG', '保存 PNG'),
  'На док • слот №@1': ('Send to slot @1', '发送至槽位 @1'),
  'Мышь не отвечает. Проверьте режим 2,4 ГГц и разбудите её движением.': (
    'Mouse not responding. Check 2.4 GHz mode and move the mouse to wake it.',
    '鼠标无响应。请检查 2.4 GHz 模式并移动鼠标将其唤醒。',
  ),
  'Профили недоступны. Сохранение отключено. @1': (
    'Profiles unavailable. Saving disabled. @1',
    '配置文件不可用。已禁用保存。@1',
  ),
  'Три профиля сохранены на Mac': (
    'Three profiles saved on Mac',
    '三个配置文件已保存到 Mac',
  ),
  'Не удалось сохранить: @1': ('Could not save. @1', '无法保存。@1'),
  'Нет подтверждения мыши': ('No confirmation from mouse', '鼠标未确认'),
  'Проверено чтением: @1 @2': ('Verified by readback • @1 @2', '已回读确认 • @1 @2'),
  'Ошибка связи': ('Connection error', '连接错误'),
  'Отправить время Mac?': ('Send Mac time?', '发送 Mac 时间？'),
  'Две проверки на этом доке не подтвердили изменение штатных часов. Отправить время один раз? Содержимое слотов не изменится.': (
    'Two tests on this dock did not confirm a clock update. Send the time once? Images in the slots will be preserved.',
    '在此底座上进行了两次测试，均未能确认时间更新。是否发送一次时间？槽位中的图片将保留。',
  ),
  'Установить': ('Send time', '发送时间'),
  'Отправлено @1. Сверьте штатный экран дока.': (
    'Sent at @1. Check the dock’s built-in clock.',
    '已于 @1 发送。请核对底座的内置时钟。',
  ),
  'Не удалось отправить время.': ('Could not send time.', '无法发送时间。'),
  'Ошибка синхронизации: @1': ('Clock sync failed. @1', '时钟同步失败。@1'),
  'Главная страница': ('Home screen', '主屏幕'),
  'Ниже показано время Mac. Синхронизация на этом доке не подтверждена. Изменить оформление встроенных страниц пока нельзя.': (
    'The time below comes from your Mac. Clock sync is unverified on this dock. Built-in layouts cannot be edited yet.',
    '下方显示 Mac 时间。此底座的时钟同步尚未得到验证。目前无法编辑内置界面。',
  ),
  'Синхронизировать часы': ('Sync clock', '同步时钟'),
  'Последняя отправка за сеанс  @1   ·   Обратного чтения часов нет': (
    'Last sent this session  @1   ·   Clock readback unavailable',
    '本次会话上次发送时间  @1   ·   无法读取底座时间',
  ),
  'Параметры мыши': ('Mouse settings', '鼠标设置'),
  'Прочитать параметры': ('Read settings', '读取设置'),
  'Дважды нажмите кнопку возле USB-C для показа параметров по очереди. Одно короткое нажатие завершит показ.': (
    'Double-press the button next to USB-C to cycle through settings. Press once to exit.',
    '双击 USB-C 旁的按钮可依次查看设置。单击退出。',
  ),
  'Частота': ('Polling rate', '回报率'),
  '@1 Гц': ('@1 Hz', '@1 Hz'),
  'Отрыв': ('Lift-off', '抬升高度'),
  '@1 мм': ('@1 mm', '@1 毫米'),
  'Заряд по USB   @1@2': ('Battery via USB   @1@2', 'USB 报告的电量   @1@2'),
  'Док сам показывает зарядку и состояние связи. Здесь отображается ответ ресивера раз в 5 секунд.': (
    'The dock displays charging and connection status independently. This app checks the receiver every 5 seconds.',
    '底座独立显示充电和连接状态。应用每 5 秒读取一次接收器数据。',
  ),
  'Картинки на доке': ('Dock images', '底座图片'),
  'Короткое нажатие кнопки возле USB-C переключает часы → слоты 1–5 → GIF → часы. Пустые слоты пропускаются. ⌘1–⌘5 открывают слот в редакторе без записи.': (
    'Press the button by USB-C to cycle through clock → slots 1–5 → GIF → clock. Empty slots are skipped. ⌘1–⌘5 select an editor slot without writing.',
    '按 USB-C 旁的按钮可循环切换时钟 → 槽位 1–5 → GIF → 时钟。自动跳过空槽位。Cmd 1–5 仅在编辑器中选择槽位，不会写入。',
  ),
  'Семейство по ID   @1': ('Family by ID   @1', '根据 ID 识别的系列   @1'),
  'Определение по косвенным признакам': (
    'Inferred device identity',
    '设备身份为推测结果',
  ),
  'Только обнаружение. Команды не отправляются.': (
    'Detection only. No commands are sent.',
    '仅检测设备，不发送命令。',
  ),
  'HID FFFF:0002   ·   64 байта': (
    'HID FFFF:0002   ·   64 bytes',
    'HID FFFF:0002   ·   64 字节',
  ),
  'ID мыши   @1': ('Mouse ID   @1', '鼠标 ID   @1'),
  'Заряд получен   @1': ('Battery received   @1', '电量接收时间   @1'),
  'Время отправлено   @1': ('Time sent   @1', '时间发送于   @1'),
  'Совместимые устройства не найдены.': (
    'No compatible devices found.',
    '未找到兼容设备。',
  ),
  'Поиск устройств каждые 5 секунд.': (
    'Scanning for devices every 5 seconds.',
    '每 5 秒搜索一次设备。',
  ),
  'Закрыть': ('Close', '关闭'),
  'ДОСТУПНО БЕЗ МЫШИ': ('AVAILABLE OFFLINE', '离线可用'),
  'Мои профили': ('My profiles', '我的配置'),
  'Настроить DPI и частоту': ('Set DPI and polling rate', '设置 DPI 和回报率'),
  'Открыть редактор': ('Open editor', '打开编辑器'),
  'Картинки и GIF для дока': ('Images and GIFs for your dock', '底座图片与 GIF'),
  'Настройка по USB проверена для AJ159 APEX через док 2,4 ГГц. Другие мыши AJAZZ могут отображаться без доступа к параметрам.': (
    'USB control has been verified for AJ159 APEX via its 2.4 GHz dock. Other AJAZZ mice may appear without controls.',
    '已验证可通过 2.4 GHz 底座设置 AJ159 APEX。其他 AJAZZ 鼠标可能仅支持检测。',
  ),
  'Мышь': ('Mouse', '鼠标'),
  'Схема кнопок': ('Button layout', '按键布局'),
  'Профили на Mac': ('Profiles on Mac', 'Mac 上的配置'),
  'Экран дока': ('Dock display', '底座屏幕'),
  'AJ159 APEX  ·  @1': ('AJ159 APEX  ·  @1', 'AJ159 APEX  ·  @1'),
  'Обновить  ⌘R': ('Refresh  ⌘R', '刷新  Cmd R'),
  'Локальные назначения': ('Local assignments', '本地按键分配'),
  'Параметры профиля': ('Profile settings', '配置设置'),
  'Профиль @1': ('Profile @1', '配置 @1'),
  'Назначения сохраняются только на Mac. Выберите кнопку на схеме или в списке.': (
    'Button assignments are saved on your Mac only. Choose a button on the diagram or in the list.',
    '按键分配仅保存在 Mac 上。请在示意图或列表中选择按键。',
  ),
  'Изменения сохраняются на Mac. Запись в мышь подтверждается отдельно.': (
    'Changes are saved on Mac. Writing to the mouse requires separate confirmation.',
    '更改保存在 Mac 上。写入鼠标需单独确认。',
  ),
  'Сбросить назначения': ('Reset assignments', '重置草稿按键分配'),
  'Назначение • @1': ('Assignment • @1', '按键分配 • @1'),
  'DPI и частота скопированы. Сохраните профиль на Mac.': (
    'DPI and polling rate copied. Save the profile on your Mac.',
    '已复制 DPI 和回报率。请在 Mac 上保存配置。',
  ),
  'Скопировать с мыши': ('Copy from mouse', '从鼠标复制 DPI 和回报率'),
  'Чувствительность, DPI': ('Sensitivity, DPI', '灵敏度，DPI'),
  'Частота опроса, Гц': ('Polling rate, Hz', '回报率，Hz'),
  'Открыть в настройках': ('Load into settings', '载入鼠标设置'),
  'Сохранить на Mac': ('Save profiles on Mac', '在 Mac 上保存配置'),
  'Штатные страницы': ('Built-in screens', '内置页面'),
  'Картинки и GIF': ('Images & GIFs', '图片与 GIF'),
  'Редактор изображений': ('Image editor', '图片编辑器'),
  'Резервные копии': ('Backups', '备份'),
  'Профиль @1   ·   Ступень @2': (
    'Profile @1   ·   Stage @2',
    '配置 @1   ·   档位 @2',
  ),
  'Подходящих копий пока нет. Копия создаётся перед каждой записью DPI или частоты.': (
    'No matching backups yet. A backup is created before each DPI or polling rate change.',
    '尚无匹配备份。每次写入 DPI 或回报率前会自动备份。',
  ),
  'Выберите копию для редактора. Применение каждого параметра нужно подтвердить отдельно.': (
    'Choose a backup to load into the editor. Each change requires separate confirmation.',
    '选择要载入编辑器的备份。每项更改都需单独确认。',
  ),
  'Копия открыта в редакторе. Мышь не изменена.': (
    'Backup loaded into the editor. Mouse unchanged.',
    '已将备份载入编辑器。鼠标设置未更改。',
  ),
  'Не удалось прочитать копии на Mac.': (
    'Could not read backups on Mac.',
    '无法读取 Mac 上的备份。',
  ),
  'Гц': ('Hz', 'Hz'),
  'Изменятся обе оси ступени @1.': (
    'Both axes of stage @1 will change.',
    '档位 @1 的 X 和 Y 轴均会更改。',
  ),
  'Изменится только частота опроса.': (
    'Only the polling rate will change.',
    '仅更改回报率。',
  ),
  'AJ159 APEX  •  Профиль @1\n@2\n\nЗначение сохранится в мыши. Приложение создаст резервную копию и прочитает настройки после записи. Оставьте ресивер подключённым.': (
    'AJ159 APEX  •  Profile @1\n@2\n\nThis change will be stored on the mouse. The app will back up settings first and read them back after writing. Keep the receiver connected.',
    'AJ159 APEX  •  配置 @1\n@2\n\n更改将保存在鼠标中。应用会先备份设置，写入后再回读核对。请保持接收器连接。',
  ),
  'Записать в мышь': ('Write to mouse', '写入鼠标'),
  'Чувствительность': ('Sensitivity', '灵敏度'),
  'Текущая ступень': ('Current stage', '当前档位'),
  'Значение ступени @1': ('Stage @1 value', '档位 @1 的数值'),
  'Ось Y — @1 DPI. Раздельные оси доступны только для чтения.': (
    'Y axis • @1 DPI. Separate axes are read-only.',
    'Y 轴为 @1 DPI。仅支持读取独立轴设置。',
  ),
  'Ступень @1   ·   X / Y': ('Stage @1   ·   X / Y', '档位 @1   ·   X / Y'),
  'Сейчас  @1 DPI': ('Current  @1 DPI', '当前  @1 DPI'),
  'Шаг 50 DPI': ('50 DPI steps', '步长 50 DPI'),
  'Отменить правку DPI': ('Undo DPI edit', '撤销 DPI 编辑'),
  'Применить DPI': ('Apply DPI', '应用 DPI'),
  'Частота опроса': ('Polling rate', '回报率'),
  'ГЦ': ('HZ', 'Hz'),
  'Интервал  @1 мс': ('Interval  @1 ms', '间隔  @1 毫秒'),
  'Отменить правку частоты': ('Undo polling rate edit', '撤销回报率编辑'),
  'Применить частоту': ('Apply rate', '应用回报率'),
  'Из резервной копии…': ('Restore backup…', '从备份恢复…'),
  'Введите от 50 до 42 000 с шагом 50.': (
    'Enter 50 to 42,000 in steps of 50.',
    '请输入 50 到 42000 之间的数值，步长为 50。',
  ),
  'Док 3151:5007 не найден. Проверьте USB.': (
    'Dock 3151:5007 not found. Check USB.',
    '未找到 3151:5007 底座。请检查 USB 连接。',
  ),
  'Устройство изменилось или подключено несколько доков. Обновите список.': (
    'The device changed or multiple docks are connected. Refresh the list.',
    '设备已更换或连接了多个底座。请刷新列表。',
  ),
  'Открытие HID': ('Opening HID', '正在打开 HID'),
  'Неверная длина команды': ('Invalid command length', '命令长度无效'),
  'Короткий ответ HID: @1': ('Short HID response • @1', 'HID 响应过短 • @1'),
  'Некорректный кадр телеметрии': ('Invalid telemetry frame', '遥测数据帧无效'),
  'Нестабильная телеметрия': ('Unstable telemetry', '遥测数据不稳定'),
  'Нет ответа о версии дисплея': ('No display version response', '未收到屏幕版本信息'),
  'Серия AJ': ('AJ series', 'AJ 系列'),
  'Серия AJ199': ('AJ199 series', 'AJ199 系列'),
  'Мышь AJAZZ': ('AJAZZ mouse', 'AJAZZ 鼠标'),
  'Выберите устройство': ('Select a device', '请选择设备'),
  'Проверьте выбранное значение': ('Check the selected value', '请检查所选数值'),
  'Нет кадра': ('No frame', '没有图片帧'),
  'Другая модель мыши': ('Different mouse model', '鼠标型号不匹配'),
  'Не выбрана ступень': ('No stage selected', '未选择档位'),
  'Ошибка профиля': ('Profile error', '配置错误'),
  'Ошибка кадров': ('Frame error', '图片帧错误'),
  'Лимит файла — 16 МБ': ('File size limit is 16 MB', '文件大小上限为 16 MB'),
  'Формат изображения не поддерживается': (
    'Unsupported image format',
    '不支持此图片格式',
  ),
  'Ошибка конвертации': ('Conversion failed', '转换失败'),
  'Не удалось прочитать изображение': ('Could not read image', '无法读取图片'),
  'Ошибка данных экспорта': ('Invalid export data', '导出数据无效'),
  'Не удалось создать файл': ('Could not create file', '无法创建文件'),
  'Ошибка экспорта кадра': ('Frame export failed', '图片帧导出失败'),
  'Не удалось завершить экспорт': ('Could not finish export', '无法完成导出'),
  'Ожидается слот 1–5 и кадр 128 × 128': (
    'Expected slot 1–5 and a 128 × 128 frame',
    '请选择槽位 1–5 和 128 × 128 图片',
  ),
  'Сведите прозрачность перед передачей': (
    'Flatten transparency before sending',
    '请在发送前移除透明度',
  ),
  'Док не подтвердил готовность. Данные изображения не отправлены.': (
    'Dock did not confirm readiness. No image data sent.',
    '底座未确认就绪。未发送图片数据。',
  ),
  'Обрыв на пакете @1 из @2. ': (
    'Interrupted at packet @1 of @2. ',
    '传输在第 @1 个包中断，共 @2 个包。',
  ),
  'Некорректный статус ресивера': ('Invalid receiver status', '接收器状态无效'),
  'Мышь не ответила. Разбудите её и повторите чтение.': (
    'Mouse did not respond. Wake it and retry.',
    '鼠标无响应。请唤醒后重试。',
  ),
  'Неизвестный профиль': ('Unknown profile', '未知配置'),
  'Нет ответа на @1': ('No response to @1', '命令 @1 无响应'),
  'Неизвестный ID мыши: @1': ('Unknown mouse ID • @1', '未知鼠标 ID • @1'),
  'Неизвестная модель или повреждённые настройки. Запись заблокирована.': (
    'Unknown model or invalid settings. Writing blocked.',
    '型号未知或设置无效。已阻止写入。',
  ),
  'Неизвестная контрольная сумма настроек': (
    'Invalid settings checksum',
    '设置校验和无效',
  ),
  'Неизвестный формат осей DPI': ('Unknown DPI axis format', '未知 DPI 轴格式'),
  'Проверьте шаг 50 DPI, диапазон и совпадение осей.': (
    'Check the DPI range, 50 DPI steps and matching axes.',
    '请检查 DPI 范围和 50 DPI 步长，并确保两轴一致。',
  ),
  'Проверьте частоту': ('Check polling rate', '请检查回报率'),
  'Настройки изменились. Обновите данные и повторите.': (
    'Settings changed. Refresh and retry.',
    '设置已更改。请刷新并重试。',
  ),
  'Блоки не совпали с ожидаемыми.': (
    'Readback did not match the expected settings.',
    '回读结果与预期设置不符。',
  ),
  'Результат записи не подтверждён. Обновите данные.': (
    'Write unconfirmed. Refresh the device data. ',
    '写入尚未确认。请刷新设备数据。',
  ),
  'Настройки этой модели пока недоступны.': (
    'Controls for this model are not available yet.',
    '暂不支持设置此型号。',
  ),
  'Язык': ('Language', '语言'),
  '2,4 ГГц': ('2.4 GHz', '2.4 GHz'),
  'Не удалось сохранить язык': ('Could not save language', '无法保存语言设置'),
  'Выберите другую модель': ('Select a different model', '请选择其他型号'),
  'Серия AJAZZ': ('AJAZZ series', 'AJAZZ 系列'),
};
