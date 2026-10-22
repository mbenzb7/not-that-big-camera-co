import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import 'catalog.dart';
import 'game_state.dart';
import 'owner_parts.dart';
import 'sim.dart';
import 'theme.dart';
import 'worker_sprite.dart';

/// Head-and-shoulders of a staff member for lists ([scale] as for the old 16-px-wide sprite).
Widget staffFace(Worker w, {double scale = 2}) => _face(w, scale * 4 / 3);

Widget _face(Worker w, double scale) => Container(
      color: const Color(0xFFA8D8EA),
      width: ownerW * scale,
      height: 11 * scale,
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.topCenter,
          minWidth: ownerW * scale,
          maxWidth: ownerW * scale,
          minHeight: ownerH * scale,
          maxHeight: ownerH * scale,
          child: workerSprite(w, scale),
        ),
      ),
    );

Widget _dialogFrame({required Widget child}) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 24),
      child: PixelPanel(padding: const EdgeInsets.all(14), child: child),
    );

Widget _bigButton(String label, VoidCallback? onTap, {Color color = AppColors.yellow}) => SizedBox(
      width: double.infinity,
      child: PixelButton(
        height: 50,
        color: onTap == null ? AppColors.creamDark : color,
        borderColor: AppColors.brown,
        onTap: onTap,
        child: Text(label, style: thai(17, bold: true)),
      ),
    );

// ---------------------------------------------------------------------------
// Choosing who leads a phase

/// Asks who leads the current phase. Pops with a staff index, or null to decide later.
Future<int?> pickPhaseLead(BuildContext context, GameState s) {
  final p = s.project!;
  final phase = phasesFor(p.typeId)[p.phase];
  final candidates = leadCandidates(s);
  return showDialog<int>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => _dialogFrame(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('ขั้น${phase.name}', style: thai(20, bold: true), textAlign: TextAlign.center),
          Text('ใครจะเป็นหัวหน้าขั้นนี้? (${statName(p.typeId, phase.stats[0])} + ${statName(p.typeId, phase.stats[1])})',
              style: thai(14, color: AppColors.muted), textAlign: TextAlign.center),
          Text('คนที่ถนัด (★) ได้แต้มมากกว่า · คนที่เป็นหัวหน้าขั้นก่อน ๆ แล้วเลือกไม่ได้ · คนที่พักอยู่บ้านเลือกได้ กลับมาแล้วทำต่อเลย',
              style: thai(13, color: AppColors.muted), textAlign: TextAlign.center),
          const SizedBox(height: 10),
          Flexible(
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final i in candidates)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: PixelButton(
                height: 54,
                color: i == p.lead ? AppColors.yellow : AppColors.creamDark,
                borderColor: AppColors.brown,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                onTap: () => Navigator.of(ctx).pop(i),
                child: Row(children: [
                  staffFace(s.workers[i], scale: 1.5),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                      Text('${hasAptitude(s.workers[i], phase) ? '★ ' : ''}${s.workers[i].name}',
                          style: thai(14, bold: true), maxLines: 1, overflow: TextOverflow.ellipsis),
                      Text(
                          s.workers[i].present
                              ? '${s.workers[i].job.name} · พลังงาน ${s.workers[i].energy.round()}%'
                              : '${s.workers[i].job.name} · ไม่อยู่ กลับมาอีก ${s.workers[i].awayDays} วัน',
                          style: thai(12, color: s.workers[i].present ? AppColors.muted : AppColors.red)),
                    ]),
                  ),
                  Text('พลัง ${phasePower(s.workers[i], phase)}', style: pixel(14, color: AppColors.optic)),
                ]),
              ),
            ),
              ]),
            ),
          ),
          const SizedBox(height: 4),
          PixelButton(
            height: 44,
            onTap: () => Navigator.of(ctx).pop(null),
            child: Text('ไว้ทีหลัง', style: thai(15)),
          ),
        ],
      ),
    ),
  );
}

// ---------------------------------------------------------------------------
// A staff member asks the CEO for a challenge

/// Shows the offer, rolls it if accepted, and shows the result. Returns true if it was attempted.
Future<bool> showChallenge(BuildContext context, GameState s, ChallengeOffer offer, Random random) async {
  final w = s.workers[offer.worker];
  final accepted = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => _dialogFrame(
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          staffFace(w, scale: 3),
          const SizedBox(width: 12),
          Expanded(
            child: Text('"บอสครับ! ขอลองท้าทายด้าน${statName(s.project?.typeId, offer.stat)}หน่อย รับรองว่าเจ๋ง!"',
                style: thai(16, bold: true)),
          ),
        ]),
        const SizedBox(height: 8),
        Text('${w.name} · ${w.job.name} Lv${w.level}', style: thai(13, color: AppColors.muted)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(8),
          color: AppColors.creamDark,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('โอกาสสำเร็จ ${offer.chance}%', style: pixel(18, color: AppColors.optic)),
            Text('สำเร็จ: แต้ม${statName(s.project?.typeId, offer.stat)} +$challengeMinPoints-$challengeMaxPoints',
                style: thai(13, color: AppColors.durability)),
            Text('พลาด: บั๊ก +$challengeMinBugs-$challengeMaxBugs', style: thai(13, color: AppColors.red)),
            Text('รับคำท้าได้ครั้งเดียวต่อสินค้า', style: thai(12, color: AppColors.muted)),
          ]),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: PixelButton(
              height: 48,
              onTap: () => Navigator.of(ctx).pop(false),
              child: Text('ไม่ดีกว่า', style: thai(16)),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: PixelButton(
              height: 48,
              color: AppColors.yellow,
              borderColor: AppColors.brown,
              onTap: () => Navigator.of(ctx).pop(true),
              child: Text('ลุยเลย!', style: thai(16, bold: true)),
            ),
          ),
        ]),
      ]),
    ),
  );
  if (accepted != true || !context.mounted) return false;
  final result = resolveChallenge(s, offer, random);
  await showDialog<void>(
    context: context,
    builder: (ctx) => MessageDialog(
      title: result.success ? 'สำเร็จ!' : 'พลาด...',
      body: result.success
          ? '${w.name} ทำได้! แต้ม${statName(s.project?.typeId, offer.stat)} +${result.change} · กระแส +$challengeHype'
          : '${w.name} ทำพังนิดหน่อย บั๊กเพิ่ม ${result.change}',
      button: 'โอเค',
    ),
  );
  return true;
}

// ---------------------------------------------------------------------------
// PhotoExpo

/// The yearly trade show: pick a booth, send staff, watch the judges vote.
class ExpoDialog extends StatefulWidget {
  const ExpoDialog({super.key, required this.state, required this.random});

  final GameState state;
  final Random random;

  @override
  State<ExpoDialog> createState() => _ExpoDialogState();
}

class _ExpoDialogState extends State<ExpoDialog> {
  int _step = 0; // 0 booth, 1 staff, 2 voting
  int _booth = 0;
  final Set<int> _staff = {};
  ExpoResult? _result;
  int _shownVotes = 0;
  Timer? _timer;

  GameState get _s => widget.state;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _run() {
    setState(() {
      _result = runExpo(_s, _booth, _staff.toList(), widget.random);
      _step = 2;
    });
    _timer = Timer.periodic(const Duration(milliseconds: 700), (t) {
      if (!mounted) return;
      setState(() => _shownVotes++);
      if (_shownVotes >= expoJudges) t.cancel();
    });
  }

  @override
  Widget build(BuildContext context) {
    return _dialogFrame(
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('PhotoExpo ${_s.year}', style: pixel(22, color: AppColors.red), textAlign: TextAlign.center),
        const SizedBox(height: 6),
        if (_step == 0) ..._boothStep(),
        if (_step == 1) ..._staffStep(),
        if (_step == 2) ..._voteStep(),
      ]),
    );
  }

  List<Widget> _boothStep() => [
        Text('งานแสดงสินค้ากล้องประจำปี! จะเปิดบูธไหม?', style: thai(15), textAlign: TextAlign.center),
        Text('เงินทุน ${baht(_s.money)}', style: thai(13, color: AppColors.muted), textAlign: TextAlign.center),
        const SizedBox(height: 10),
        for (var i = 0; i < booths.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: PixelButton(
              height: 48,
              color: _s.money >= booths[i].cost ? AppColors.creamDark : const Color(0xFFD9D0B5),
              borderColor: AppColors.brown,
              onTap: _s.money >= booths[i].cost
                  ? () => setState(() {
                        _booth = i;
                        _step = 1;
                      })
                  : null,
              child: Row(children: [
                Expanded(child: Text(booths[i].name, style: thai(16, bold: true))),
                Text(baht(booths[i].cost), style: pixel(15)),
              ]),
            ),
          ),
        const SizedBox(height: 4),
        PixelButton(height: 44, onTap: () => Navigator.of(context).pop(), child: Text('ปีนี้ไม่ไป', style: thai(15))),
      ];

  List<Widget> _staffStep() {
    final here = [for (var i = 0; i < _s.workers.length; i++) if (_s.workers[i].present) i];
    return [
      Text('ส่งใครไปประจำบูธ? (สูงสุด $maxExpoStaff คน)', style: thai(15), textAlign: TextAlign.center),
      Text('คนที่ไปจะไม่อยู่ออฟฟิศ $expoAwayDays วัน · ดีไซน์ + ใช้งาน ช่วยเรียกคน',
          style: thai(13, color: AppColors.muted), textAlign: TextAlign.center),
      const SizedBox(height: 8),
      for (final i in here)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: PixelButton(
            height: 50,
            color: _staff.contains(i) ? AppColors.yellow : AppColors.creamDark,
            borderColor: AppColors.brown,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            onTap: () => setState(() {
              if (_staff.contains(i)) {
                _staff.remove(i);
              } else if (_staff.length < maxExpoStaff) {
                _staff.add(i);
              }
            }),
            child: Row(children: [
              staffFace(_s.workers[i], scale: 1.5),
              const SizedBox(width: 8),
              Expanded(child: Text(_s.workers[i].name, style: thai(14, bold: true), maxLines: 1, overflow: TextOverflow.ellipsis)),
              Text('เสน่ห์ ${_s.workers[i].stats[Stat.design]! + _s.workers[i].stats[Stat.usability]!}',
                  style: pixel(13, color: AppColors.design)),
            ]),
          ),
        ),
      const SizedBox(height: 6),
      _bigButton('เปิดบูธ! (${booths[_booth].name} ${baht(booths[_booth].cost)})', _run),
    ];
  }

  List<Widget> _voteStep() {
    final r = _result!;
    final done = _shownVotes >= expoJudges;
    final shown = [for (var j = 0; j < min(_shownVotes, expoJudges); j++) r.judgeVotes[j]];
    final ranking = List.of(r.entries)
      ..sort((a, b) => b.votes != a.votes ? b.votes.compareTo(a.votes) : b.score.compareTo(a.score));
    return [
      Text(done ? 'ผลโหวตกรรมการ' : 'กรรมการกำลังโหวต... ($_shownVotes/$expoJudges)',
          style: thai(15, bold: true), textAlign: TextAlign.center),
      const SizedBox(height: 8),
      for (var k = 0; k < r.entries.length; k++)
        Container(
          margin: const EdgeInsets.only(bottom: 4),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          color: r.entries[k].ours ? AppColors.yellow : AppColors.creamDark,
          child: Row(children: [
            Expanded(child: Text(r.entries[k].name, style: thai(14, bold: r.entries[k].ours))),
            for (var v = 0; v < shown.where((x) => x == k).length; v++)
              Container(width: 12, height: 12, margin: const EdgeInsets.only(left: 3), color: AppColors.red),
          ]),
        ),
      const SizedBox(height: 8),
      if (done) ...[
        Text(
          r.place == 0 ? 'ชนะเลิศ! ได้ถ้วยบูธยอดเยี่ยม' : 'ได้อันดับ ${r.place + 1} จาก ${ranking.length}',
          style: thai(18, color: r.place == 0 ? AppColors.red : AppColors.brown, bold: true),
          textAlign: TextAlign.center,
        ),
        Text('แฟนใหม่ +${commas(r.fansGained)} (${r.entries.first.votes} โหวต)', style: thai(15, color: AppColors.design), textAlign: TextAlign.center),
        if (r.orders > 0)
          Text('ร้านค้าสั่งของในงาน +${baht(r.orders)}', style: thai(15, color: AppColors.durability, bold: true), textAlign: TextAlign.center),
        if (r.hype > 0) Text('กระแสสินค้าที่กำลังพัฒนา +${r.hype}', style: thai(14, color: AppColors.red), textAlign: TextAlign.center),
        if (r.salesBoost) Text('สินค้าที่วางขายอยู่ขายดีขึ้น 25%', style: thai(14, color: AppColors.brown), textAlign: TextAlign.center),
        const SizedBox(height: 8),
        _bigButton('กลับออฟฟิศ', () => Navigator.of(context).pop()),
      ],
    ];
  }
}

// ---------------------------------------------------------------------------
// Camera of the Year

class AwardsDialog extends StatefulWidget {
  const AwardsDialog({super.key, required this.year, required this.categories});

  final int year;
  final List<AwardCategory> categories;

  @override
  State<AwardsDialog> createState() => _AwardsDialogState();
}

class _AwardsDialogState extends State<AwardsDialog> {
  bool _revealed = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => _revealed = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _dialogFrame(
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('งานประกาศรางวัลประจำปี ${widget.year}', style: thai(18, bold: true), textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Flexible(
          child: SingleChildScrollView(
            child: Column(children: [
              for (final c in widget.categories) _category(c),
            ]),
          ),
        ),
        const SizedBox(height: 8),
        _bigButton(_revealed ? 'ยอดเยี่ยม!' : 'กำลังเปิดซอง...', _revealed ? () => Navigator.of(context).pop() : null),
      ]),
    );
  }

  Widget _category(AwardCategory c) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: AppColors.creamDark, border: Border.all(color: AppColors.brown, width: 2)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(c.title, style: pixel(16, color: AppColors.red)),
        const SizedBox(height: 4),
        for (var i = 0; i < c.nominees.length; i++)
          Container(
            margin: const EdgeInsets.only(bottom: 2),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            color: _revealed && i == c.winner ? AppColors.yellow : Colors.transparent,
            child: Row(children: [
              Expanded(
                child: Text('${c.nominees[i].ours ? '★ ' : ''}${c.nominees[i].name}',
                    style: thai(14, bold: c.nominees[i].ours)),
              ),
              if (_revealed) Text('${c.nominees[i].score}/40', style: pixel(13)),
            ]),
          ),
        if (_revealed)
          Text(c.weWon ? 'เราได้รางวัล! แฟน +$awardFans และยอดขายเพิ่ม' : 'ปีนี้ยังไม่ได้ ไว้ปีหน้า!',
              style: thai(13, color: c.weWon ? AppColors.durability : AppColors.muted, bold: c.weWon)),
      ]),
    );
  }
}
