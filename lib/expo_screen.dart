import 'dart:math';

import 'package:flutter/material.dart';

import 'game_state.dart';
import 'lang.dart';
import 'owner.dart';
import 'product_icon.dart';
import 'sim.dart';
import 'theme.dart';
import 'worker_sprite.dart';

/// The camera show, full screen: our booth and four rivals, fans walking the hall for three
/// days. The booth that drew the most visitors wins (the numbers come from [result]).
class ExpoEventScreen extends StatefulWidget {
  const ExpoEventScreen({super.key, required this.state, required this.result, required this.staff});
  final GameState state;
  final ExpoResult result;
  final List<Worker> staff; // ours, standing at our booth

  @override
  State<ExpoEventScreen> createState() => _ExpoEventScreenState();
}

/// One fan's visit: walk in along the aisles, look around a booth, walk back out.
class _Trip {
  _Trip(this.booth, this.start, this.pathIn, this.pathOut, this.stay, this.look)
      : walkIn = _length(pathIn) / _speed,
        walkOut = _length(pathOut) / _speed;
  static const double _speed = 190; // board px per second
  final int booth;
  final double start; // seconds
  final List<Offset> pathIn; // entrance → spot in front of the booth (feet positions)
  final List<Offset> pathOut; // spot → entrance
  final double stay;
  final OwnerLook look;
  final double walkIn, walkOut; // seconds
  Offset get at => pathIn.last;
  double get arrive => start + walkIn;
  double get leave => arrive + stay;
  double get end => leave + walkOut;

  static double _length(List<Offset> p) {
    var d = 0.0;
    for (var i = 1; i < p.length; i++) {
      d += (p[i] - p[i - 1]).distance;
    }
    return d;
  }

  /// Where along [path] someone is after walking [f] (0..1) of it.
  static Offset along(List<Offset> path, double f) {
    final total = _length(path);
    var left = f.clamp(0.0, 1.0) * total;
    for (var i = 1; i < path.length; i++) {
      final seg = (path[i] - path[i - 1]).distance;
      if (left <= seg && seg > 0) return Offset.lerp(path[i - 1], path[i], left / seg)!;
      left -= seg;
    }
    return path.last;
  }
}

class _ExpoEventScreenState extends State<ExpoEventScreen> with SingleTickerProviderStateMixin {
  static const double _length = 14; // seconds for the 3 days
  static const int _fans = 46; // walking sprites
  late final AnimationController _clock =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 14000))..forward();
  final List<_Trip> _trips = [];
  late final List<Rect> _booths;
  late final List<OwnerLook> _rivalStaff;
  late final List<Color> _canopy;

  ExpoResult get _r => widget.result;

  @override
  void initState() {
    super.initState();
    // Booth places on the 390-wide board: four rivals in two rows, ours big at the front. Aisles
    // run between them (see _aisle*): fans only walk on the aisles, never across a booth.
    _booths = const [
      Rect.fromLTWH(95, 450, 200, 120), // ours (entries[0])
      Rect.fromLTWH(40, 120, 135, 100),
      Rect.fromLTWH(215, 120, 135, 100),
      Rect.fromLTWH(40, 290, 135, 100),
      Rect.fromLTWH(215, 290, 135, 100),
    ];
    final rnd = Random(_r.entries.fold<int>(0, (a, e) => a + e.visitors) + widget.state.year);
    _rivalStaff = [for (var i = 0; i < 8; i++) OwnerLook.random(rnd)];
    _canopy = const [Color(0xFFF2C14E), Color(0xFFD1495B), Color(0xFF3D7EA6), Color(0xFF66A182), Color(0xFF7B5EA7)];
    final total = max(1, _r.totalVisitors);
    for (var b = 0; b < _r.entries.length; b++) {
      final n = max(1, (_fans * _r.entries[b].visitors / total).round());
      for (var k = 0; k < n; k++) {
        final start = rnd.nextDouble() * (_length - 6);
        final pathIn = _route(b, rnd);
        // leave the same way, then out through the entrance (a little to the side)
        final pathOut = [...pathIn.reversed.skip(1), Offset(150 + rnd.nextDouble() * 90, 860)];
        _trips.add(_Trip(b, start, pathIn, pathOut, 1.2 + rnd.nextDouble() * 1.8, OwnerLook.random(rnd)));
      }
    }
    _trips.sort((a, b) => a.at.dy.compareTo(b.at.dy)); // draw back to front
  }

  // Aisles (feet positions): the front corridor below our booth, the two outer aisles up the
  // sides, and a corridor in front of each row of rival booths.
  static const double _frontAisle = 640;
  static const double _leftAisle = 18, _rightAisle = 372;

  /// Entrance → a free spot in front of booth [b], along the aisles only.
  List<Offset> _route(int b, Random rnd) {
    final box = _booths[b];
    final door = Offset(170 + rnd.nextDouble() * 50, 830);
    final jitter = rnd.nextDouble() * 8 - 4;
    final spot = Offset(box.left + 12 + rnd.nextDouble() * (box.width - 24), box.bottom + 28 + rnd.nextDouble() * 26);
    if (b == 0) {
      // ours: straight up the red carpet
      return [door, Offset(door.dx, _frontAisle + jitter), spot];
    }
    final side = box.center.dx < 195 ? _leftAisle : _rightAisle;
    return [
      door,
      Offset(door.dx, _frontAisle + jitter),
      Offset(side + jitter, _frontAisle + jitter),
      Offset(side + jitter, spot.dy),
      spot,
    ];
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  bool _skipped = false;
  bool get _done => _skipped || _clock.isCompleted;

  void _skip() {
    _clock.stop();
    setState(() => _skipped = true);
  }

  /// Visitors shown on a booth's counter at time [t].
  int _count(int b, double t) {
    if (_done) return _r.entries[b].visitors;
    final mine = _trips.where((x) => x.booth == b);
    final arrived = mine.where((x) => x.arrive <= t).length;
    return (_r.entries[b].visitors * arrived / max(1, mine.length)).round();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: GameBoard(
        child: AnimatedBuilder(
          animation: _clock,
          builder: (context, _) {
            final t = _clock.value * _length;
            final day = min(3, 1 + (t / _length * 3).floor());
            // The hall is laid out on 390 × 844; on a wider or taller board it sits in the middle
            // of a bigger tiled floor.
            final board = boardSize(context);
            final hall = Rect.fromLTWH((board.width - gameW) / 2, (board.height - gameH) / 2, gameW, gameH);
            return Stack(clipBehavior: Clip.hardEdge, children: [
              const Positioned.fill(child: CustomPaint(painter: _TilePainter())),
              Positioned.fromRect(
                rect: hall,
                child: Stack(clipBehavior: Clip.none, children: [
                  const Positioned.fill(child: CustomPaint(painter: _FloorPainter())),
                  // Entrance at the bottom
                  Positioned(
                    left: 130,
                    right: 130,
                    bottom: 0,
                    height: 34,
                    child: Container(
                      color: const Color(0xFF2B2B35),
                      alignment: Alignment.center,
                      child: Text(tr('ทางเข้า', 'ENTRANCE'), style: pixel(14, color: AppColors.yellow)),
                    ),
                  ),
                  for (var b = 0; b < _booths.length; b++) _booth(b, t),
                  for (final x in _trips)
                    if (_fan(x, t) case final w?) w,
                ]),
              ),
              _topBar(day, t),
              if (!_done)
                Positioned(
                  right: 12,
                  bottom: 44,
                  child: SizedBox(
                    width: 90,
                    child: PixelButton(
                      height: 40,
                      onTap: _skip,
                      child: Text(tr('ข้าม', 'Skip'), style: thai(15, bold: true)),
                    ),
                  ),
                ),
              if (_done) Positioned.fill(child: _results()),
            ]);
          },
        ),
      ),
    );
  }

  Widget _topBar(int day, double t) => Positioned(
        left: 0,
        right: 0,
        top: 0,
        height: 92,
        child: Container(
          decoration: const BoxDecoration(
            color: AppColors.navy,
            border: Border(bottom: BorderSide(color: AppColors.ink, width: 3)),
          ),
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.center, child: Text(_r.event, style: pixel(20, color: AppColors.yellow), textAlign: TextAlign.center, maxLines: 1, softWrap: false)),
            Text(
                _done
                    ? tr('ปิดงานแล้ว!', 'The show is over!')
                    : tr('วันที่ $day จาก 3 · แฟน ๆ กำลังเดินชมบูธ', 'Day $day of 3 · fans are walking the hall'),
                style: thai(14, color: AppColors.cream),
                textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Container(
              height: 8,
              color: const Color(0xFF16181D),
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(widthFactor: _clock.value, child: Container(color: AppColors.yellow)),
            ),
          ]),
        ),
      );

  Widget _booth(int b, double t) {
    final e = _r.entries[b];
    final box = _booths[b];
    final color = e.ours ? _canopy[0] : _canopy[b % _canopy.length];
    final count = _count(b, t);
    final staff = e.ours ? widget.staff : [for (var k = 0; k < 2; k++) null];
    return Positioned.fromRect(
      rect: box,
      child: Stack(clipBehavior: Clip.none, children: [
        // back wall
        Positioned.fill(
          top: 18,
          child: Container(
            decoration: BoxDecoration(
              color: e.ours ? const Color(0xFFFFF6D5) : const Color(0xFFE9E4D8),
              border: Border.all(color: AppColors.ink, width: 3),
            ),
          ),
        ),
        // staff standing behind the counter
        Positioned(
          left: 0,
          right: 0,
          bottom: 30,
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var k = 0; k < staff.length; k++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: staff[k] != null
                    ? workerSprite(staff[k]!, 2)
                    : OwnerSprite(_rivalStaff[(b * 2 + k) % _rivalStaff.length], scale: 2),
              ),
          ]),
        ),
        // striped canopy with the brand name
        Positioned(
          left: -4,
          right: -4,
          top: 0,
          height: 30,
          child: CustomPaint(
            painter: _CanopyPainter(color),
            // the name on a small cream sign, centred on the striped part (above the scallops)
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 3, 8, 9),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xF0FFF6D5),
                    border: Border.all(color: AppColors.ink, width: 1.5),
                  ),
                  child: FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text(e.name,
                      style: thai(e.ours ? 13 : 11, bold: true, color: AppColors.ink).copyWith(height: 1.15),
                      maxLines: 1, softWrap: false)),
                ),
              ),
            ),
          ),
        ),
        // counter with products on it
        Positioned(
          left: 6,
          right: 6,
          bottom: 4,
          height: 30,
          child: Container(
            decoration: BoxDecoration(
              color: Color.lerp(color, Colors.black, 0.25),
              border: Border.all(color: AppColors.ink, width: 3),
            ),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
              for (final p in _productsFor(b)) productIcon(p.$1, 20, filmColor: p.$2),
            ]),
          ),
        ),
        // visitor counter
        Positioned(
          right: -6,
          top: -24,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: e.ours ? AppColors.yellow : AppColors.cream,
              border: Border.all(color: AppColors.ink, width: 2),
            ),
            child: Text('👥 ${commas(count)}', style: pixel(13, color: AppColors.ink)),
          ),
        ),
        if (e.ours)
          Positioned(
            left: -6,
            top: -24,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              color: AppColors.red,
              child: Text(tr('บูธเรา', 'US'), style: thai(12, bold: true, color: Colors.white)),
            ),
          ),
      ]),
    );
  }

  /// What's on the counter: our products on sale (or our latest), rivals get cameras.
  List<(String, int)> _productsFor(int b) {
    if (b == 0) {
      final ours = widget.state.released.where((r) => r.onSale).toList();
      final list = (ours.isEmpty ? widget.state.released : ours).reversed.take(4).toList();
      if (list.isEmpty) return const [('slr', -1)];
      return [for (final r in list) (r.typeId, r.filmColor)];
    }
    const kinds = ['slr', 'rf', 'tlr', 'lens50', 'tele', 'flash'];
    return [for (var k = 0; k < 3; k++) (kinds[(b + k) % kinds.length], b + k)];
  }

  Widget? _fan(_Trip x, double t) {
    if (!_done && (t < x.start || t > x.end)) return null;
    if (_done && t >= x.end) return null;
    Offset p;
    var moving = true;
    if (t < x.arrive) {
      p = _Trip.along(x.pathIn, (t - x.start) / x.walkIn);
    } else if (t < x.leave) {
      p = x.at;
      moving = false;
    } else {
      p = _Trip.along(x.pathOut, (t - x.leave) / x.walkOut);
    }
    final bob = moving && ((t * 6).floor().isEven) ? -2.0 : 0.0;
    return Positioned(
      left: p.dx - 12,
      top: p.dy - 36 + bob,
      child: RepaintBoundary(child: OwnerSprite(x.look, scale: 2, back: !moving)),
    );
  }

  Widget _results() {
    final ranking = _r.ranking;
    final top = max(1, ranking.first.visitors);
    final won = _r.place == 0;
    return Container(
      color: const Color(0xCC0D1322),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: PixelPanel(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(tr('สรุปผู้เข้าชมบูธ', 'Booth visitors'), style: thai(19, bold: true), textAlign: TextAlign.center),
          const SizedBox(height: 8),
          for (var k = 0; k < ranking.length; k++)
            Container(
              margin: const EdgeInsets.only(bottom: 4),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              color: ranking[k].ours ? AppColors.yellow : AppColors.creamDark,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  Text('${k + 1}. ', style: pixel(15)),
                  Expanded(child: FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text(ranking[k].name, style: thai(14, bold: ranking[k].ours), maxLines: 1, softWrap: false))),
                  Text(commas(ranking[k].visitors), style: pixel(15)),
                ]),
                const SizedBox(height: 3),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: ranking[k].visitors / top,
                    child: Container(height: 6, color: ranking[k].ours ? AppColors.red : AppColors.slateLine),
                  ),
                ),
              ]),
            ),
          const SizedBox(height: 8),
          Text(
            won
                ? tr('บูธเราคนเยอะที่สุด! ได้ถ้วยบูธยอดนิยม', 'Our booth drew the biggest crowd! Most Popular Booth cup')
                : tr('ได้อันดับ ${_r.place + 1} จาก ${ranking.length}', 'Finished ${_r.place + 1} of ${ranking.length}'),
            style: thai(17, color: won ? AppColors.red : AppColors.brown, bold: true),
            textAlign: TextAlign.center,
          ),
          Text(tr('แฟนใหม่ +${commas(_r.fansGained)}', 'New fans +${commas(_r.fansGained)}'),
              style: thai(15, color: AppColors.design), textAlign: TextAlign.center),
          if (_r.orders > 0)
            Text(tr('ร้านค้าสั่งของในงาน +${baht(_r.orders)}', 'Shop orders at the show +${baht(_r.orders)}'),
                style: thai(15, color: AppColors.durability, bold: true), textAlign: TextAlign.center),
          if (_r.hype > 0)
            Text(tr('กระแสสินค้าที่กำลังพัฒนา +${_r.hype}', 'Hype for the product in development +${_r.hype}'),
                style: thai(14, color: AppColors.red), textAlign: TextAlign.center),
          if (_r.salesBoost)
            Text(tr('สินค้าที่วางขายอยู่ขายดีขึ้น 25%', 'Products on sale sell 25% more'),
                style: thai(14, color: AppColors.brown), textAlign: TextAlign.center),
          const SizedBox(height: 10),
          PixelButton(
            height: 50,
            color: AppColors.green,
            borderColor: AppColors.ink,
            onTap: () => Navigator.of(context).pop(),
            child: Text(tr('กลับออฟฟิศ', 'Back to the office'), style: thai(17, bold: true)),
          ),
        ]),
      ),
    );
  }
}

/// The tiled floor over the whole board (wider / taller boards get more floor).
class _TilePainter extends CustomPainter {
  const _TilePainter();
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..isAntiAlias = false;
    const tile = 26.0;
    for (var y = 0.0; y < size.height; y += tile) {
      for (var x = 0.0; x < size.width; x += tile) {
        final even = ((x / tile).floor() + (y / tile).floor()).isEven;
        paint.color = even ? const Color(0xFFD9D4C7) : const Color(0xFFCBC5B6);
        canvas.drawRect(Rect.fromLTWH(x, y, tile, tile), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_TilePainter old) => false;
}

/// The hall's markings, in the 390 × 844 hall: red carpet and aisles.
class _FloorPainter extends CustomPainter {
  const _FloorPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..isAntiAlias = false;
    // red carpet from the entrance to our booth
    paint.color = const Color(0xFFB23A48);
    canvas.drawRect(Rect.fromLTWH(160, 580, 70, size.height - 580), paint);
    paint.color = const Color(0xFFE0B04A);
    canvas.drawRect(Rect.fromLTWH(160, 580, 4, size.height - 580), paint);
    canvas.drawRect(Rect.fromLTWH(226, 580, 4, size.height - 580), paint);
    // aisle markings: the walkways fans use (outer aisles and the front corridor)
    paint.color = const Color(0x33FFFFFF);
    for (final r in const [
      Rect.fromLTWH(4, 220, 28, 440), // left aisle
      Rect.fromLTWH(358, 220, 28, 440), // right aisle
      Rect.fromLTWH(4, 620, 382, 40), // front corridor
      Rect.fromLTWH(4, 228, 382, 52), // corridor in front of the back row
      Rect.fromLTWH(4, 398, 382, 42), // corridor in front of the middle row
    ]) {
      canvas.drawRect(r, paint);
    }
  }

  @override
  bool shouldRepaint(_FloorPainter old) => false;
}

class _CanopyPainter extends CustomPainter {
  _CanopyPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..isAntiAlias = false;
    const stripe = 14.0;
    for (var x = 0.0; x < size.width; x += stripe) {
      paint.color = ((x / stripe).floor().isEven) ? color : Colors.white;
      canvas.drawRect(Rect.fromLTWH(x, 0, min(stripe, size.width - x), size.height - 6), paint);
      // scalloped edge
      canvas.drawRect(Rect.fromLTWH(x + 2, size.height - 6, stripe - 4, 4), paint);
    }
    final border = Paint()
      ..color = AppColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height - 6), border);
  }

  @override
  bool shouldRepaint(_CanopyPainter old) => old.color != color;
}
