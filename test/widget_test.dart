import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wangemu_mobile/main.dart';
import 'package:wangemu_mobile/wang_ffi.dart';

void main() {
  testWidgets('Wang 2200T boots, executes BASIC, and catalogs Drive F', (WidgetTester tester) async {
    await tester.pumpWidget(const WangEmuApp());
    WangFfi.instance.setTurbo(true);
    addTearDown(() => WangFfi.instance.setTurbo(false));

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

    for (int i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    final catalogScreen = WangFfi.instance.getCrtSnapshot().extractScreenText();
    debugPrint('--- CRT DISK CATALOG ---\n$catalogScreen\n------------------------');
    expect(catalogScreen, contains('SKY-DIVE'));

    final aiOk = WangFfi.instance.mountDisk(0, 'assets/disks/AI.wvd');
    expect(aiOk, isTrue);

    for (final ch in 'LIST DC F'.codeUnits) {
      WangFfi.instance.sendKeystroke(ch);
      await tester.pump(const Duration(milliseconds: 30));
    }
    WangFfi.instance.sendKeystroke(13);
    for (int i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    final aiCatalog = WangFfi.instance.getCrtSnapshot().extractScreenText();
    expect(aiCatalog, contains('D2200M'));
    expect(aiCatalog, contains('NNDEMO'));
    expect(aiCatalog, contains('TINYLM'));
    expect(aiCatalog, contains('TINYLMW'));
  });

  testWidgets('GAME button cycles through game keypads', (WidgetTester tester) async {
    await tester.pumpWidget(const WangEmuApp(showQuickLaunchOnStart: false));
    await tester.pump(const Duration(milliseconds: 500));

    // Initially 'GAME'
    expect(find.text('GAME'), findsOneWidget);

    String currentButtonText = 'GAME';
    for (final preset in kPresets) {
      await tester.tap(find.text(currentButtonText));
      await tester.pump(const Duration(milliseconds: 500));

      final expectedText = switch (preset.label) {
        'Adventure' => 'ADVENTURE',
        'Sky Dive' => 'SKY DIVE',
        'Depth Charge' => 'DEPTH CHG',
        'TinyLM Chatbot' => 'TINYLM',
        _ => preset.label.toUpperCase(),
      };
      expect(find.text(expectedText), findsOneWidget);
      currentButtonText = expectedText;
    }

    // Final tap cycles back to default 'GAME'
    await tester.tap(find.text(currentButtonText));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('GAME'), findsOneWidget);
  });

  testWidgets('Quick Launch opens on start, closes to BASIC, and reopens via LAUNCH button', (WidgetTester tester) async {
    await tester.pumpWidget(const WangEmuApp());
    WangFfi.instance.setTurbo(true);
    addTearDown(() => WangFfi.instance.setTurbo(false));
    for (int i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    // Opens automatically on startup
    expect(find.text('QUICK LAUNCH'), findsOneWidget);
    expect(find.text('AI PROGRAMS'), findsOneWidget);
    expect(find.text('CLASSIC GAMES'), findsOneWidget);

    // Dismiss to BASIC and reopen via AppBar LAUNCH button
    await tester.tap(find.byTooltip('Close to BASIC'));
    for (int i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('QUICK LAUNCH'), findsNothing);

    await tester.tap(find.text('LAUNCH'));
    for (int i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('QUICK LAUNCH'), findsOneWidget);

    // Select Adventure
    await tester.ensureVisible(find.text('Adventure'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.text('Adventure'));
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

  testWidgets('Long-pressing GAME tab opens keypad picker and switches directly', (WidgetTester tester) async {
    await tester.pumpWidget(const WangEmuApp(showQuickLaunchOnStart: false));
    await tester.pump(const Duration(milliseconds: 500));

    await tester.longPress(find.text('GAME'));
    for (int i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(find.text('SELECT GAME KEYPAD'), findsOneWidget);
    await tester.tap(find.text('TinyLM Chatbot'));
    for (int i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(find.text('TINYLM'), findsOneWidget);
    expect(find.text('HI'), findsOneWidget);
    expect(find.text('MARS'), findsOneWidget);
    expect(find.text('2+2'), findsOneWidget);
    expect(find.text('/TEMP'), findsOneWidget);

    await tester.longPress(find.text('TINYLM'));
    for (int i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    await tester.ensureVisible(find.text('D2200M (3D)'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.text('D2200M (3D)'));
    for (int i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(find.text('D2200M (3D)'), findsOneWidget);
    expect(find.text('FWD'), findsOneWidget);
    expect(find.text('FIRE'), findsOneWidget);
    expect(find.text('TURN L'), findsOneWidget);
    expect(find.text('TURN R'), findsOneWidget);
    expect(find.text('YES'), findsOneWidget);
    expect(find.text('NO'), findsOneWidget);
  });

  testWidgets('Hamburger menu includes Copy CRT Text and Paste Text', (WidgetTester tester) async {
    await tester.pumpWidget(const WangEmuApp(showQuickLaunchOnStart: false));
    await tester.pump(const Duration(milliseconds: 500));

    await tester.tap(find.byIcon(Icons.menu));
    for (int i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(find.text('Copy CRT Text'), findsOneWidget);
    expect(find.text('Paste Text'), findsOneWidget);
  });
}
