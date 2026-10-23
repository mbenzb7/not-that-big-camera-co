import 'lang.dart';
import 'dart:math';

import 'package:flutter/material.dart';

import 'cloud.dart';
import 'storage.dart';
import 'title_screen.dart';
import 'theme.dart';

/// Preload / title screen, like a lens's iris (leaf) shutter, in pixels:
/// 1. the iris is shut (six metal blades) with a loading bar while the save loads,
/// 2. the blades swing open ("click") with a white exposure flash, revealing the title,
/// 3. tap (or wait) → the iris snaps shut again and the game opens behind it.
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
    _boot().then((_) {
      _loaded = true;
      _tryOpen();
    });
  }

  /// Starts Firebase (if set up). The saves are picked on the title screen.
  Future<void> _boot() async {
    await loadLanguage();
    await CloudSave.instance.init();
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
    Navigator.of(context).pushReplacement(PageRouteBuilder<void>(
      transitionDuration: Duration.zero,
      pageBuilder: (_, __, ___) => const TitleScreen(),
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
                // Iris shutter: opens to show the title, snaps shut at the end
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
        const PixelImage('title_camera', width: 64 * 3, height: 48 * 3),
        const SizedBox(height: 28),
        Text('NOT THAT BIG', style: pixel(34, color: AppColors.cream)),
        Text('CAMERA CO.', style: pixel(30, color: AppColors.yellow)),
        const SizedBox(height: 10),
        Text(tr('บริษัทกล้องเล็ก ๆ ที่ฝันใหญ่', 'A small camera company with big dreams'), style: thai(16, color: AppColors.light)),
        const Spacer(flex: 2),
        Opacity(
          opacity: _open.isCompleted && blink ? 1 : 0,
          child: Text(tr('แตะเพื่อเริ่ม', 'TAP TO START'), style: thai(16, color: AppColors.cream, bold: true)),
        ),
        const Spacer(),
        Text(tr('ค.ศ. 1960 – ปัจจุบัน', '1960 – today'), style: thai(12, color: AppColors.slateLine)),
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

/// A big iris (leaf) shutter in chunky pixels, filling the screen: six curved metal blades around
/// a hexagonal hole. [open] 0→1 opens the hole until it clears the screen while the blades turn;
/// [close] 0→1 snaps it shut again, like pressing the shutter.
class _ShutterPainter extends CustomPainter {
  _ShutterPainter({required this.open, required this.close});

  final double open;
  final double close;

  static const int _blades = 6;
  static const double _curve = 1.1; // how much the blades bend
  // 25% darker than the menu metal
  static const _base = Color(0xFF202226);
  static const _alt = Color(0xFF27292E);
  static const _shine = Color(0xFF383A41);
  static const _seam = Color(0xFF686B73);
  static const _dark = Color(0xFF101216);

  @override
  void paint(Canvas canvas, Size size) {
    // How far open the iris is: opens with [open], shuts again with [close].
    final o = close > 0 ? 1 - Curves.easeIn.transform(close) : Curves.easeOutCubic.transform(open);
    if (o >= 1) return;
    final cx = size.width / 2, cy = size.height / 2;
    final reach = sqrt(cx * cx + cy * cy) + _u * 2; // the hole's apothem must pass the corners
    final apothem = o * reach;
    final h = apothem / cos(pi / 6); // hexagon corner radius
    final theta = o * pi / 3 + pi / 12; // the blades turn as they open
    const sector = 2 * pi / _blades;
    final paint = Paint()..isAntiAlias = false;
    for (var y = 0.0; y < size.height; y += _u) {
      for (var x = 0.0; x < size.width; x += _u) {
        final dx = x + _u / 2 - cx, dy = y + _u / 2 - cy;
        final r = sqrt(dx * dx + dy * dy);
        final ang = atan2(dy, dx);
        // inside the hexagonal hole: leave it see-through
        if (h > 0) {
          final a = ((ang - theta) % sector + sector) % sector - sector / 2;
          if (r * cos(a) < apothem) continue;
        }
        // Which blade: each blade edge is a hexagon side carried on outward (a straight line that
        // swings round as it leaves the hole).
        // (bent a little further the further out it goes, so the blades curve like a real iris)
        final swing = (apothem <= 0 ? pi / 2 : acos(min(1.0, apothem / max(r, 1e-6)))) - _curve * max(0.0, r - h) / reach;
        final rel = ((ang - theta - sector / 2 - swing) % (2 * pi) + 2 * pi) % (2 * pi);
        final k = (rel / sector).floor();
        final into = rel - k * sector; // angle past this blade's leading edge
        final edgePx = into * r; // distance from that edge, in board px (roughly)
        final backPx = (sector - into) * r;
        Color c;
        if (edgePx < _u * 0.9) {
          c = _seam; // the thin light gap between blades
        } else if (backPx < _u * 1.5) {
          c = _dark; // shadow where the next blade overlaps
        } else if (edgePx < _u * 3) {
          c = _shine; // light catching the blade's edge
        } else {
          c = k.isEven ? _base : _alt;
        }
        paint.color = c;
        canvas.drawRect(Rect.fromLTWH(x, y, _u, _u), paint);
      }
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
