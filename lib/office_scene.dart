import 'lang.dart';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'game_state.dart';
import 'office_layouts.dart';
import 'owner.dart';
import 'owner_parts.dart';
import 'theme.dart';
import 'worker_sprite.dart';

// The office picture with everyone in it. Staff walk in through the door, sit at their desks,
// walk to the CEO desk to ask for a challenge, and walk out when they run out of energy.
// The isometric offices are drawn at 1x by tools/draw_office.py, which also writes the seats,
// desk sprites and walking routes (lib/office_layouts.dart). All positions are board pixels.

const double sceneW = 390, sceneH = 610; // the window onto the world on the office screen

/// A character's size in world pixels.
const double _charW = ownerW * charScale, _charH = ownerH * charScale;

/// World pixels per 'old' pixel: labels, bubbles and bars keep the same size on screen whatever [worldScale] is.
const double _k = 1.25 / worldScale;

const double walkSpeed = 42 * _k; // world pixels per second

/// The receptionists: a man and a woman in company colours.
final List<OwnerLook> _receptionLooks = [
  OwnerLook(hair: 1, hairColor: 0, skin: 1, top: 2, topColor: 8, bottom: 0, bottomColor: 6),
  OwnerLook(gender: Gender.female, hair: 5, hairColor: 1, skin: 0, top: 2, topColor: 0, bottom: 0, bottomColor: 6),
];

OfficeArt artFor(int office) => officeArt[office.clamp(0, officeArt.length - 1)];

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
  /// A bubble over the owner's head (money at the month end, repair pay).
  void bubbleOwner(String text, Color color, Color bg) => _scene?._addBubble(null, null, text, color, bg);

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
    this.width = sceneW,
    this.height = sceneH,
  });

  /// Size of the window onto the world (the office screen makes it fill a wider or taller board).
  final double width;
  final double height;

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

  // The world is drawn at a fixed 2x (no zoom); drag to look around the block.
  final TransformationController _view = TransformationController();

  GameState get _s => widget.state;
  OfficeArt get _art => artFor(_office);
  List<Offset> get seats => _art.seats;
  List<List<Offset>> get seatRoutes => _art.seatRoutes;
  List<List<Offset>> get ceoRoutes => _art.ceoRoutes;
  Offset get doorPoint => _art.door;

  @override
  void initState() {
    super.initState();
    widget.controller._scene = this;
    _placeEveryone();
    _ticker = createTicker(_onTick)..start();
    _view.value = _matrix(roomFocus[_office.clamp(0, roomFocus.length - 1)]);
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
    // the window changed size (phone unfolded / folded): centre the room again
    if (old.width != widget.width || old.height != widget.height) _recentre();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _view.dispose();
    if (widget.controller._scene == this) widget.controller._scene = null;
    super.dispose();
  }

  // ---------- keeping the actors in step with the game ----------

  void _sync() {
    if (_office != _s.officeLevel) {
      _office = _s.officeLevel;
      _placeEveryone();
      _recentre();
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
    // one visitor at a time: nobody else may be on the way to (or standing at) the CEO desk
    if (_actors.any((o) => o.mode == ActorMode.toCeo || o.mode == ActorMode.atCeo)) return false;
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
    final dt = ((elapsed - _last).inMicroseconds / 1e6).clamp(0.0, 0.1).toDouble();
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

  /// Pixel fire around a character body ([ownerW] x [ownerH]) whose top-left is ([x], [y]). The back layer rises above the
  /// head; the front layer licks the sides and the bottom so the face stays visible.
  Widget _flames(double x, double y, {required bool front}) {
    const margin = 3, above = 6, body = ownerH;
    const w = ownerW + margin * 2, h = body + above;
    return Positioned(
      left: x - margin * charScale,
      top: y - above * charScale,
      child: IgnorePointer(
        child: CustomPaint(
          size: const Size(w * charScale, h * charScale),
          painter: _FlamePainter(_clock, w, h, margin, above, front: front),
        ),
      ),
    );
  }

  /// Top-left of worker [i]'s sprite: sunk into the chair when seated, bobbing when walking.
  Offset _spriteTopLeft(int i) {
    final a = _actors[i];
    if (a.mode == ActorMode.seated && i < seats.length) {
      final back = i < _art.seatBack.length && _art.seatBack[i];
      return Offset(seats[i].dx - _charW / 2, seats[i].dy - _charH + (back ? seatSinkBack : seatSink));
    }
    return Offset(a.pos.dx - _charW / 2, a.pos.dy - _charH - (sin(_clock * 18) > 0 ? 1 : 0));
  }

  Offset _bubbleSpot(_Bubble b) {
    final w = b.worker;
    if (w == null) return b.at == Offset.zero ? Offset(_art.ownerFeet.dx, _art.ownerFeet.dy - _charH + 4 * _k) : b.at;
    if (w >= _actors.length) return b.at;
    final tl = _spriteTopLeft(w);
    return Offset(tl.dx + _charW / 2, tl.dy);
  }

  Widget _sprite(OfficeSprite sp) => Positioned(
        left: sp.left,
        top: sp.top,
        child: IgnorePointer(child: _AssetPixels(sp.image)),
      );

  @override
  Widget build(BuildContext context) {
    _sync();
    final p = _s.project;
    final lead = p?.lead;
    final art = _art;

    // Everything that stands on the floor, drawn from back to front.
    final layers = <(double, List<Widget>)>[
      for (final d in art.desks.take(max(1, min(art.desks.length, _s.maxStaff)))) (d.baseY, [_sprite(d)]),
      (art.ceoDesk.baseY, [_sprite(art.ceoDesk)]),
      for (final c in art.props) (c.baseY, [_sprite(c)]),
      // The two receptionists behind the counter at the front
      for (var k = 0; k < art.receptionists.length; k++)
        (
          art.receptionists[k].dy,
          [
            Positioned(
              left: art.receptionists[k].dx - _charW / 2,
              top: art.receptionists[k].dy - _charH + seatSink,
              child: IgnorePointer(child: OwnerSprite(_receptionLooks[k % _receptionLooks.length], scale: charScale)),
            ),
          ]
        ),
      for (final e in art.decor.entries)
        if (_s.decor.contains(e.key)) (e.value.baseY, [_sprite(e.value)]),
      // The owner sits behind the CEO desk (tap for the company screen)
      (
        art.ownerFeet.dy,
        [
          Positioned(
            left: art.ownerFeet.dx - _charW / 2,
            top: art.ownerFeet.dy - _charH + seatSink,
            child: Semantics(
              button: true,
              label: tr('เจ้าของ ${_s.ownerName} เปิดหน้าบริษัท', 'Owner ${_s.ownerName}, open the company screen'),
              child: GestureDetector(onTap: widget.onOwnerTap, child: OwnerSprite(_s.owner, scale: charScale)),
            ),
          ),
        ]
      ),
      for (var i = 0; i < _actors.length; i++)
        if (_actors[i].mode != ActorMode.away && (_actors[i].mode != ActorMode.seated || i < seats.length))
          (
            _actors[i].mode == ActorMode.seated ? seats[i].dy : _actors[i].pos.dy,
            () {
              final tl = _spriteTopLeft(i);
              final seated = _actors[i].mode == ActorMode.seated;
              return [
                if (i == p?.boostWorker) _flames(tl.dx, tl.dy, front: false),
                Positioned(
                  left: tl.dx,
                  top: tl.dy,
                  child: workerSprite(_s.workers[i], charScale, back: seated && i < art.seatBack.length && art.seatBack[i]),
                ),
                if (i == p?.boostWorker) _flames(tl.dx, tl.dy, front: true),
                if (seated)
                  Positioned(
                    left: tl.dx + _charW / 2 - 12 * _k,
                    top: tl.dy - 8 * _k,
                    child: _EnergyBar(_s.workers[i].energy, lead: i == lead, boost: i == p?.boostWorker),
                  ),
                if (_actors[i].mode == ActorMode.atCeo)
                  Positioned(
                    left: tl.dx + _charW / 2 - 5 * _k,
                    top: tl.dy - 16 * _k,
                    child: Container(
                      width: 10 * _k,
                      height: 12 * _k,
                      alignment: Alignment.center,
                      color: AppColors.yellow,
                      child: Text('!', style: pixel(11 * _k)),
                    ),
                  ),
              ];
            }()
          ),
    ]..sort((a, b) => a.$1.compareTo(b.$1));

    final world = SizedBox(
      width: worldW,
      height: worldH,
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Image.asset(
            'assets/images/${art.image}.png',
            width: worldW,
            height: worldH,
            fit: BoxFit.fill,
            filterQuality: FilterQuality.none,
            isAntiAlias: false,
            gaplessPlayback: true,
          ),
          for (final l in layers) ...l.$2,

          // Bubbles float up and fade
          for (final b in _bubbles)
            Builder(builder: (context) {
              final spot = _bubbleSpot(b);
              final t = (b.age / 1.4).clamp(0.0, 1.0);
              return Positioned(
                left: spot.dx - 60 * _k,
                top: spot.dy - (14 + 12 * Curves.easeOut.transform(t)) * _k,
                width: 120 * _k,
                child: IgnorePointer(
                  child: Opacity(
                    opacity: 1 - t,
                    child: Center(
                      child: b.icon == null
                          ? Container(
                              padding: const EdgeInsets.symmetric(horizontal: 3 * _k),
                              decoration: BoxDecoration(color: b.bg, border: Border.all(color: AppColors.ink, width: _k)),
                              child: Text(b.text, style: thai(10 * _k, color: b.color, bold: true)),
                            )
                          // Icon bubbles float on their own: no box, the number gets a dark outline.
                          : Row(mainAxisSize: MainAxisSize.min, children: [
                              if (b.text.isNotEmpty) ...[
                                Text(b.text, style: pixel(11 * _k, color: b.color).copyWith(shadows: _outline)),
                                const SizedBox(width: _k),
                              ],
                              PixelImage(b.icon!, width: 10 * _k, height: 10 * _k),
                            ]),
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: ClipRect(
        child: Stack(children: [
          InteractiveViewer(
            transformationController: _view,
            constrained: false,
            scaleEnabled: false,
            minScale: worldScale,
            maxScale: worldScale,
            boundaryMargin: EdgeInsets.zero,
            child: world,
          ),
          // 32-bit look: warm sunlight from the back-left windows, cooler shade toward the front-right…
          const Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  backgroundBlendMode: BlendMode.softLight,
                  gradient: LinearGradient(
                    begin: Alignment(-1, -1),
                    end: Alignment(1, 1),
                    colors: [Color(0x80FFC27A), Color(0x00808080), Color(0x663C4C8C)],
                    stops: [0, 0.5, 1],
                  ),
                ),
              ),
            ),
          ),
          // …and a soft vignette
          const Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    radius: 0.95,
                    colors: [Color(0x00000000), Color(0x2E000000)],
                    stops: [0.62, 1],
                  ),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  /// The view with world point [focus] in the middle of the window (kept inside the world).
  Matrix4 _matrix(Offset focus) {
    const scale = worldScale;
    final w = widget.width, h = widget.height;
    final tx = (w / 2 - focus.dx * scale).clamp(min(0.0, w - worldW * scale), 0.0).toDouble();
    final ty = (h / 2 - focus.dy * scale).clamp(min(0.0, h - worldH * scale), 0.0).toDouble();
    return Matrix4.identity()
      ..setEntry(0, 0, scale)
      ..setEntry(1, 1, scale)
      ..setEntry(0, 3, tx)
      ..setEntry(1, 3, ty);
  }

  /// Back to the desks (after moving office).
  void _recentre() => _view.value = _matrix(roomFocus[_office.clamp(0, roomFocus.length - 1)]);
}

/// A sprite drawn at its own pixel size (1 image pixel = 1 board pixel).
class _AssetPixels extends StatelessWidget {
  const _AssetPixels(this.name);
  final String name;

  @override
  Widget build(BuildContext context) => Image.asset(
        'assets/images/$name.png',
        filterQuality: FilterQuality.none,
        isAntiAlias: false,
        scale: 1,
      );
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
          final face = !side && r < h - 4;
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
  Shadow(color: AppColors.ink, offset: Offset(-0.75 * _k, 0)),
  Shadow(color: AppColors.ink, offset: Offset(0.75 * _k, 0)),
  Shadow(color: AppColors.ink, offset: Offset(0, -0.75 * _k)),
  Shadow(color: AppColors.ink, offset: Offset(0, 0.75 * _k)),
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
        Container(width: 4 * _k, height: 4 * _k, margin: const EdgeInsets.only(right: _k), color: boost ? AppColors.red : AppColors.yellow),
      Container(
        width: 18 * _k,
        height: 4 * _k,
        padding: const EdgeInsets.all(_k),
        color: AppColors.ink,
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(widthFactor: e / 100, child: Container(color: color)),
      ),
    ]);
  }
}
