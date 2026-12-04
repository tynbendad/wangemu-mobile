import 'dart:ffi' as ffi;
import 'dart:io';
import 'dart:typed_data';
import 'package:ffi/ffi.dart';

typedef _EmuInitNative = ffi.Void Function();
typedef _EmuInitDart = void Function();

typedef _EmuStepNative = ffi.Void Function(ffi.Int32 ms);
typedef _EmuStepDart = void Function(int ms);

typedef _GetCrtStateNative = ffi.Pointer<ffi.Uint8> Function(
  ffi.Pointer<ffi.Int32> cols,
  ffi.Pointer<ffi.Int32> rows,
  ffi.Pointer<ffi.Int32> cursX,
  ffi.Pointer<ffi.Int32> cursY,
  ffi.Pointer<ffi.Int32> dingCount,
);
typedef _GetCrtStateDart = ffi.Pointer<ffi.Uint8> Function(
  ffi.Pointer<ffi.Int32> cols,
  ffi.Pointer<ffi.Int32> rows,
  ffi.Pointer<ffi.Int32> cursX,
  ffi.Pointer<ffi.Int32> cursY,
  ffi.Pointer<ffi.Int32> dingCount,
);

typedef _GetChargenNative = ffi.Pointer<ffi.Uint8> Function();
typedef _GetChargenDart = ffi.Pointer<ffi.Uint8> Function();

typedef _SetTurboNative = ffi.Void Function(ffi.Int32 enabled);
typedef _SetTurboDart = void Function(int enabled);

typedef _SetSpeedModeNative = ffi.Void Function(ffi.Int32 mode);
typedef _SetSpeedModeDart = void Function(int mode);

typedef _TriggerResetNative = ffi.Void Function(ffi.Int32 hardReset);
typedef _TriggerResetDart = void Function(int hardReset);

typedef _SendKeystrokeNative = ffi.Void Function(ffi.Int32 keycode);
typedef _SendKeystrokeDart = void Function(int keycode);

typedef _MountDiskNative = ffi.Int32 Function(ffi.Int32 drive, ffi.Pointer<Utf8> filename);
typedef _MountDiskDart = int Function(int drive, ffi.Pointer<Utf8> filename);

typedef _DriveOpNative = ffi.Void Function(ffi.Int32 drive);
typedef _DriveOpDart = void Function(int drive);

class CrtSnapshot {
  final int cols;
  final int rows;
  final int cursX;
  final int cursY;
  final int dingCount;
  final Uint8List buffer;

  CrtSnapshot({
    required this.cols,
    required this.rows,
    required this.cursX,
    required this.cursY,
    required this.dingCount,
    required this.buffer,
  });

  String extractScreenText() {
    if (cols <= 0 || rows <= 0 || buffer.isEmpty) return '';
    final lines = <String>[];
    for (int y = 0; y < rows; y++) {
      final sb = StringBuffer();
      for (int x = 0; x < cols; x++) {
        final idx = y * cols + x;
        if (idx < buffer.length) {
          final ascii = buffer[idx] & 0x7F;
          sb.write((ascii >= 32 && ascii < 127) ? String.fromCharCode(ascii) : ' ');
        }
      }
      lines.add(sb.toString().replaceFirst(RegExp(r'\s+$'), ''));
    }
    return lines.join('\n').replaceFirst(RegExp(r'\n+$'), '');
  }
}

class WangFfi {
  static final WangFfi instance = WangFfi._internal();

  late final ffi.DynamicLibrary _lib;
  late final _EmuInitDart _emuInit;
  late final _EmuStepDart _emuStep;
  late final _GetCrtStateDart _getCrtState;
  late final _GetChargenDart _getChargen;
  late final _SetTurboDart _setTurbo;
  late final _SetSpeedModeDart _setSpeedMode;
  late final _TriggerResetDart _triggerReset;
  late final _SendKeystrokeDart _sendKeystroke;
  late final _MountDiskDart _mountDisk;
  late final _DriveOpDart _flushDisk;
  late final _DriveOpDart _ejectDisk;

  final ffi.Pointer<ffi.Int32> _colsPtr = calloc<ffi.Int32>();
  final ffi.Pointer<ffi.Int32> _rowsPtr = calloc<ffi.Int32>();
  final ffi.Pointer<ffi.Int32> _cursXPtr = calloc<ffi.Int32>();
  final ffi.Pointer<ffi.Int32> _cursYPtr = calloc<ffi.Int32>();
  final ffi.Pointer<ffi.Int32> _dingPtr = calloc<ffi.Int32>();

  bool _initialized = false;
  Uint8List? _chargenCache;

  WangFfi._internal() {
    if (Platform.isIOS || Platform.isMacOS) {
      _lib = ffi.DynamicLibrary.open('wangemu_core.framework/wangemu_core');
    } else if (Platform.isAndroid || Platform.isLinux) {
      _lib = ffi.DynamicLibrary.open('libwangemu.so');
    } else {
      _lib = ffi.DynamicLibrary.open('wangemu.dll');
    }

    _emuInit = _lib.lookupFunction<_EmuInitNative, _EmuInitDart>('emu_init');
    _emuStep = _lib.lookupFunction<_EmuStepNative, _EmuStepDart>('emu_step');
    _getCrtState = _lib.lookupFunction<_GetCrtStateNative, _GetCrtStateDart>('emu_get_crt_state');
    _getChargen = _lib.lookupFunction<_GetChargenNative, _GetChargenDart>('get_chargen_ptr');
    _setTurbo = _lib.lookupFunction<_SetTurboNative, _SetTurboDart>('set_turbo');
    _setSpeedMode = _lib.lookupFunction<_SetSpeedModeNative, _SetSpeedModeDart>('set_speed_mode');
    _triggerReset = _lib.lookupFunction<_TriggerResetNative, _TriggerResetDart>('trigger_reset');
    _sendKeystroke = _lib.lookupFunction<_SendKeystrokeNative, _SendKeystrokeDart>('send_keystroke');
    _mountDisk = _lib.lookupFunction<_MountDiskNative, _MountDiskDart>('mount_disk');
    _flushDisk = _lib.lookupFunction<_DriveOpNative, _DriveOpDart>('flush_disk');
    _ejectDisk = _lib.lookupFunction<_DriveOpNative, _DriveOpDart>('eject_disk');
  }

  void ensureInitialized() {
    if (_initialized) return;
    _emuInit();
    _initialized = true;
  }

  void step(int ms) {
    if (!_initialized) return;
    _emuStep(ms);
  }

  Uint8List getChargenRom() {
    if (_chargenCache != null) return _chargenCache!;
    final ptr = _getChargen();
    if (ptr == ffi.nullptr) return Uint8List(128 * 8);
    _chargenCache = Uint8List.fromList(ptr.asTypedList(128 * 8));
    return _chargenCache!;
  }

  CrtSnapshot getCrtSnapshot() {
    final ptr = _getCrtState(_colsPtr, _rowsPtr, _cursXPtr, _cursYPtr, _dingPtr);
    final cols = _colsPtr.value;
    final rows = _rowsPtr.value;
    final cursX = _cursXPtr.value;
    final cursY = _cursYPtr.value;
    final ding = _dingPtr.value;

    if (ptr == ffi.nullptr || cols <= 0 || rows <= 0) {
      return CrtSnapshot(
        cols: 64,
        rows: 16,
        cursX: 0,
        cursY: 0,
        dingCount: ding,
        buffer: Uint8List(64 * 16),
      );
    }

    final len = cols * rows;
    final copy = Uint8List.fromList(ptr.asTypedList(len));
    return CrtSnapshot(
      cols: cols,
      rows: rows,
      cursX: cursX,
      cursY: cursY,
      dingCount: ding,
      buffer: copy,
    );
  }

  void sendKeystroke(int keycode) => _sendKeystroke(keycode);
  void setTurbo(bool enabled) => _setTurbo(enabled ? 2 : 0);
  void setSpeedMode(int mode) => _setSpeedMode(mode);
  void triggerReset({bool hardReset = true}) => _triggerReset(hardReset ? 1 : 0);

  bool mountDisk(int drive, String path) {
    final cPath = path.toNativeUtf8();
    try {
      return _mountDisk(drive, cPath) != 0;
    } finally {
      calloc.free(cPath);
    }
  }

  void flushDisk(int drive) => _flushDisk(drive);
  void ejectDisk(int drive) => _ejectDisk(drive);
}
