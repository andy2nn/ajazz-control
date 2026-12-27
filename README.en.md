# AJAZZ Control

[Русский](README.md) · **English** · [Third-party notices](THIRD_PARTY_NOTICES.md)

AJAZZ Control is a macOS utility for the **AJ159 APEX**. Connect the 2.4 GHz dock over USB to check battery status, adjust DPI and polling rate, or send a still image to the dock. You can edit profiles and prepare images offline.

This is an independent project. AJAZZ does not develop or endorse it. Product names and trademarks belong to their respective owners and identify compatible hardware.

Version **1.6.2** runs on macOS 12 or later on Apple Silicon. Flutter provides the interface. Swift and IOKit handle HID discovery and communication. The globe menu at the bottom of the sidebar lets you choose English, Russian or Simplified Chinese. The app remembers your choice locally. System dialogs use the macOS language.

## Device support

| Connection | What the app can do |
| --- | --- |
| AJ159 APEX through the AJAZZ 2.4G 8K USB dock | Read settings, change DPI or polling rate, and send a still image to the dock. |
| Other mice paired to a recognized dock | Show connection details and any telemetry the receiver returns. The model ID may suggest AJ139 V2 MAX, AJ159 PRO/APEX or AJ179 PRO/APEX/TITAN. |
| Other USB or Bluetooth devices | List likely AJAZZ mice. Direct configuration over Bluetooth or a mouse cable is unavailable. Pair Bluetooth devices in macOS first. |

The sidebar refreshes every five seconds. Press **⌘R** to rescan or select a device on the left. Discovery checks the name, manufacturer, HID usage and 16 known VID/PID pairs. Other manufacturers may reuse identifiers. Matches without a confirmed brand are marked as tentative. A device with no recognizable name or ID may be missed.

Discovery runs without taking exclusive control of input. The app sends no commands to discovery-only devices and does not request Bluetooth addresses, serial numbers or input events. It rechecks the selected interface before each operation and never transfers settings automatically between devices.

Hardware settings require USB VID/PID `3151:5007`, HID usage page/usage `FFFF:0002`, the expected descriptor, a 64-byte feature report and paired mouse ID `1755`. Controls are disabled if multiple matching docks are connected.

## Features and limits

| Area | Behavior |
| --- | --- |
| Settings | Read the active profile, DPI stages and polling rate. Set both axes of the active stage together when X and Y already match. DPI spans 50–42,000 in steps of 50. Polling options span 125–8,000 Hz. |
| Backups | Before writing, the app checks the latest state and creates a backup under `Backups` in the app container’s Application Support folder. It reads both settings blocks back after writing. |
| Buttons and profiles | Edit button assignments on the diagram, copy DPI and rate from the mouse, and save three profiles on the Mac. Button assignments and hardware profile switching cannot be written to the mouse. |
| Battery | Settings refresh on launch and on request. Battery checks run every five seconds and when the app returns to the foreground. The timestamp reflects the receiver’s reply. The dock may show a different value. |
| Built-in screens | The displayed reference time comes from your Mac. Sending the time requires confirmation. Two attempts did not fix the frozen clock on the tested dock. The app cannot read back the clock or change built-in layouts. Lift-off distance comes from report D3. |
| Images & GIFs | Preview, zoom, pan and crop GIF, PNG, JPEG, BMP, WebP, HEIC and TIFF files. Export PNG or GIF locally. Each dock upload contains one 128 × 128 RGB565 frame. |

**Hardware checks.** Readback confirmed 1,200 → 1,250 → 1,200 DPI and 1,000 → 500 → 1,000 Hz. Other values were tested at the packet level. Actual USB event frequency was not measured. An image appeared in slot 5 on the physical dock. The other slots use the same addressing scheme and still need visual confirmation. The app has no firmware flashing, factory reset or memory erase feature.

## Using the app

1. Connect the dock to your Mac over USB, set the mouse to 2.4 GHz mode and run one instance of AJAZZ Control.
2. In **Settings**, choose **Apply DPI** or **Apply rate**. Review the change before selecting **Write to mouse**. Each setting is applied separately. If readback differs, refresh the device state before trying again.
3. **Restore backup…** shows up to 50 valid backups matching the model, profile and stage with equal X and Y values. Mice of the same model share the history. Selecting a backup loads DPI and rate into the editor. Review and apply each value separately. The app never sends archived packets directly.
4. In **Profiles**, use **Load into settings** to prepare a change or **Save profiles on Mac** to save all three profiles to `ajazz-profiles-v1.json`. Unsaved edits stay in memory.
5. In **Dock → Images & GIFs**, choose **Open file**. Import limits are 16 MiB, 120 frames and 16 megapixels for Flutter decoding. HEIC and TIFF are converted to still images. Pause a GIF on the frame you want. **⌘1–⌘5** select the destination slot. Confirming an upload replaces its contents. The existing image cannot be read back. Keep the dock connected until all 586 packets have been sent, then check the display.
6. Press the button beside USB-C once to cycle through the clock, occupied slots and GIF page. Double-press to view mouse settings. Selecting the active page over USB remains unverified.

## Build and test

Use macOS with Xcode and its command line tools. Install a Flutter SDK with Dart 3.11.4 or a later Dart 3.x release. From the project root, run these commands in zsh.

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

The local release is ad hoc signed and has not been notarized. A checkout uses the bundle identifier `local.ajazz.ajazzControl`. To keep an earlier installation’s container, set its existing `PRODUCT_BUNDLE_IDENTIFIER` in `macos/Runner/Configs/Identity.local.xcconfig`. Git ignores this local override.

### Command-line diagnostics

Close the graphical app first. Run `"$app/Contents/MacOS/AJAZZ Control"` with one of these flags.

| Flag | Result |
| --- | --- |
| `--list-devices` | List candidate devices in JSON without opening a command interface. An empty list is valid. |
| `--diagnose` | Read the receiver state. Returns exit code 1 when no receiver is present. |
| `--battery-check` | Read four battery samples. |
| `--dock-version` | Read the display version fields. |

The automated tests use simulated devices and synthetic images.

## What still needs Windows verification

Animated uploads, clock behavior, page selection, button assignments and onboard profiles each need a separate observation of the official AJ159 APEX utility. With the device owner’s consent, isolate the receiver on a dedicated USB bus and exclude input from other devices. In USBPcap and Wireshark, compare idle traffic, startup, reads and individual actions. The utility may set the clock automatically on startup.

Use only the synthetic GIFs in `build/dock-samples` generated by the media test. Compare the 200/500, 500/200 and 200/200 ms samples for addresses, lengths, frame boundaries, delays and acknowledgements. Get permission before replacing any slot. Keep raw captures and vendor archives out of Git.

## Licenses and protocol sources

Select the **book icon** at the bottom of the sidebar to open **Licenses**. Search by component name to read the [project notices](THIRD_PARTY_NOTICES.md) and Flutter’s bundled license registry offline. Legal texts remain in their original language.

The macOS template comes from Flutter under BSD-3-Clause. [pubspec.lock](pubspec.lock) records dependency versions. The app icon and mouse illustration were created for this project. The two-color test GIF was generated with ImageIO in `tool/mediatest`.

[Google’s guide](https://developers.google.com/fonts/docs/material_icons) lists Apache 2.0 for Material Icons. The Flutter SDK archive includes a CC BY 4.0 file for the font. The [licensing question](https://github.com/flutter/flutter/issues/198574) remains unresolved. The notices include both texts, credit Google and describe the font subsetting performed during the build.

The protocol was implemented independently from observed behavior and published packet descriptions. The project includes no third-party driver code, vendor binaries or firmware. Aiacos uses GPL-3.0-or-later. The projects by mstoiakevych and lukasrakauskas use MIT. N1xUser’s [Rust workspace](https://github.com/N1xUser/attack-shark-ajazz-mouse-hub/blob/main/Cargo.toml) declares MIT, inherited by [x6-hid](https://github.com/N1xUser/attack-shark-ajazz-mouse-hub/blob/main/crates/x6-hid/Cargo.toml). That declaration does not establish a license for separate research notes.

- [AJ159 APEX manual](https://device.report/manual/13962933)
- [AJAZZ 2.1.94 driver archive](https://orders.epomaker.com/software/AJ159_APEX_PAW3950_Win_driver.zip) for model IDs and shared product identifiers
- [AJAZZ driver page](https://ajazz.net/pages/ajazz-drivers)
- [Dock display protocol](https://github.com/N1xUser/attack-shark-ajazz-mouse-hub/blob/main/research/rae_07_dock_screen.md) and [single-frame transfer reference](https://github.com/N1xUser/attack-shark-ajazz-mouse-hub/blob/main/crates/x6-hid/src/hid.rs)
- [Receiver routing and block formats](https://github.com/lukasrakauskas/oma-ajazz-aj159-apex/blob/master/src/main.rs) and [alternative packet implementation](https://github.com/Aiacos/ajazz-control-center/blob/develop/src/devices/mouse/src/aj_series_protocol.cpp)
- [Device registry](https://github.com/Aiacos/ajazz-control-center/blob/develop/docs/_data/devices.yaml) and [compatibility matrix](https://github.com/Aiacos/ajazz-control-center/blob/develop/docs/protocols/mouse/aj_series_device_matrix.md)
- [Commands in sections 3.15 and 4](https://github.com/Aiacos/ajazz-control-center/blob/develop/docs/protocols/mouse/aj_series_opcode_table.md) and [display variants](https://github.com/Aiacos/ajazz-control-center/blob/develop/docs/protocols/mouse/aj_series_vendor.md)
- [Alternative IDs and packet fields](https://github.com/N1xUser/attack-shark-ajazz-mouse-hub/blob/main/research/rae_06_aj159_protocol.md) with a different PID. The tested receiver uses 5007.
- [Clock sync through Swift and IOKit](https://github.com/mstoiakevych/ajazz-clock-sync)
