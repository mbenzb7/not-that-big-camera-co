import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'game_state.dart';
import 'owner.dart';
import 'theme.dart';
import 'worker_sprite.dart';

// The office picture with everyone in it. Staff walk in through the door, sit at their desks,
// walk to the CEO desk to ask for a challenge, and walk out when they run out of energy.
// All positions are in office-picture pixels (195 x 177); the picture is drawn at 2x.

const double _px = 2; // board pixels per office pixel
const double walkSpeed = 45; // office pixels per second

/// Top-left of the owner's seated sprite behind the CEO desk (same spot in every office).
const Offset ownerSeat = Offset(157, 93);

/// Feet positions. Staff come in and leave through the door on the back wall.
const Offset doorPoint = Offset(96, 60);
const Offset _hallStart = Offset(96, 66);
const Offset ceoSpot = Offset(126, 118); // in front of the CEO desk

/// Desks, seats and walking routes of one office picture.
class OfficeLayout {
  OfficeLayout(this.image, this.seats, this.seatRoutes, this.ceoRoutes);

  /// Builds the routes for desks in rows. [desks] are (seat x, seat top y, hallway y) where the
  /// seat is the top-left used for the seated sprite (drawn 2 px further left). Rows below the
  /// top hallway are reached down [laneX].
  factory OfficeLayout.rows(String image, List<(double, double, double)> desks, double laneX) {
    final seats = <Offset>[];
    final seatRoutes = <List<Offset>>[];
    final ceoRoutes = <List<Offset>>[];
    for (final (x, y, hall) in desks) {
      final sit = Offset(x + 6, y + 12);
      seats.add(Offset(x, y));
      seatRoutes.add(_dedupe([
        _hallStart,
        if (hall != _hallStart.dy) ...[Offset(laneX, _hallStart.dy), Offset(laneX, hall)],
        Offset(sit.dx, hall),
        sit,
      ]));
      ceoRoutes.add(_dedupe([Offset(sit.dx, hall), Offset(ceoSpot.dx, hall), ceoSpot]));
    }
    return OfficeLayout(image, seats, seatRoutes, ceoRoutes);
  }

  final String image;

  /// Top-left of each desk's seated sprite (head and shoulders above the desk).
  final List<Offset> seats;

  /// Route from the door to each seat (the last point is where they sit down).
  final List<List<Offset>> seatRoutes;

  /// Route from each seat's hallway spot to the CEO desk.
  final List<List<Offset>> ceoRoutes;

  static List<Offset> _dedupe(List<Offset> points) {
    final out = <Offset>[];
    for (final p in points) {
      if (out.isEmpty || out.last != p) out.add(p);
    }
    return out;
  }
}

/// One layout per office in [offices]; desk positions match tools/draw_pixel_art.py.
final List<OfficeLayout> officeLayouts = [
  OfficeLayout.rows('scene', [(32, 79, 66), (92, 79, 66), (32, 129, 118), (92, 129, 118)], 68),
  OfficeLayout.rows('scene_modern', [
    for (final yt in [92.0, 142.0])
      for (final x in [4.0, 44.0, 84.0]) (x + 12, yt - 13, yt == 92 ? 66.0 : 118.0),
  ], ceoSpot.dx),
  OfficeLayout.rows('scene_luxury', [
    for (final yt in [92.0, 142.0])
      for (final x in [2.0, 32.0, 62.0, 92.0]) (x + 8, yt - 13, yt == 92 ? 66.0 : 118.0),
  ], ceoSpot.dx),
];

enum ActorMode { away, walkingIn, seated, toCeo, atCeo, toSeat, walkingOut }

class _Actor {
  _Actor(this.who, this.mode, this.pos);
  final Worker who; // actors follow people, so firing someone doesn't shuffle the others
  ActorMode mode;
  Offset pos; // feet
  List<Offset> path = [];
  VoidCallback? onArrive;
}

class _Bubble {
  _Bubble(this.worker, this.at, this.text, this.color, this.bg, this.icon);
  final int? worker; // follows this worker, or stays at [at]
  final Offset at; // board pixels, used when worker is null
  final String text;
  final Color color;
  final Color bg;
  final String? icon; // pixel image shown after the text (e.g. a stat icon)
  double age = 0; // seconds
}

/// Lets the office screen drive the scene: speech bubbles and CEO visits.
class OfficeSceneController {
  _OfficeSceneState? _scene;

  void bubble(int worker, String text, Color color, Color bg, {String? icon}) =>
      _scene?._addBubble(worker, null, text, color, bg, icon: icon);

  /// A bubble at a fixed spot on the board (e.g. money over the HUD).
  void bubbleAt(Offset board, String text, Color color, Color bg) => _scene?._addBubble(null, board, text, color, bg);

  /// Walks [worker] to the CEO desk; [onArrive] runs when they get there. Returns false if they can't go now.
  bool sendToCeo(int worker, VoidCallback onArrive) => _scene?._sendToCeo(worker, onArrive) ?? false;

  /// Staff who are not sitting at their own desk right now (walking, at the CEO, away).
  Set<int> notSeated() => _scene?._notSeated() ?? <int>{};

  /// After a CEO visit: walk back and sit down (or head home if they ran out of energy meanwhile).
  void backToSeat(int worker) => _scene?._backToSeat(worker);
}

class OfficeScene extends StatefulWidget {
  const OfficeScene({
    super.key,
    required this.state,
    required this.controller,
    required this.paused,
    required this.onOwnerTap,
  });

  final GameState state;
  final OfficeSceneController controller;
  final bool paused;
  final VoidCallback onOwnerTap;

  @override
  State<OfficeScene> createState() => _OfficeSceneState();
}

class _OfficeSceneState extends State<OfficeScene> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  double _clock = 0; // seconds of unpaused time, for the walking bob
  final List<_Actor> _actors = [];
  final List<_Bubble> _bubbles = [];

  late int _office = _s.officeLevel;

  GameState get _s => widget.state;
  OfficeLayout get _layout => officeLayouts[_office];
  List<Offset> get seats => _layout.seats;
  List<List<Offset>> get seatRoutes => _layout.seatRoutes;
  List<List<Offset>> get ceoRoutes => _layout.ceoRoutes;

  @override
  void initState() {
    super.initState();
    widget.controller._scene = this;
    _placeEveryone();
    _ticker = createTicker(_onTick)..start();
  }

  /// Everyone who is in sits at their desk; used at start and after moving office.
  void _placeEveryone() {
    _actors.clear();
    for (var i = 0; i < _s.workers.length; i++) {
      final here = _s.workers[i].present && i < seats.length;
      _actors.add(_Actor(_s.workers[i], here ? ActorMode.seated : ActorMode.away, here ? seatRoutes[i].last : doorPoint));
    }
  }

  @override
  void didUpdateWidget(OfficeScene old) {
    super.didUpdateWidget(old);
    widget.controller._scene = this;
  }

  @override
  void dispose() {
    _ticker.dispose();
    if (widget.controller._scene == this) widget.controller._scene = null;
    super.dispose();
  }

  // ---------- keeping the actors in step with the game ----------

  void _sync() {
    if (_office != _s.officeLevel) {
      _office = _s.officeLevel;
      _placeEveryone();
    }
    var same = _actors.length == _s.workers.length;
    for (var i = 0; same && i < _actors.length; i++) {
      same = identical(_actors[i].who, _s.workers[i]);
    }
    if (!same) {
      // Someone was hired, let go or replaced: keep everyone else where they are.
      final old = {for (final a in _actors) a.who: a};
      final next = [for (final w in _s.workers) old[w] ?? _Actor(w, ActorMode.away, doorPoint)];
      _actors
        ..clear()
        ..addAll(next);
    }
    for (var i = 0; i < _actors.length && i < seats.length; i++) {
      final a = _actors[i];
      final w = _s.workers[i];
      if (w.present && a.mode == ActorMode.away) {
        a
          ..mode = ActorMode.walkingIn
          ..pos = doorPoint
          ..path = List.of(seatRoutes[i]);
      } else if (!w.present && a.mode != ActorMode.away && a.mode != ActorMode.walkingOut) {
        _walkOut(i);
      }
    }
  }

  void _walkOut(int i) {
    final a = _actors[i];
    final route = <Offset>[];
    if (a.mode == ActorMode.toCeo || a.mode == ActorMode.atCeo) {
      route.addAll(ceoRoutes[i].reversed.skip(1));
      route.add(seatRoutes[i].last);
    }
    route.addAll(seatRoutes[i].reversed.skip(1));
    route.add(doorPoint);
    a
      ..mode = ActorMode.walkingOut
      ..path = route
      ..onArrive = null;
  }

  bool _sendToCeo(int i, VoidCallback onArrive) {
    if (i >= _actors.length || i >= seats.length) return false;
    final a = _actors[i];
    if (a.mode != ActorMode.seated) return false;
    setState(() {
      a
        ..mode = ActorMode.toCeo
        ..path = List.of(ceoRoutes[i])
        ..onArrive = onArrive;
    });
    return true;
  }

  void _backToSeat(int i) {
    if (i >= _actors.length) return;
    final a = _actors[i];
    if (a.mode != ActorMode.atCeo && a.mode != ActorMode.toCeo) return;
    setState(() {
      if (!_s.workers[i].present) {
        _walkOut(i);
      } else {
        a
          ..mode = ActorMode.toSeat
          ..path = [...ceoRoutes[i].reversed.skip(1), seatRoutes[i].last]
          ..onArrive = null;
      }
    });
  }

  Set<int> _notSeated() {
    _sync();
    return {
      for (var i = 0; i < _s.workers.length; i++)
        if (i >= _actors.length || _actors[i].mode != ActorMode.seated) i,
    };
  }

  void _addBubble(int? worker, Offset? at, String text, Color color, Color bg, {String? icon}) {
    if (!mounted) return;
    setState(() => _bubbles.add(_Bubble(worker, at ?? Offset.zero, text, color, bg, icon)));
  }

  // ---------- animation ----------

  void _onTick(Duration elapsed) {
    final dt = ((elapsed - _last).inMicroseconds / 1e6).clamp(0.0, 0.1);
    _last = elapsed;
    if (widget.paused) return;
    _clock += dt;
    var changed = _bubbles.isNotEmpty || _s.project?.boostWorker != null; // flames flicker
    for (final b in _bubbles) {
      b.age += dt;
    }
    _bubbles.removeWhere((b) => b.age > 1.4);

    for (var i = 0; i < _actors.length; i++) {
      final a = _actors[i];
      if (a.path.isEmpty) continue;
      changed = true;
      var step = walkSpeed * dt;
      while (step > 0 && a.path.isNotEmpty) {
        final target = a.path.first;
        final d = target - a.pos;
        final dist = d.distance;
        if (dist <= step) {
          a.pos = target;
          a.path.removeAt(0);
          step -= dist;
        } else {
          a.pos += d / dist * step;
          step = 0;
        }
      }
      if (a.path.isEmpty) _arrive(a);
    }
    if (changed) setState(() {});
  }

  void _arrive(_Actor a) {
    switch (a.mode) {
      case ActorMode.walkingIn:
      case ActorMode.toSeat:
        a.mode = ActorMode.seated;
      case ActorMode.walkingOut:
        a.mode = ActorMode.away;
      case ActorMode.toCeo:
        a.mode = ActorMode.atCeo;
        final cb = a.onArrive;
        a.onArrive = null;
        if (cb != null) cb();
      case ActorMode.away:
      case ActorMode.seated:
      case ActorMode.atCeo:
        break;
    }
  }

  // ---------- drawing ----------

  /// The top [rows] sprite rows (head and shoulders) at board size.
  static Widget _upper(Widget sprite, int rows) => SizedBox(
        width: 16 * _px,
        height: rows * _px,
        child: ClipRect(
          child: OverflowBox(
            alignment: Alignment.topCenter,
            minWidth: 16 * _px,
            maxWidth: 16 * _px,
            minHeight: 32 * _px,
            maxHeight: 32 * _px,
            child: sprite,
          ),
        ),
      );

  /// Pixel fire around a 16-wide body whose top-left is ([x], [y]) in office pixels and which is
  /// [bodyRows] tall. The back layer rises above the head; the front layer licks the sides and
  /// the bottom so the person looks engulfed but their face stays visible.
  Widget _flames(double x, double y, int bodyRows, {required bool front}) {
    const margin = 5, above = 12;
    final w = 16 + margin * 2, h = bodyRows + above;
    return Positioned(
      left: (x - margin) * _px,
      top: (y - above) * _px,
      child: IgnorePointer(
        child: CustomPaint(
          size: Size(w * _px, h * _px),
          painter: _FlamePainter(_clock, w, h, margin, above, front: front),
        ),
      ),
    );
  }

  Offset _bubbleSpot(_Bubble b) {
    final w = b.worker;
    if (w == null || w >= _actors.length) return b.at;
    final a = _actors[w];
    if (a.mode == ActorMode.seated && w < seats.length) return Offset(seats[w].dx * _px + 12, seats[w].dy * _px);
    return Offset(a.pos.dx * _px, (a.pos.dy - 32) * _px);
  }

  @override
  Widget build(BuildContext context) {
    _sync();
    final p = _s.project;
    final lead = p?.lead;
    final walkers = [
      for (var i = 0; i < _actors.length; i++)
        if (_actors[i].mode != ActorMode.away && _actors[i].mode != ActorMode.seated) i,
    ]..sort((a, b) => _actors[a].pos.dy.compareTo(_actors[b].pos.dy));

    return SizedBox(
      width: 195 * _px,
      height: 177 * _px,
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          PixelImage(_layout.image, width: 195 * _px, height: 177 * _px),

          // Owner behind the CEO desk (tap for the company screen)
          Positioned(
            left: ownerSeat.dx * _px,
            top: ownerSeat.dy * _px,
            child: Semantics(
              button: true,
              label: 'เจ้าของ ${_s.ownerName} เปิดหน้าบริษัท',
              child: GestureDetector(onTap: widget.onOwnerTap, child: _upper(OwnerSprite(_s.owner, scale: _px), 15)),
            ),
          ),

          // Staff at their desks, with an energy bar; the current phase lead gets a yellow marker
          for (var i = 0; i < _actors.length && i < seats.length; i++)
            if (_actors[i].mode == ActorMode.seated) ...[
              if (i == p?.boostWorker) _flames(seats[i].dx - 2, seats[i].dy - 1, 14, front: false),
              Positioned(
                left: (seats[i].dx - 2) * _px,
                top: (seats[i].dy - 1) * _px,
                child: _upper(workerSprite(_s.workers[i], _px), 14),
              ),
              if (i == p?.boostWorker) _flames(seats[i].dx - 2, seats[i].dy - 1, 14, front: true),
              Positioned(
                left: seats[i].dx * _px,
                top: (seats[i].dy - 1) * _px - 7,
                child: _EnergyBar(_s.workers[i].energy, lead: i == lead, boost: i == p?.boostWorker),
              ),
            ],

          // People walking around, front-most drawn last
          for (final i in walkers) ...[
            if (i == p?.boostWorker) _flames(_actors[i].pos.dx - 8, _actors[i].pos.dy - 32, 32, front: false),
            Positioned(
              left: (_actors[i].pos.dx - 8) * _px,
              top: (_actors[i].pos.dy - 32) * _px - (sin(_clock * 18) > 0 ? 2 : 0),
              child: workerSprite(_s.workers[i], _px),
            ),
            if (i == p?.boostWorker) _flames(_actors[i].pos.dx - 8, _actors[i].pos.dy - 32, 32, front: true),
          ],
          for (final i in walkers)
            if (_actors[i].mode == ActorMode.atCeo)
              Positioned(
                left: (_actors[i].pos.dx - 4) * _px,
                top: (_actors[i].pos.dy - 32) * _px - 20,
                child: Container(
                  width: 16,
                  height: 16,
                  alignment: Alignment.center,
                  color: AppColors.yellow,
                  child: Text('!', style: pixel(14)),
                ),
              ),

          // Bubbles float up and fade
          for (final b in _bubbles)
            Builder(builder: (context) {
              final spot = _bubbleSpot(b);
              final t = (b.age / 1.4).clamp(0.0, 1.0);
              return Positioned(
                left: spot.dx - 80,
                top: spot.dy - 34 - 24 * Curves.easeOut.transform(t),
                width: 160,
                child: IgnorePointer(
                  child: Opacity(
                    opacity: 1 - t,
                    child: Center(
                      child: b.icon == null
                          ? Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                              decoration: BoxDecoration(color: b.bg, border: Border.all(color: AppColors.ink, width: 2)),
                              child: Text(b.text, style: thai(13, color: b.color, bold: true)),
                            )
                          // Icon bubbles float on their own: no box, the number gets a dark outline.
                          : Row(mainAxisSize: MainAxisSize.min, children: [
                              if (b.text.isNotEmpty) ...[
                                Text(b.text, style: pixel(16, color: b.color).copyWith(shadows: _outline)),
                                const SizedBox(width: 2),
                              ],
                              PixelImage(b.icon!, width: 20, height: 20),
                            ]),
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _FlamePainter extends CustomPainter {
  _FlamePainter(this.t, this.w, this.h, this.margin, this.above, {required this.front});

  final double t; // seconds, drives the flicker
  final int w, h; // grid in office pixels
  final int margin, above; // fire reaches this far past the sides and above the head
  final bool front;

  static const _red = Color(0xFFD62F2F), _redT = Color(0xDCD62F2F);
  static const _orange = Color(0xFFF28C28), _orangeT = Color(0xDCF28C28);
  static const _yellow = Color(0xFFFFD23F), _yellowT = Color(0xDCFFD23F);
  static const _white = Color(0xFFFFF6C8), _whiteT = Color(0xDCFFF6C8);

  /// Cheap repeatable noise in 0..1 for a column and a time step.
  static double _noise(int c, int step) {
    var n = (c * 374761393 + step * 668265263) & 0x7fffffff;
    n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff;
    return (n % 1000) / 1000;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final px = size.width / w;
    final paint = Paint()..isAntiAlias = false;
    final step = (t * 12).floor();
    final mid = (w - 1) / 2;
    for (var c = 0; c < w; c++) {
      final edge = 1 - (c - mid).abs() / mid; // 0 at the sides, 1 in the middle
      final wave = 0.5 + 0.3 * sin(t * 9 + c * 1.3) + 0.2 * _noise(c, step);
      final top = h - (h * (0.55 + 0.45 * edge) * (0.7 + 0.3 * wave)).round(); // flame tip row
      for (var r = top; r < h; r++) {
        final depth = (r - top) / max(1, h - top); // 0 at the tip, 1 at the base
        final side = c < margin + 2 || c >= w - margin - 2;
        if (front) {
          final face = !side && r < h - 6;
          if (face && !((r * 7 + c * 3 + step) % 11 == 0 && r > above + 4)) continue; // keep the face clear
          if ((r + c + step) % 4 == 0) continue; // ragged tongues
        }
        final int tone; // 0 red, 1 orange, 2 yellow, 3 white-hot
        if (depth < 0.2) {
          tone = 0;
        } else if (depth < 0.5) {
          tone = 1;
        } else {
          tone = edge > 0.6 && depth > 0.85 ? 3 : 2;
        }
        paint.color = front
            ? const [_redT, _orangeT, _yellowT, _whiteT][tone]
            : const [_red, _orange, _yellow, _white][tone];
        canvas.drawRect(Rect.fromLTWH(c * px, r * px, px + 0.5, px + 0.5), paint);
      }
    }
    if (!front) {
      // sparks above the flames
      for (var k = 0; k < 4; k++) {
        final c = (_noise(k, step ~/ 2) * w).floor();
        final r = (_noise(k + 7, step ~/ 2) * 7).floor();
        paint.color = k.isEven ? _yellow : _orange;
        canvas.drawRect(Rect.fromLTWH(c * px, r * px, px, px), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_FlamePainter old) => old.t != t || old.front != front;
}

/// A 1-pixel dark outline around floating numbers so they read on any background.
const List<Shadow> _outline = [
  Shadow(color: AppColors.ink, offset: Offset(-1.5, 0)),
  Shadow(color: AppColors.ink, offset: Offset(1.5, 0)),
  Shadow(color: AppColors.ink, offset: Offset(0, -1.5)),
  Shadow(color: AppColors.ink, offset: Offset(0, 1.5)),
];

class _EnergyBar extends StatelessWidget {
  const _EnergyBar(this.energy, {required this.lead, this.boost = false});

  final double energy;
  final bool lead;
  final bool boost; // on fire: double energy use, more points

  @override
  Widget build(BuildContext context) {
    final e = energy.clamp(0.0, 100.0);
    final color = e > 50 ? AppColors.green : (e > 20 ? AppColors.yellow : AppColors.red);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      if (lead)
        Container(width: 6, height: 6, margin: const EdgeInsets.only(right: 2), color: boost ? AppColors.red : AppColors.yellow),
      Container(
        width: 24,
        height: 5,
        decoration: BoxDecoration(color: AppColors.ink, border: Border.all(color: AppColors.ink, width: 1)),
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(widthFactor: e / 100, child: Container(color: color)),
      ),
    ]);
  }
}
