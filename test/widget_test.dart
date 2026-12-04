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
    for (int i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    final catalogScreen = WangFfi.instance.getCrtSnapshot().extractScreenText();
    debugPrint('--- CRT DISK CATALOG ---\n$catalogScreen\n------------------------');
    expect(catalogScreen, contains('SKY-DIVE'));
  });

  testWidgets('GAME button cycles through game keypads', (WidgetTester tester) async {
    await tester.pumpWidget(const WangEmuApp());
    await tester.pump(const Duration(milliseconds: 500));

    // Initially 'GAME'
    expect(find.text('GAME'), findsOneWidget);

    // Tap 1: Cycles to Adventure
    await tester.tap(find.text('GAME'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('ADVENTURE'), findsOneWidget);

    // Tap 2: Cycles to Sky Dive
    await tester.tap(find.text('ADVENTURE'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('SKY DIVE'), findsOneWidget);

    // Tap 3: Cycles to Depth Charge
    await tester.tap(find.text('SKY DIVE'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('DEPTH CHG'), findsOneWidget);

    // Tap 4: Cycles back to default 'GAME'
    await tester.tap(find.text('DEPTH CHG'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('GAME'), findsOneWidget);
  });

  testWidgets('Switching keypads does not change game instructions set by hamburger menu', (WidgetTester tester) async {
    await tester.pumpWidget(const WangEmuApp());
    for (int i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    // Open hamburger menu
    await tester.tap(find.byIcon(Icons.menu));
    for (int i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    // Select Play: Adventure
    await tester.tap(find.text('Play: Adventure'));
    await tester.pump(const Duration(milliseconds: 100));

    for (int i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    // Verify adventure instructions are displayed
    expect(find.textContaining('Adventure (B&D Fules, 1981)'), findsOneWidget);

    // Now tap keypad button (which is currently ADVENTURE) to switch/cycle keypad
    await tester.tap(find.text('ADVENTURE'));
    await tester.pump(const Duration(milliseconds: 500));

    // Keypad button changes to SKY DIVE, but instructions should still remain visible and unchanged
    expect(find.text('SKY DIVE'), findsOneWidget);
    expect(find.textContaining('Adventure (B&D Fules, 1981)'), findsOneWidget);
  });
}
