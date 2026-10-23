import 'dart:math';

import 'package:flutter/material.dart';

import 'catalog.dart';
import 'game_state.dart';
import 'owner.dart';
import 'sim.dart';
import 'lang.dart';
import 'theme.dart';
import 'worker_sprite.dart';

// At the start of every phase (the first one is writing the proposal) the player flips through
// the staff (and two outsiders for hire) one card at a time, then watches them do the phase's
// big push. Everyday work afterwards only adds a point at a time.

/// Picks who does the current phase, runs their push and shows it. Returns false when the player
/// decided later (the phase waits for a pick: the project card has a "เลือก" button).
Future<bool> runProposal(BuildContext context, GameState s, Random random) async {
  final p = s.project;
  if (p == null || p.fixing || p.phasePicked) return false;
  final writer = await showDialog<ProposalWriter>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _ProposalPicker(state: s),
  );
  if (writer == null || !context.mounted || s.project == null) return false;
  final phase = phasesFor(p.typeId)[p.phase];
  final result = writeProposal(s, writer, random);
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _WritingDialog(state: s, writer: writer, result: result, phase: phase, first: p.phase == 0),
  );
  return true;
}

/// A look for the outsiders (they aren't staff, so they have no look of their own).
final _outsiderLooks = [
  OwnerLook(hair: 5, hairColor: 2, skin: 1, top: 1, topColor: 7, bottom: 1, bottomColor: 2, gender: Gender.female),
  OwnerLook(hair: 2, hairColor: 6, skin: 2, top: 2, topColor: 0, bottom: 0, bottomColor: 6),
];

Widget _writerSprite(GameState s, ProposalWriter w, double scale, int index) {
  final i = w.worker;
  if (i != null) return workerSprite(s.workers[i], scale);
  return OwnerSprite(_outsiderLooks[index % _outsiderLooks.length], scale: scale);
}

class _ProposalPicker extends StatefulWidget {
  const _ProposalPicker({required this.state});
  final GameState state;

  @override
  State<_ProposalPicker> createState() => _ProposalPickerState();
}

class _ProposalPickerState extends State<_ProposalPicker> {
  late final List<ProposalWriter> _writers = proposalWriters(widget.state);
  late int _index = _firstAvailable();

  int _firstAvailable() {
    for (var k = 0; k < _writers.length; k++) {
      if (proposalProblem(widget.state, _writers[k]) == null) return k;
    }
    return 0;
  }

  void _step(int d) => setState(() => _index = (_index + d) % _writers.length);

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final p = s.project!;
    final w = _writers[_index];
    final problem = proposalProblem(s, w);
    final i = w.worker;
    final energy = i == null ? 100.0 : s.workers[i].energy;
    final phase = phasesFor(p.typeId)[p.phase];
    final stats = phase.stats;
    final staffCount = _writers.where((x) => x.worker != null).length;
    final outsiderIndex = i == null ? _index - staffCount : 0;
    final star = i != null && hasAptitude(s.workers[i], phase);

    Widget arrow(String t, int d) => SizedBox(
          width: 40,
          height: 34,
          child: PixelButton(
            color: AppColors.yellow,
            borderColor: AppColors.brown,
            padding: EdgeInsets.zero,
            onTap: () => _step(d),
            child: Text(t, style: pixel(18)),
          ),
        );

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      child: PixelPanel(
        padding: EdgeInsets.zero,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          // Title bar with arrows
          Container(
            color: AppColors.slate,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            child: Row(children: [
              arrow('◀', -1),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Column(children: [
                  Text(phase.name, style: thai(16, color: AppColors.cream, bold: true), textAlign: TextAlign.center),
                  Text(tr('ใครทำขั้นตอนนี้?', 'Who does this step?'), style: thai(13, color: AppColors.light), textAlign: TextAlign.center),
                  Text('${_index + 1}/${_writers.length}', style: pixel(14, color: AppColors.yellow)),
                  ]),
                ),
              ),
              arrow('▶', 1),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
            child: Row(children: [
              Expanded(
                  child: FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text('${star ? '★ ' : ''}${w.name}', style: thai(18, bold: true), maxLines: 1, softWrap: false))),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                color: i == null ? AppColors.yellow : (s.workers[i].present ? AppColors.green : AppColors.creamDark),
                child: Text(i == null ? tr('คนนอก', 'Outsider') : (s.workers[i].present ? tr('อยู่', 'In') : tr('ไม่อยู่', 'Away')),
                    style: thai(12, color: i != null && s.workers[i].present ? AppColors.cream : AppColors.brown, bold: true)),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Container(
              decoration: BoxDecoration(color: Colors.white, border: Border.all(color: AppColors.creamDark, width: 2)),
              padding: const EdgeInsets.all(8),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                // Who: job, level, sprite at a desk, energy
                SizedBox(
                  width: 130,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Text(w.title, style: thai(14, color: AppColors.optic, bold: true), maxLines: 1)),
                      Text('Lv${w.level}', style: pixel(14, color: AppColors.durability)),
                    ]),
                    const SizedBox(height: 4),
                    Container(
                      height: 78,
                      color: const Color(0xFFF1ECF8),
                      alignment: Alignment.bottomCenter,
                      child: Stack(alignment: Alignment.bottomCenter, children: [
                        Positioned(bottom: 0, child: _writerSprite(s, w, 3, outsiderIndex)),
                        // a little desk in front of them
                        Positioned(
                          bottom: 0,
                          child: Container(
                            width: 76,
                            height: 18,
                            decoration: BoxDecoration(
                              color: const Color(0xFFE6CFA3),
                              border: Border.all(color: AppColors.ink, width: 2),
                            ),
                          ),
                        ),
                      ]),
                    ),
                    const SizedBox(height: 4),
                    Row(children: [
                      Text(tr('พลัง', 'Power'), style: thai(11, color: AppColors.red, bold: true)),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Container(
                          height: 8,
                          color: AppColors.creamDark,
                          alignment: Alignment.centerLeft,
                          child: FractionallySizedBox(
                            widthFactor: (energy / 100).clamp(0.0, 1.0),
                            child: Container(color: AppColors.optic),
                          ),
                        ),
                      ),
                    ]),
                  ]),
                ),
                const SizedBox(width: 10),
                // Stats: the ones this product is scored on are highlighted
                Expanded(
                  child: Column(children: [
                    for (final st in Stat.values)
                      Opacity(
                        opacity: stats.contains(st) ? 1 : 0.35,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Row(children: [
                            PixelImage(statIcon(p.typeId, st), width: 20, height: 20),
                            const SizedBox(width: 6),
                            Expanded(child: Text(statName(p.typeId, st), style: thai(14, color: statColor[st]!))),
                            Text('${w.stats[st]}', style: pixel(16)),
                          ]),
                        ),
                      ),
                  ]),
                ),
              ]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
            child: Row(children: [
              Text(tr('ค่าจ้าง', 'Fee'), style: thai(14, color: AppColors.optic)),
              const Spacer(),
              Text(w.cost == 0 ? tr('ฟรี', 'Free') : baht(w.cost), style: pixel(18, color: w.cost == 0 ? AppColors.durability : AppColors.brown)),
            ]),
          ),
          // fixed height (3 short lines), so every card is the same size and the buttons don't jump
          Container(
            height: 56,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              problem ??
                  (i == null
                      ? tr('คนนอกไม่เหนื่อย แต่ต้องจ่ายเงิน และไม่มีหัวหน้าขั้นจากทีมเรา', 'Outsiders don\'t get tired, but cost money, and nobody from our team leads the phase')
                      : (s.workers[i].present
                              ? tr('พลังงาน -${proposalEnergy.round()}% แล้วเป็นหัวหน้าขั้นนี้', 'Energy -${proposalEnergy.round()}%, then leads this phase')
                              : tr('ทำจากบ้าน: พักนานขึ้นอีก $homePushDays วัน (กลับมาอีก ${s.workers[i].awayDays + homePushDays} วัน) แล้วเป็นหัวหน้าขั้นนี้', 'From home: rests $homePushDays days longer (back in ${s.workers[i].awayDays + homePushDays} days), then leads this phase')) +
                          (star ? tr('\n★ ถนัดขั้นนี้ แต้มมากกว่า', '\n★ their speciality: more points') : '')),
              style: thai(12, color: problem == null ? AppColors.muted : AppColors.red),
              textAlign: TextAlign.center,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
            child: Row(children: [
              Expanded(
                child: PixelButton(
                  height: 46,
                  onTap: () => Navigator.of(context).pop(),
                  child: Text(tr('ไว้ทีหลัง', 'Later'), style: thai(15)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: PixelButton(
                  height: 46,
                  color: problem == null ? AppColors.yellow : AppColors.creamDark,
                  borderColor: AppColors.brown,
                  onTap: problem == null ? () => Navigator.of(context).pop(w) : null,
                  child: Text(p.phase == 0 ? tr('ให้คนนี้เขียน', 'This one writes it') : tr('ให้คนนี้ทำ', 'This one does it'), style: thai(16, bold: true)),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// "Writing the proposal…": the writer at a desk with a light bulb, the stats counting up.
class _WritingDialog extends StatefulWidget {
  const _WritingDialog(
      {required this.state, required this.writer, required this.result, required this.phase, required this.first});
  final GameState state;
  final ProposalWriter writer;
  final ProposalResult result;
  final Phase phase;
  final bool first; // the proposal (first phase)

  @override
  State<_WritingDialog> createState() => _WritingDialogState();
}

class _WritingDialogState extends State<_WritingDialog> with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))
    ..forward();

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final p = s.project!;
    final type = productTypeById(p.typeId);
    final w = widget.writer;
    final writerIndex = w.name == tr('ที่ปรึกษาชื่อดัง', 'Star Consultant') ? 1 : 0;
    final doing = widget.first ? tr('เขียนข้อเสนอ', 'writing the proposal') : tr('ทำขั้น${widget.phase.name}', 'working on ${widget.phase.name}');
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      child: PixelPanel(
        padding: EdgeInsets.zero,
        child: AnimatedBuilder(
          animation: _anim,
          builder: (context, _) {
            final t = _anim.value;
            final done = _anim.isCompleted;
            final times = min(widget.result.times, 1 + (t * widget.result.times).floor());
            return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Container(
                color: AppColors.slate,
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(w.name, style: thai(17, color: AppColors.cream, bold: true), textAlign: TextAlign.center),
              ),
              const SizedBox(height: 8),
              FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.center, child: Text(done ? tr('$doingเสร็จแล้ว!', 'Finished ${widget.first ? 'the proposal' : widget.phase.name}!') : tr('กำลัง$doing${'.' * (1 + (t * 9).floor() % 3)}', '${doing[0].toUpperCase()}${doing.substring(1)}${'.' * (1 + (t * 9).floor() % 3)}'),
                  style: thai(17, color: AppColors.optic, bold: true), textAlign: TextAlign.center, maxLines: 1, softWrap: false)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Container(
                  height: 120,
                  decoration: BoxDecoration(color: Colors.white, border: Border.all(color: AppColors.creamDark, width: 2)),
                  child: Row(children: [
                    // writer at a desk with a light bulb that pops up
                    SizedBox(
                      width: 120,
                      child: Stack(alignment: Alignment.bottomCenter, children: [
                        Positioned(bottom: 6, child: _writerSprite(s, w, 3, writerIndex)),
                        Positioned(
                          bottom: 6,
                          child: Container(
                            width: 84,
                            height: 22,
                            decoration: BoxDecoration(color: const Color(0xFFE6CFA3), border: Border.all(color: AppColors.ink, width: 2)),
                          ),
                        ),
                        Positioned(
                          top: 6 - 4 * sin(t * pi * 6).abs(),
                          right: 18,
                          child: Opacity(opacity: (t * 3).clamp(0.0, 1.0), child: const PixelImage('idea', width: 24, height: 24)),
                        ),
                      ]),
                    ),
                    Expanded(
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text(tr('$times ครั้ง', '$times times'), style: thai(18, color: AppColors.optic, bold: true)),
                        const SizedBox(height: 6),
                        Wrap(spacing: 10, runSpacing: 4, alignment: WrapAlignment.center, children: [
                          for (final e in widget.result.gains.entries)
                            Column(children: [
                              PixelImage(statIcon(p.typeId, e.key), width: 20, height: 20),
                              Text('${(e.value * t).round()}', style: pixel(18, color: statColor[e.key]!)),
                            ]),
                          Column(children: [
                            const PixelImage('hud_hype', width: 20, height: 20),
                            Text('${(widget.result.hype * t).round()}', style: pixel(18, color: AppColors.red)),
                          ]),
                        ]),
                      ]),
                    ),
                  ]),
                ),
              ),
              // fixed height (3 lines) for both "working…" and "done", so the dialog never changes size
              Container(
                height: 66,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Text(
                  !widget.first
                      ? (done ? tr('ขั้น${widget.phase.name}คืบหน้าไปเยอะ! (กระแส +${widget.result.hype})', 'Big progress on ${widget.phase.name}! (hype +${widget.result.hype})') : tr('ลุยขั้น${widget.phase.name}...', 'Tackling ${widget.phase.name}...'))
                      : done
                          ? tr('งั้นทำ${type.name}สำหรับสาย${p.theme}กันเลย! (กระแส +${widget.result.hype})', 'Let\'s make a ${type.name} for ${L(p.theme)}! (hype +${widget.result.hype})')
                          : tr('ถ้าเป็น${type.name}สำหรับสาย${p.theme}ล่ะก็...', 'A ${type.name} for ${L(p.theme)}, you say...'),
                  style: thai(15),
                  textAlign: TextAlign.center,
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: PixelButton(
                  height: 46,
                  color: done ? AppColors.yellow : AppColors.creamDark,
                  borderColor: AppColors.brown,
                  onTap: done ? () => Navigator.of(context).pop() : () => _anim.value = 1,
                  child: Text(done ? (widget.first ? tr('เริ่มพัฒนา!', 'Start developing!') : tr('ทำต่อ!', 'Carry on!')) : tr('ข้าม', 'Skip'), style: thai(16, bold: true)),
                ),
              ),
            ]);
          },
        ),
      ),
    );
  }
}
