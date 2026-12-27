# AJAZZ Control — Mouse Software for Mac (macOS)

**AJAZZ Control** is an independent, unofficial mouse configurator for Mac. Discover AJAZZ mouse models over USB and Bluetooth; configure the verified AJ159 APEX through its 2.4 GHz USB dock. Read battery status, adjust DPI and polling rate, and upload static images to the dock display. Detection of other models does not imply support for changing their hardware settings.

## ⬇️ [Download for Mac](https://github.com/andy2nn/ajazz-control/releases/latest)

Apple Silicon · macOS 12 or later · Download the ZIP from the latest release. Ad hoc signed, not notarized by Apple.

**Русский** · [English documentation](README.en.md) · [Лицензии](THIRD_PARTY_NOTICES.md)

**English** · [Read the full guide in English →](README.en.md)

**Русский** · Утилита для AJ159 APEX на macOS 12+ (Apple Silicon). Проверяйте заряд, меняйте DPI и частоту опроса, загружайте статичные изображения на экран дока 2,4 ГГц.

AJAZZ Control — независимый проект. Приложение не связано с производителем AJAZZ и не является его официальным продуктом. Названия и товарные знаки принадлежат правообладателям и используются для обозначения совместимого оборудования.

Flutter отвечает за интерфейс, Swift и IOKit за поиск HID и работу с подтверждённым протоколом. Сборка 1.6.2 поддерживает русский, английский и упрощённый китайский. Меню с глобусом внизу боковой панели меняет язык приложения и запоминает выбор локально. Системные диалоги macOS используют системный язык.

## Поиск и управление

- Каждые пять секунд приложение обновляет список доступных мышей по USB и Bluetooth без захвата ввода. Для Bluetooth сначала выполните сопряжение в macOS. Нажмите ⌘R для ручного обновления или выберите устройство слева.
- Поиск использует название, производителя, HID Usage и 16 известных пар VID/PID. Совпадение по идентификатору или названию без подтверждённого бренда помечается как предположение. Общие идентификаторы могут встречаться у других производителей. При отсутствии имени и известного идентификатора мышь не всегда можно распознать.
- Устройства, для которых доступно только обнаружение, не открываются для команд. Поиск не пытается прочитать все частные протоколы. Не запрашиваются Bluetooth-адреса, серийные номера или события ввода.
- Для управления проверены только AJ159 APEX и док AJAZZ 2.4G 8K (3151:5007, FFFF:0002, точный дескриптор, 64 байта, ID мыши 1755). При нескольких одинаковых доках управление отключено. Перед каждой операцией сверяется активный интерфейс. Настройки не переносятся между устройствами автоматически.
- На подходящем доке приложение может получить ID спаренной мыши. Известны подсказки для AJ139 V2 MAX, AJ159 PRO/APEX и AJ179 PRO/APEX/TITAN. При другом ID доступны только сведения о подключении и полученная телеметрия. Прямое управление по Bluetooth и кабелю не реализовано.

## Language / 语言

Choose **English** in the globe menu at the bottom of the sidebar. Select a detected device on the left. Only the verified AJ159 APEX receiver supports settings. Other mice may appear in discovery mode only.

AJAZZ Control 是独立开发的非官方应用，与 AJAZZ 无关联，也未获其背书。点击侧栏底部的书本图标即可查看**许可证**。

在侧栏底部的地球图标菜单中选择 **简体中文**，然后从左侧选择已检测到的设备。目前仅支持通过已验证的 AJ159 APEX 接收器修改设置。其他型号可能仅支持查看连接信息。

## Что работает

| Раздел | Возможности и ограничения |
| --- | --- |
| Параметры | Чтение активного профиля, ступеней и частоты. Изменение DPI обеих осей активной ступени при равных X/Y, шаг 50, диапазон 50–42000. Выбор частоты 125–8000 Гц. |
| Резервные копии | Перед записью приложение повторно сверяет состояние и сохраняет копию в Backups внутри Application Support контейнера. После записи заново читает оба блока. |
| Профили и кнопки | Три локальных профиля, копирование DPI и частоты с мыши, редактирование назначений на схеме. Запись кнопок и переключение аппаратных профилей недоступны. |
| Связь | При запуске и по кнопке обновления читаются параметры. Заряд опрашивается каждые 5 секунд и при возврате в приложение. Время выборки относится к ответу ресивера. Показания экрана могут отличаться. |
| Штатные страницы | Для сверки показано время Mac. Ручная отправка времени требует подтверждения. Две передачи не устранили зависание часов на проверенном доке. Обратное чтение часов и изменение оформления недоступны. Высота отрыва отображается по данным D3. |
| Картинки и GIF | Просмотр, масштабирование, перетаскивание и обрезка GIF, PNG, JPEG, BMP, WebP, HEIC и TIFF. Экспорт PNG или GIF на Mac. На док передаётся один кадр RGB565 128 × 128. |

На реальной мыши проверены переходы 1200 → 1250 → 1200 DPI и 1000 → 500 → 1000 Гц с обратным чтением. Остальные значения проверялись на уровне формата. Измерение физической частоты событий не выполнялось. Визуально подтверждён вывод картинки в слот 5. Для остальных слотов использована та же схема адресации. Прошивка, сброс и стирание памяти не поддерживаются.

## Использование

1. Подключите док по USB, включите мышь в режиме 2,4 ГГц. Запускайте один экземпляр приложения. Без дока доступны локальные профили и редактор.
2. На вкладке «Параметры» выберите DPI или частоту и проверьте изменение в диалоге. Каждый параметр записывается отдельно. При расхождении ответа обновите показания перед следующей попыткой.
3. Для отката нажмите «Из резервной копии…». Показаны до 50 последних корректных копий для той же модели, профиля и ступени с равными осями. История общая для мышей одной модели. Выбор переносит только DPI и частоту в редактор. Проверьте и примените каждое изменение отдельно. Архивные пакеты напрямую не отправляются.
4. На вкладке «Профили» можно перенести значения в редактор или сохранить все три профиля в ajazz-profiles-v1.json на Mac. До сохранения правки остаются в памяти приложения.
5. Для дока откройте «Картинки и GIF». Лимиты импорта — 16 МиБ, 120 кадров, 16 Мп при декодировании в Flutter. HEIC и TIFF преобразуются в статичный кадр. Для GIF остановите воспроизведение на нужном кадре. ⌘1–⌘5 выбирают цель записи в редакторе. Запись заменяет содержимое слота без возможности прочитать прежнее изображение. Подтвердив её, дождитесь передачи 586 пакетов и проверьте экран.
6. Короткое нажатие кнопки у USB-C перебирает часы, заполненные слоты и GIF. Двойное нажатие показывает параметры мыши. Выбор активной страницы через USB пока не подтверждён.

## Сборка и проверки

Нужны Flutter с Dart 3.11.4 или новее в ветке 3.x, macOS и Xcode с инструментами командной строки. Из корня проекта выполните в zsh

```sh
flutter pub get
flutter analyze --no-pub
mkdir -p build
flutter test --no-pub test tool/layout_test.dart
swiftc macos/Runner/Ajazz.swift tool/tests/main.swift -o build/mock && build/mock
swiftc macos/Runner/{Ajazz,Radio}.swift tool/mockradio/main.swift -o build/mockradio && build/mockradio
swiftc macos/Runner/{Ajazz,Radio,Display}.swift tool/docktest/main.swift -o build/docktest && build/docktest
swiftc macos/Runner/{Ajazz,Media}.swift tool/mediatest/main.swift -o build/mediatest && build/mediatest
flutter build macos --release --no-pub
app="build/macos/Build/Products/Release/AJAZZ Control.app"
codesign --verify --deep --strict "$app"
open "$app"
```

Подпись ad hoc для локального запуска, без нотарификации. Сборка из Git использует отдельный идентификатор local.ajazz.ajazzControl. Для сохранения контейнера предыдущей установки локально можно указать прежний PRODUCT_BUNDLE_IDENTIFIER в macos/Runner/Configs/Identity.local.xcconfig. Этот файл не входит в Git.

Диагностика без окна при закрытом приложении доступна через `"$app/Contents/MacOS/AJAZZ Control" --diagnose`. Флаг `--list-devices` выводит список кандидатов в JSON без открытия HID для команд. Пустой список допустим. Флаги `--battery-check` и `--dock-version` отдельно читают четыре выборки заряда и версии дисплея. При отсутствии ресивера команда `--diagnose` завершается с кодом 1. Тесты выше используют программные устройства и синтетические кадры.

## Что требует проверки на Windows

Для загрузки анимации, часов, выбора страницы, кнопок и аппаратных профилей нужны отдельные наблюдения штатной утилиты AJ159 APEX. После согласования изолируйте ресивер на отдельной USB-шине. Не записывайте ввод с других устройств. Сравните фон, запуск утилиты, чтение и каждое отдельное действие в USBPcap/Wireshark. Учтите возможную автоматическую установку времени при запуске. Для GIF используйте только синтетические образцы 200/500, 500/200 и 200/200 мс из build/dock-samples после теста mediatest. Сравните адреса, длины, границы кадров, задержки и подтверждения. Для замены слота требуется отдельное согласие. Сырые трассы и архивы производителя храните вне Git.

## Источники и лицензии

Протокол реализован самостоятельно по наблюдениям и опубликованным сведениям о формате. Исходники и бинарные файлы сторонних драйверов не включены. Ссылки ниже служат справкой. У Aiacos указана GPL-3.0-or-later, у mstoiakevych и lukasrakauskas — MIT. В [Cargo.toml N1xUser](https://github.com/N1xUser/attack-shark-ajazz-mouse-hub/blob/main/Cargo.toml) для пакетов Rust заявлена MIT, [x6-hid](https://github.com/N1xUser/attack-shark-ajazz-mouse-hub/blob/main/crates/x6-hid/Cargo.toml) наследует её. Это не устанавливает условия для отдельных исследовательских заметок.

Значок книги внизу боковой панели открывает раздел «Лицензии». В нём доступны поиск по названию компонента, [уведомления проекта](THIRD_PARTY_NOTICES.md) и записи из реестра лицензий Flutter. Подключение устройства и интернет не требуются. Полные тексты лицензий сохранены на языке оригинала.

Для Material Icons в [документации Google](https://developers.google.com/fonts/docs/material_icons) указана Apache 2.0, а в файле MaterialIcons_LICENSE.txt использованного SDK Flutter — CC BY 4.0. [Вопрос о расхождении](https://github.com/flutter/flutter/issues/198574) остаётся открытым. В уведомления включены обе редакции, сведения об авторстве и сокращении набора символов при сборке.

Каркас macOS создан средствами Flutter (BSD-3-Clause). Зависимости перечислены в pubspec.lock, Flutter собирает уведомления об их лицензиях в ресурсах приложения. Иконка и иллюстрация мыши подготовлены для проекта. Тестовый GIF с двумя одноцветными кадрами создан через ImageIO в tool/mediatest. Названия устройств принадлежат их правообладателям.

- [Руководство AJ159 APEX](https://device.report/manual/13962933)
- [Каталог AJAZZ 2.1.94](https://orders.epomaker.com/software/AJ159_APEX_PAW3950_Win_driver.zip) — числовые ID моделей и общее использование PID, только справочные сведения.
- [Страница драйверов AJAZZ](https://ajazz.net/pages/ajazz-drivers)
- [Протокол экрана по данным драйвера AJ159 APEX](https://github.com/N1xUser/attack-shark-ajazz-mouse-hub/blob/main/research/rae_07_dock_screen.md) и [реализация передачи одного кадра](https://github.com/N1xUser/attack-shark-ajazz-mouse-hub/blob/main/crates/x6-hid/src/hid.rs)
- [Маршрутизация 5007 и форматы блоков](https://github.com/lukasrakauskas/oma-ajazz-aj159-apex/blob/master/src/main.rs) и [альтернативная реализация пакетов](https://github.com/Aiacos/ajazz-control-center/blob/develop/src/devices/mouse/src/aj_series_protocol.cpp)
- [Реестр устройств](https://github.com/Aiacos/ajazz-control-center/blob/develop/docs/_data/devices.yaml) и [матрица](https://github.com/Aiacos/ajazz-control-center/blob/develop/docs/protocols/mouse/aj_series_device_matrix.md)
- [Команды §3.15 и §4](https://github.com/Aiacos/ajazz-control-center/blob/develop/docs/protocols/mouse/aj_series_opcode_table.md) и [варианты дисплея](https://github.com/Aiacos/ajazz-control-center/blob/develop/docs/protocols/mouse/aj_series_vendor.md)
- [Альтернативные ID и форматы полей](https://github.com/N1xUser/attack-shark-ajazz-mouse-hub/blob/main/research/rae_06_aj159_protocol.md) — не переносить PID 5008 на этот ресивер.
- [Часы на macOS через Swift/IOKit](https://github.com/mstoiakevych/ajazz-clock-sync)
