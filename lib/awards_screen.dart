import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import 'game_state.dart';
import 'lang.dart';
import 'owner.dart';
import 'product_icon.dart';
import 'sim.dart';
import 'theme.dart';
import 'trophy_widgets.dart';

/// The yearly awards night, full screen: one award at a time, four products on stage, and the
/// judges raise 0–10 paddles one by one for each. Top three get gold, silver and bronze cups.
class AwardsCeremonyScreen extends StatefulWidget {
  const AwardsCeremonyScreen({super.key, required this.year, required this.categories});
  final int year;
  final List<AwardCategory> categories;

  @override
  State<AwardsCeremonyScreen> createState() => _AwardsCeremonyScreenState();
}

class _AwardsCeremonyScreenState extends State<AwardsCeremonyScreen> {
  int _cat = 0;
  int _entrant = 0; // whose scores the judges are showing (4 = all done)
  int _judge = 0; // paddles up for the current entrant
  bool _pause = false; // a beat after the last paddle
  Timer? _timer;
  late final List<OwnerLook> _judges;

  AwardCategory get _c => widget.categories[_cat];
  bool get _revealed => _entrant >= _c.nominees.length;

  @override
  void initState() {
    super.initState();
    final r = Random(widget.year * 31);
    _judges = [for (var j = 0; j < awardJudges; j++) OwnerLook.random(r)];
    _start();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _start() {
    _timer?.cancel();
    _entrant = 0;
    _judge = 0;
    _pause = false;
    _timer = Timer.periodic(const Duration(milliseconds: 420), (_) => _tick());
  }

  void _tick() {
    if (!mounted) return;
    setState(() {
      if (_revealed) {
        _timer?.cancel();
        return;
      }
      if (_judge < awardJudges) {
        _judge++;
      } else if (!_pause) {
        _pause = true;
      } else {
        _pause = false;
        _entrant++;
        _judge = 0;
        if (_revealed) _timer?.cancel();
      }
    });
  }

  void _skip() {
    _timer?.cancel();
    setState(() {
      _entrant = _c.nominees.length;
      _judge = 0;
    });
  }

  void _next() {
    if (_cat + 1 >= widget.categories.length) {
      Navigator.of(context).pop();
      return;
    }
    setState(() => _cat++);
    _start();
  }

  int _shownTotal(int k) {
    final n = _c.nominees[k];
    if (k < _entrant) return n.total;
    if (k == _entrant) return n.scores.take(_judge).fold(0, (a, b) => a + b);
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: GameBoard(
        child: Stack(children: [
          const Positioned.fill(child: CustomPaint(painter: _StagePainter())),
          Positioned(left: 0, right: 0, top: 18, child: _header()),
          Positioned(left: 6, right: 6, top: 168, height: 300, child: _stage()),
          Positioned(left: 0, right: 0, top: 486, height: 210, child: _judgesTable()),
          Positioned(left: 14, right: 14, bottom: 14, child: _footer()),
        ]),
      ),
    );
  }

  Widget _header() => Column(children: [
        Text('CAMERA AWARDS ${widget.year}', style: pixel(26, color: AppColors.yellow)),
        const SizedBox(height: 6),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 30),
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFF2B1D3A),
            border: Border.all(color: AppColors.yellow, width: 3),
          ),
          child: Column(children: [
            Text(_c.title, style: thai(22, bold: true, color: AppColors.cream), textAlign: TextAlign.center),
            Text(tr('รางวัลที่ ${_cat + 1} จาก ${widget.categories.length}', 'Award ${_cat + 1} of ${widget.categories.length}'),
                style: thai(12, color: AppColors.light)),
          ]),
        ),
      ]);

  Widget _stage() {
    return Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
      for (var k = 0; k < _c.nominees.length; k++) Expanded(child: _podium(k)),
    ]);
  }

  Widget _podium(int k) {
    final n = _c.nominees[k];
    final place = _c.places[k];
    final active = k == _entrant && !_revealed;
    final lift = _revealed && place <= 3 ? (4 - place) * 14.0 : 0.0; // winners stand higher
    return Column(mainAxisAlignment: MainAxisAlignment.end, children: [
      // cup for the top three
      SizedBox(
        height: 46,
        child: _revealed && place <= 3 ? CupIcon(place, size: place == 1 ? 44 : 34) : null,
      ),
      Container(
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: active ? const Color(0xFFFFF6D5) : (n.ours ? const Color(0xFFFBE7A8) : AppColors.cream),
          border: Border.all(color: active ? AppColors.yellow : AppColors.ink, width: 3),
        ),
        child: Column(children: [
          productIcon(n.typeId, 52, filmColor: n.filmColor),
          const SizedBox(height: 4),
          SizedBox(
            height: 32,
            child: Text(n.name,
                style: thai(11, bold: n.ours), textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
          ),
          if (n.ours)
            Container(
              color: AppColors.red,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(tr('ของเรา', 'OURS'), style: thai(10, bold: true, color: Colors.white)),
            ),
        ]),
      ),
      // pedestal with the running total
      AnimatedContainer(
        duration: const Duration(milliseconds: 400),
        height: 46 + lift,
        margin: const EdgeInsets.symmetric(horizontal: 3),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: _revealed && place <= 3 ? cupColors[place - 1].$1 : const Color(0xFF4A3B5C),
          border: Border.all(color: AppColors.ink, width: 3),
        ),
        child: Text(
          k <= _entrant || _revealed ? '${_shownTotal(k)}' : '—',
          style: pixel(22, color: _revealed && place <= 3 ? AppColors.ink : AppColors.cream),
        ),
      ),
    ]);
  }

  Widget _judgesTable() {
    final showing = !_revealed;
    return Stack(children: [
      // judges sitting behind the table
      Positioned(
        left: 0,
        right: 0,
        top: 64,
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          for (final look in _judges) OwnerSprite(look, scale: 3.4),
        ]),
      ),
      // paddles
      Positioned(
        left: 0,
        right: 0,
        top: 0,
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          for (var j = 0; j < awardJudges; j++)
            SizedBox(
              width: 56,
              height: 74,
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 160),
                alignment: showing && j < _judge ? Alignment.topCenter : Alignment.bottomCenter,
                child: Opacity(
                  opacity: showing && j < _judge ? 1 : 0,
                  child: _paddle(showing && j < _judge ? _c.nominees[_entrant].scores[j] : 0),
                ),
              ),
            ),
        ]),
      ),
      // table
      Positioned(
        left: 10,
        right: 10,
        top: 64 + 18 * 3.4 * 0.62,
        height: 70,
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFF7A3E12),
            border: Border.all(color: AppColors.ink, width: 3),
          ),
          alignment: Alignment.center,
          child: Text(tr('คณะกรรมการ', 'JUDGES'), style: pixel(16, color: AppColors.yellow)),
        ),
      ),
    ]);
  }

  Widget _paddle(int score) => Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 48,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: AppColors.ink, width: 3),
          ),
          child: Text('$score', style: pixel(24, color: score >= 9 ? AppColors.red : AppColors.ink)),
        ),
        Container(width: 6, height: 22, color: const Color(0xFF8B5A2B)),
      ]);

  Widget _footer() {
    final last = _cat + 1 >= widget.categories.length;
    final ourPlace = _c.ourPlace;
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
        padding: const EdgeInsets.all(8),
        color: const Color(0xDD0D1322),
        child: Text(
          !_revealed
              ? tr('กรรมการกำลังให้คะแนน ${_c.nominees[_entrant].name}…', 'The judges are scoring ${_c.nominees[_entrant].name}…')
              : ourPlace == 1
                  ? tr('เราชนะ! ถ้วยทอง · แฟน +${commas(_c.fans)} และยอดขายเพิ่ม', 'We won! Gold cup · fans +${commas(_c.fans)} and more sales')
                  : ourPlace <= 3
                      ? tr('ได้ที่ $ourPlace! ถ้วย${ourPlace == 2 ? 'เงิน' : 'ทองแดง'} · แฟน +${commas(_c.fans)}',
                          '${ourPlace == 2 ? '2nd: silver' : '3rd: bronze'} cup · fans +${commas(_c.fans)}')
                      : tr('ได้ที่ 4 ปีนี้ยังไม่ได้ ไว้ปีหน้า!', '4th place. Next year!'),
          style: thai(15, bold: true, color: _revealed && ourPlace <= 3 ? AppColors.yellow : AppColors.cream),
          textAlign: TextAlign.center,
        ),
      ),
      const SizedBox(height: 8),
      PixelButton(
        height: 52,
        color: _revealed ? AppColors.green : AppColors.creamDark,
        borderColor: AppColors.ink,
        onTap: _revealed ? _next : _skip,
        child: Text(
          !_revealed ? tr('ข้าม', 'Skip') : (last ? tr('กลับออฟฟิศ', 'Back to the office') : tr('รางวัลถัดไป', 'Next award')),
          style: thai(17, bold: true),
        ),
      ),
    ]);
  }
}

class _StagePainter extends CustomPainter {
  const _StagePainter();
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..isAntiAlias = false;
    // dark hall
    paint.color = const Color(0xFF1A1226);
    canvas.drawRect(Offset.zero & size, paint);
    // red curtains at the sides and top, in pixel folds
    for (var x = 0.0; x < size.width; x += 12) {
      paint.color = ((x / 12).floor().isEven) ? const Color(0xFF9E2B3A) : const Color(0xFF7A1F2C);
      canvas.drawRect(Rect.fromLTWH(x, 0, 12, 16), paint);
      if (x < 36 || x > size.width - 48) canvas.drawRect(Rect.fromLTWH(x, 0, 12, 480), paint);
    }
    // spotlight cones on the stage
    paint.color = const Color(0x22FFF6D5);
    final path = Path()
      ..moveTo(size.width / 2 - 20, 0)
      ..lineTo(size.width / 2 + 20, 0)
      ..lineTo(size.width - 30, 470)
      ..lineTo(30, 470)
      ..close();
    canvas.drawPath(path, paint..isAntiAlias = true);
    paint.isAntiAlias = false;
    // stage floor
    paint.color = const Color(0xFF5B3A26);
    canvas.drawRect(Rect.fromLTWH(0, 466, size.width, 14), paint);
    paint.color = const Color(0xFF3A2418);
    canvas.drawRect(Rect.fromLTWH(0, 480, size.width, 6), paint);
  }

  @override
  bool shouldRepaint(_StagePainter old) => false;
}
