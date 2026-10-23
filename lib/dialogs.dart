import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import 'catalog.dart';
import 'game_state.dart';
import 'lang.dart';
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
            child: Text('"${challengeLine(statName(s.project?.typeId, offer.stat), random)}"',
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
            Text(tr('โอกาสสำเร็จ ${offer.chance}%', 'Success chance ${offer.chance}%'), style: pixel(18, color: AppColors.optic)),
            Text(tr('สำเร็จ: แต้ม${statName(s.project?.typeId, offer.stat)} +$challengeMinPoints-$challengeMaxPoints', 'Success: ${statName(s.project?.typeId, offer.stat)} +$challengeMinPoints-$challengeMaxPoints'),
                style: thai(13, color: AppColors.durability)),
            Text(tr('พลาด: บั๊ก +$challengeMinBugs-$challengeMaxBugs', 'Fail: bugs +$challengeMinBugs-$challengeMaxBugs'), style: thai(13, color: AppColors.red)),
            Text(tr('รับคำท้าได้ครั้งเดียวต่อสินค้า', 'One challenge per product'), style: thai(12, color: AppColors.muted)),
          ]),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: PixelButton(
              height: 48,
              onTap: () => Navigator.of(ctx).pop(false),
              child: Text(tr('ไม่ดีกว่า', 'Better not'), style: thai(16)),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: PixelButton(
              height: 48,
              color: AppColors.yellow,
              borderColor: AppColors.brown,
              onTap: () => Navigator.of(ctx).pop(true),
              child: Text(tr('ลุยเลย!', 'Go for it!'), style: thai(16, bold: true)),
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
      title: result.success ? tr('สำเร็จ!', 'Success!') : tr('พลาด...', 'Failed...'),
      body: result.success
          ? tr('${w.name} ทำได้! แต้ม${statName(s.project?.typeId, offer.stat)} +${result.change} · กระแส +$challengeHype', '${w.name} did it! ${statName(s.project?.typeId, offer.stat)} +${result.change} · hype +$challengeHype')
          : tr('${w.name} ทำพังนิดหน่อย บั๊กเพิ่ม ${result.change}', '${w.name} broke a few things: bugs +${result.change}'),
      button: tr('โอเค', 'OK'),
    ),
  );
  return true;
}

// ---------------------------------------------------------------------------
// PhotoExpo

/// What the expo dialog hands back: the show was run; play it full screen.
class ExpoRun {
  const ExpoRun(this.result, this.staff);
  final ExpoResult result;
  final List<Worker> staff;
}

/// The yearly camera show: pick one of this year's three shows and who staffs the booth.
/// Pops with an [ExpoRun] (then the office plays [ExpoEventScreen]) or null when skipped.
class ExpoDialog extends StatefulWidget {
  const ExpoDialog({super.key, required this.state, required this.random});

  final GameState state;
  final Random random;

  @override
  State<ExpoDialog> createState() => _ExpoDialogState();
}

class _ExpoDialogState extends State<ExpoDialog> {
  int _step = 0; // 0 show, 1 staff
  int _booth = 0;
  final Set<int> _staff = {};

  GameState get _s => widget.state;
  late final List<String> _names = expoEventNames(_s.year);

  void _run() {
    final staff = [for (final i in _staff) _s.workers[i]];
    final result = runExpo(_s, _booth, _staff.toList(), widget.random);
    Navigator.of(context).pop(ExpoRun(result, staff));
  }

  @override
  Widget build(BuildContext context) {
    return _dialogFrame(
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(tr('งานโชว์กล้อง ${_s.year}', 'Camera Shows ${_s.year}'),
            style: thai(20, color: AppColors.red, bold: true), textAlign: TextAlign.center),
        const SizedBox(height: 6),
        if (_step == 0) ..._boothStep(),
        if (_step == 1) ..._staffStep(),
      ]),
    );
  }

  static const _sizeName = [('งานเล็ก', 'Small show'), ('งานกลาง', 'Medium show'), ('งานใหญ่', 'Big show')];

  List<Widget> _boothStep() => [
        Text(tr('ปีนี้มีงานโชว์กล้อง 3 งาน จะไปออกบูธงานไหน?', 'Three camera shows this year. Which one do we exhibit at?'),
            style: thai(15), textAlign: TextAlign.center),
        Text(tr('เงินทุน ${baht(_s.money)} · บูธที่มีคนมาดูเยอะที่สุดชนะ', 'Money ${baht(_s.money)} · the booth with the biggest crowd wins'),
            style: thai(13, color: AppColors.muted), textAlign: TextAlign.center),
        const SizedBox(height: 10),
        for (var i = 0; i < booths.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: PixelButton(
              height: 56,
              color: _s.money >= booths[i].cost ? AppColors.creamDark : const Color(0xFFD9D0B5),
              borderColor: AppColors.brown,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              onTap: _s.money >= booths[i].cost
                  ? () => setState(() {
                        _booth = i;
                        _step = 1;
                      })
                  : null,
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text(_names[i], style: thai(15, bold: true), maxLines: 1, softWrap: false)),
                    Text(
                        '${tr(_sizeName[i].$1, _sizeName[i].$2)} · ${tr('ผู้ชมราว', 'about')} ${commas(expoCrowd(i, _s.year))} ${tr('คน', 'people')}',
                        style: thai(12, color: AppColors.muted)),
                  ]),
                ),
                Text(baht(booths[i].cost), style: pixel(15)),
              ]),
            ),
          ),
        const SizedBox(height: 4),
        PixelButton(
            height: 44, onTap: () => Navigator.of(context).pop(), child: Text(tr('ปีนี้ไม่ไป', 'Skip this year'), style: thai(15))),
      ];

  List<Widget> _staffStep() {
    final here = [for (var i = 0; i < _s.workers.length; i++) if (_s.workers[i].present) i];
    return [
      Text(tr('ส่งใครไปประจำบูธ? (สูงสุด $maxExpoStaff คน)', 'Who staffs the booth? (up to $maxExpoStaff)'),
          style: thai(15), textAlign: TextAlign.center),
      Text(
          tr('คนที่ไปจะไม่อยู่ออฟฟิศ $expoAwayDays วัน · ดีไซน์ + ใช้งาน ช่วยเรียกคน',
              'They are away for $expoAwayDays days · design + usability pull in the crowd'),
          style: thai(13, color: AppColors.muted),
          textAlign: TextAlign.center),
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
              Expanded(child: FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text(_s.workers[i].name, style: thai(14, bold: true), maxLines: 1, softWrap: false))),
              Text('${tr('เสน่ห์', 'Charm')} ${_s.workers[i].stats[Stat.design]! + _s.workers[i].stats[Stat.usability]!}',
                  style: pixel(13, color: AppColors.design)),
            ]),
          ),
        ),
      const SizedBox(height: 6),
      _bigButton(tr('ออกบูธ! (${baht(booths[_booth].cost)})', 'Open the booth! (${baht(booths[_booth].cost)})'), _run),
    ];
  }
}

/// What a staff member says when they come with a bold idea (a different line each time).
String challengeLine(String stat, Random r) {
  final th = [
    'บอส! ขอลองท้าทายด้าน$statหน่อย รับรองว่าเจ๋ง!',
    'บอส! ผมมีไอเดียบ้า ๆ เรื่อง$stat ขอลองได้มั้ย?',
    'ให้โอกาสฉันลองของใหม่ด้าน$statสักครั้งนะบอส!',
    'เมื่อคืนฝันเห็นวิธีเพิ่ม$stat ขอลองเลยได้ไหม?',
    'ถ้าสำเร็จ $statจะพุ่งปรี๊ด! ถ้าพลาด… ก็แค่บั๊กนิดหน่อย',
    'บอส! ผมอยากเสี่ยงดูสักตั้ง เรื่อง$stat ไว้ใจผมเถอะ!',
    'ไอเดียนี้อาจเปลี่ยนวงการ$stat ไปเลยนะบอส!',
    'ขอเวลาบอสแป๊บ… มีแผนลับเพิ่ม$stat!',
  ];
  final en = [
    'Boss! Let me try something bold with $stat — it\'ll be great!',
    'Boss, I\'ve got a crazy $stat idea. Can I give it a go?',
    'Give me one shot at something new for $stat, boss!',
    'I dreamt of a way to boost $stat last night. Let me try!',
    'If it works, $stat goes through the roof! If not… just a few bugs.',
    'Boss, I want to take a risk on $stat. Trust me!',
    'This idea could change $stat forever, boss!',
    'Got a minute, boss? I have a secret plan for $stat!',
  ];
  final i = r.nextInt(th.length);
  return tr(th[i], en[i]);
}
