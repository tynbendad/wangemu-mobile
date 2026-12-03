# Wang 2200 Mobile (Android & iOS)

A native mobile port of the **Wang 2200T / PCS-II** minicomputer emulator built with **Flutter** and **Dart FFI** wrapping the C++ `wangemu` core.

## Features
- **Authentic 64×16 Green-Phosphor CRT:** Hardware 10×11 character cells rendered directly from the Wang 2236 character generator ROM (`chargen`), including stippled underlines and blinking cursor.
- **Customizable 4×4 Keypad:**
  - **Bank 1 (`GAME / NUM`):** Numeric keypad and single-key game controls (`8/2/4/6/5`, `A`, `S`, `D`, `F`, `H`, `RETURN`).
  - **Bank 2 (`BASIC / SYS`):** Instant BASIC and console keys (`RUN`, `LIST`, `LIST DC F`, `LOAD DC F`, `SAVE DC F`, `EDIT`, `HALT/STEP`, `RESET`, cursor arrows).
  - **Bank 3 (`CUSTOM 4×4`):** Long-press **any key on any bank** to customize its label, sub-label, color, keycode, or multi-character command macro (persisted locally).
- **Bundled `.wvd` Floppy Disks & One-Tap Presets:** Includes 14 `.wvd` disk images with quick-launch presets for *Adventure*, *Sky Dive*, and *Depth Charge*, plus an external `.wvd` file picker for Drive F and Drive R.
- **Adaptive Orientation:** Supports both portrait (CRT above keypad) and landscape split-screen (CRT left, keypad right).

## Building Locally
```bash
flutter pub get
flutter build apk --release
```
