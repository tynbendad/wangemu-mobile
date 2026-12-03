import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'wang_ffi.dart';

class WangCrtWidget extends StatelessWidget {
  final CrtSnapshot snapshot;
  final Uint8List chargen;

  const WangCrtWidget({
    super.key,
    required this.snapshot,
    required this.chargen,
  });

  @override
  Widget build(BuildContext context) {
    final aspect = (snapshot.cols * 10) / (snapshot.rows * 22);
    return Container(
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF2D3B2D), width: 3),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00FF66).withValues(alpha: 0.22),
            blurRadius: 16,
            spreadRadius: 1,
          ),
        ],
      ),
      padding: const EdgeInsets.all(6),
      child: AspectRatio(
        aspectRatio: aspect,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: CustomPaint(
            painter: _CrtPainter(snapshot: snapshot, chargen: chargen),
            size: Size.infinite,
          ),
        ),
      ),
    );
  }
}

class _CrtPainter extends CustomPainter {
  final CrtSnapshot snapshot;
  final Uint8List chargen;

  _CrtPainter({required this.snapshot, required this.chargen});

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = const Color(0xFF050A05);
    canvas.drawRect(Offset.zero & size, bgPaint);

    final cols = snapshot.cols > 0 ? snapshot.cols : 64;
    final rows = snapshot.rows > 0 ? snapshot.rows : 16;

    final cellW = size.width / cols;
    final cellH = size.height / rows;
    final pxW = cellW / 10.0;
    final pxH = cellH / 11.0;

    final fgPaint = Paint()..color = const Color(0xFF00FF66);
    final ulPaint = Paint()..color = const Color(0xFF00B84A);

    final buf = snapshot.buffer;

    for (int y = 0; y < rows; y++) {
      final baseY = y * cellH;
      for (int x = 0; x < cols; x++) {
        final idx = y * cols + x;
        if (idx >= buf.length) continue;
        final charCode = buf[idx];
        if (charCode == 0 || charCode == 32) continue;

        final ch = charCode & 0x7F;
        final baseX = x * cellW;

        for (int bmr = 0; bmr < 11; bmr++) {
          int pixrow = 0;
          if (bmr >= 2 && bmr < 10) {
            final romIdx = 8 * ch + (bmr - 2);
            if (romIdx < chargen.length) {
              pixrow = chargen[romIdx] << 1;
            }
          } else if (charCode >= 0x90 && bmr == 10) {
            pixrow = 0x55 << 1;
          }

          if (pixrow == 0) continue;
          final paint = (charCode >= 0x90 && bmr == 10) ? ulPaint : fgPaint;

          for (int bit = 0; bit < 10; bit++) {
            if ((pixrow & (1 << (9 - bit))) != 0) {
              canvas.drawRect(
                Rect.fromLTWH(
                  baseX + bit * pxW,
                  baseY + bmr * pxH,
                  pxW + 0.35,
                  pxH * 0.85,
                ),
                paint,
              );
            }
          }
        }
      }
    }

    // Blinking underline cursor (350ms cadence)
    if (snapshot.cursX >= 0 &&
        snapshot.cursX < cols &&
        snapshot.cursY >= 0 &&
        snapshot.cursY < rows) {
      final blinkOn = (DateTime.now().millisecondsSinceEpoch ~/ 350) % 2 == 0;
      if (blinkOn) {
        final cursorPaint = Paint()
          ..color = const Color(0xFF00FF66).withValues(alpha: 0.8);
        canvas.drawRect(
          Rect.fromLTWH(
            snapshot.cursX * cellW,
            snapshot.cursY * cellH + cellH - (pxH * 2),
            cellW,
            pxH * 2,
          ),
          cursorPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CrtPainter oldDelegate) => true;
}
