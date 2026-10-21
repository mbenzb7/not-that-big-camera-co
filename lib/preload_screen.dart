import 'dart:math';

import 'package:flutter/material.dart';

import 'game_state.dart';
import 'office_screen.dart';
import 'owner_screen.dart';
import 'storage.dart';
import 'theme.dart';

/// Preload / title screen, like a camera's focal-plane shutter, in pixels:
/// 1. a closed curtain of metal blades with a loading bar while the save loads,
/// 2. the blades fly up one after another ("click") with a white exposure flash, revealing the title,
/// 3. tap (or wait) → a second curtain drops shut and the game opens behind it.
class StartGate extends StatefulWidget {
  const StartGate({super.key});

  @override
  State<StartGate> createState() => _StartGateState();
}

class _StartGateState extends State<StartGate> with TickerProviderStateMixin {
  static const _loadTime = Duration(milliseconds: 1400);
  static const _openTime = Duration(milliseconds: 650);
  static const _closeTime = Duration(milliseconds: 380);
  static const _autoStart = Duration(milliseconds: 1600); // on the title before starting by itself

  late final AnimationController _load = AnimationController(vsync: this, duration: _loadTime)..forward();
  late final AnimationController _open = AnimationController(vsync: this, duration: _openTime);
  late final AnimationController _close = AnimationController(vsync: this, duration: _closeTime);
  late final AnimationController _idle = AnimationController(vsync: this, duration: const Duration(seconds: 1))
    ..repeat(); // blinking text and the turning aperture

  GameState? _save;
  bool _loaded = false;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    _load.addStatusListener((s) {
      if (s == AnimationStatus.completed) _tryOpen();
    });
    _open.addStatusListener((s) {
      if (s == AnimationStatus.completed) Future.delayed(_autoStart, _leave);
    });
    _close.addStatusListener((s) {
      if (s == AnimationStatus.completed) _go();
    });
    loadGame().then((state) {
      _save = state;
      _loaded = true;
      _tryOpen();
    });
  }

  @override
  void dispose() {
    _load.dispose();
    _open.dispose();
    _close.dispose();
    _idle.dispose();
    super.dispose();
  }

  void _tryOpen() {
    if (!mounted || !_loaded || !_load.isCompleted || _open.isAnimating || _open.isCompleted) return;
    _open.forward();
  }

  void _tap() {
    if (!_loaded) return;
    if (!_load.isCompleted) {
      _load.value = 1; // skip the wait: open now
    } else if (_open.isCompleted) {
      _leave();
    }
  }

  void _leave() {
    if (!mounted || _leaving) return;
    _leaving = true;
    _close.forward();
  }

  void _go() {
    if (!mounted) return;
    final state = _save;
    Navigator.of(context).pushReplacement(PageRouteBuilder<void>(
      transitionDuration: Duration.zero,
      pageBuilder: (_, __, ___) => state == null ? const OwnerScreen() : OfficeScreen(state: state),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return GameBoard(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _tap,
        child: AnimatedBuilder(
          animation: Listenable.merge([_load, _open, _close, _idle]),
          builder: (context, _) {
            final open = _open.value;
            final flash = open <= 0.55 ? 0.0 : (1 - (open - 0.55) / 0.45).clamp(0.0, 1.0);
            return Stack(
              children: [
                // The title behind the curtain
                Positioned.fill(child: _title()),
                // Shutter blades: first curtain flies up, second curtain drops at the end
                Positioned.fill(
                  child: CustomPaint(
                    painter: _ShutterPainter(open: open, close: _close.value),
                  ),
                ),
                // Loading read-out printed on the closed curtain
                if (open < 0.05) Positioned.fill(child: _loading()),
                // Exposure flash right as the curtain clears
                if (flash > 0)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: ColoredBox(color: Color.fromRGBO(255, 246, 213, flash * 0.75)),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _title() {
    final blink = _idle.value < 0.6;
    return Column(
      children: [
        const Spacer(flex: 3),
        const PixelImage('logo', width: 16 * 10, height: 12 * 10),
        const SizedBox(height: 28),
        Text('NOT THAT BIG', style: pixel(34, color: AppColors.cream)),
        Text('CAMERA COMPANY', style: pixel(30, color: AppColors.yellow)),
        const SizedBox(height: 10),
        Text('บริษัทกล้องเล็ก ๆ ที่ฝันใหญ่', style: thai(16, color: AppColors.light)),
        const Spacer(flex: 2),
        Opacity(
          opacity: _open.isCompleted && blink ? 1 : 0,
          child: Text('แตะเพื่อเริ่ม', style: thai(16, color: AppColors.cream, bold: true)),
        ),
        const Spacer(),
        Text('ค.ศ. 1960 – ปัจจุบัน', style: thai(12, color: AppColors.slateLine)),
        const SizedBox(height: 24),
      ],
    );
  }

  /// Aperture icon, a pixel loading bar and a percentage on the closed curtain.
  Widget _loading() {
    const blocks = 12;
    final filled = (_load.value * blocks).floor();
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        CustomPaint(size: const Size(96, 96), painter: _AperturePainter(turn: _idle.value, open: _load.value)),
        const SizedBox(height: 26),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < blocks; i++)
              Container(
                width: 14,
                height: 14,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                color: i < filled ? AppColors.yellow : const Color(0xFF16181D),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Text('LOADING ${(_load.value * 100).round().toString().padLeft(3)}%', style: pixel(16, color: AppColors.yellow)),
      ],
    );
  }
}

/// Pixel size of one shutter "pixel" on the 390 × 844 board.
const double _u = 6;

double _snap(double v) => (v / _u).roundToDouble() * _u;

/// Metal shutter blades in chunky pixels. [open] 0→1 flies them up (bottom blade first);
/// [close] 0→1 drops them back down from the top.
class _ShutterPainter extends CustomPainter {
  _ShutterPainter({required this.open, required this.close});

  final double open;
  final double close;

  static const int _blades = 10;
  static const _base = Color(0xFF2B2D33);
  static const _light = Color(0xFF4A4E57);
  static const _shine = Color(0xFF6C717C);
  static const _dark = Color(0xFF16181D);

  @override
  void paint(Canvas canvas, Size size) {
    final h = _snap(size.height / _blades);
    final paint = Paint()..isAntiAlias = false;
    final showing = close > 0 ? close : 1 - open; // how shut the curtain is
    if (showing <= 0) return;
    for (var i = 0; i < _blades; i++) {
      final rest = i * h; // closed position
      double y;
      if (close > 0) {
        // second curtain: top blade arrives first, the rest follow
        final t = Curves.easeIn.transform(((close - (_blades - 1 - i) * 0.04) / 0.64).clamp(0.0, 1.0));
        y = -h * (i + 1.5) + t * (rest + h * (i + 1.5));
      } else {
        // first curtain: bottom blade leaves first and travels furthest
        final t = Curves.easeInCubic.transform(((open - (_blades - 1 - i) * 0.035) / 0.68).clamp(0.0, 1.0));
        y = rest - t * (rest + h * 1.5);
      }
      _blade(canvas, paint, _snap(y), h, size.width, i);
    }
  }

  void _blade(Canvas canvas, Paint paint, double y, double h, double w, int i) {
    void rect(double x, double yy, double ww, double hh, Color c) {
      paint.color = c;
      canvas.drawRect(Rect.fromLTWH(x, yy, ww, hh), paint);
    }

    rect(0, y, w, h, _base);
    rect(0, y, w, _u, _light); // top lip
    rect(0, y + _u, w, _u / 2, _shine);
    rect(0, y + h - _u, w, _u, _dark); // shadow under the blade
    // ribs pressed into the metal, offset on alternate blades
    for (var x = (i.isEven ? 4 : 9) * _u; x < w - _u; x += 10 * _u) {
      rect(x, y + 2 * _u, _u, h - 4 * _u, _light);
      rect(x + _u, y + 2 * _u, _u / 2, h - 4 * _u, _dark);
    }
  }

  @override
  bool shouldRepaint(_ShutterPainter old) => old.open != open || old.close != close;
}

/// A pixel lens aperture: six blades that turn and open with the loading progress.
class _AperturePainter extends CustomPainter {
  _AperturePainter({required this.turn, required this.open});

  final double turn; // 0..1 slow rotation
  final double open; // 0..1 hole size

  @override
  void paint(Canvas canvas, Size size) {
    const cells = 16;
    final px = size.width / cells;
    final paint = Paint()..isAntiAlias = false;
    final c = (cells - 1) / 2;
    final hole = 1.5 + open * 3.5;
    for (var y = 0; y < cells; y++) {
      for (var x = 0; x < cells; x++) {
        final dx = x - c, dy = y - c;
        final r = sqrt(dx * dx + dy * dy);
        if (r > 7.6) continue;
        Color color;
        if (r > 6.6) {
          color = const Color(0xFF6C717C); // lens barrel ring
        } else if (r < hole) {
          color = const Color(0xFF3D6FB0); // light through the hole
          if (dx < -0.5 && dy < -0.5 && r > hole - 1.5) color = const Color(0xFFE9F6FA);
        } else {
          // which of the six blades this pixel belongs to
          final a = (atan2(dy, dx) / (2 * pi) + turn / 6 + 1) % 1;
          color = (a * 6).floor().isEven ? const Color(0xFF2B2D33) : const Color(0xFF4A4E57);
        }
        paint.color = color;
        canvas.drawRect(Rect.fromLTWH(x * px, y * px, px + 0.5, px + 0.5), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_AperturePainter old) => old.turn != turn || old.open != open;
}
