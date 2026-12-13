# Wang 2200 Mobile (Android & iOS)

A native mobile port of the **Wang 2200T / PCS-II** minicomputer emulator built with **Flutter** and **Dart FFI** wrapping the C++ `wangemu` core.

## Features
- **Authentic 64×16 Green-Phosphor CRT:** Hardware 10×11 character cells rendered directly from the Wang 2236 character generator ROM (`chargen`), including stippled underlines and blinking cursor.
- **Customizable 4×4 Keypad:**
  - **Bank 1 (`GAME`):** General and game-specific controls; tap the heading to cycle or long-press to pick any preset keypad directly.
  - **Bank 2 (`NUMPAD`):** Numeric keypad and single-key game controls (`8/2/4/6/5`, `A`, `S`, `D`, `F`, `H`, `RETURN`).
  - **Bank 3 (`BASIC / SYS`):** Instant BASIC and console keys (`RUN`, `LIST`, `LIST DC F`, `LOAD DC F`, `SAVE DC F`, `EDIT`, `HALT/STEP`, `RESET`).
  - **Bank 4 (`CUSTOM`):** Long-press **any key on any bank** to customize its label, sub-label, color, keycode, or multi-character command macro (persisted locally).
- **Bundled `.wvd` Floppy Disks & Quick Launch:** Includes 4 `.wvd` disk images (including `AI.wvd`) and a blank image, a categorized Quick Launch picker for 15 presets (11 classic games including *Galaga* and *D2200M (3D)* plus 4 AI programs: *NN Demo*, *TinyLM Chatbot*, *AI 8-Puzzle*, and *NN Connect 4*), plus an external `.wvd` file picker for Drive F and Drive R.
- **Adaptive Orientation:** Supports both portrait (CRT above keypad) and landscape split-screen (CRT left, keypad right).

![Screenshot of EMU 2200T on Android](images/screenshot-android.jpg)

## Installation (GitHub Releases)
Pre-built binaries are published on the **Releases** page of this repository:

- **Android (`app-release.apk`):**
  1. Download `app-release.apk` on your Android device.
  2. Open the file and allow **"Install unknown apps"** if prompted by your browser or file manager.
  3. Releases are consistently signed so future `.apk` updates can be installed directly over existing versions without losing saved keypads or settings.
- **iOS (`wangemu-ios-unsigned.ipa`):**
  1. Download `wangemu-ios-unsigned.ipa`.
  2. Sideload onto your iPhone or iPad using **AltStore**, **SideStore**, **Sideloadly** (free Apple ID, requires weekly refresh), or **TrollStore** (on supported iOS versions).

## Building Locally
```bash
flutter pub get
flutter build apk --release
```
*(Without `android/key.properties`, local Android builds automatically fall back to debug signing.)*

*(iOS app has not yet been tested, please open an issue if you do try it at all.)*
