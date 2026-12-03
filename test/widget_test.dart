import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wangemu_mobile/main.dart';
import 'package:wangemu_mobile/wang_ffi.dart';

void main() {
  testWidgets('Wang 2200T boots, executes BASIC, and catalogs Drive F', (WidgetTester tester) async {
    await tester.pumpWidget(const WangEmuApp());

    for (int i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    final initialScreen = WangFfi.instance.getCrtSnapshot().extractScreenText();
    expect(initialScreen, contains('READY'));

    for (final ch in 'PRINT 2200*2'.codeUnits) {
      WangFfi.instance.sendKeystroke(ch);
      await tester.pump(const Duration(milliseconds: 30));
    }
    WangFfi.instance.sendKeystroke(13);
    for (int i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(WangFfi.instance.getCrtSnapshot().extractScreenText(), contains('4400'));

    final ok = WangFfi.instance.mountDisk(0, 'assets/disks/best_of_BD_fules.wvd');
    expect(ok, isTrue);

    for (final ch in 'LIST DC F'.codeUnits) {
      WangFfi.instance.sendKeystroke(ch);
      await tester.pump(const Duration(milliseconds: 30));
    }
    WangFfi.instance.sendKeystroke(13);

    WangFfi.instance.setTurbo(true);
    for (int i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    final catalogScreen = WangFfi.instance.getCrtSnapshot().extractScreenText();
    debugPrint('--- CRT DISK CATALOG ---\n$catalogScreen\n------------------------');
    expect(catalogScreen, contains('SKY-DIVE'));
  });
}
