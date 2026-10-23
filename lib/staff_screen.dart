import 'dart:math';

import 'package:flutter/material.dart';

import 'catalog.dart';
import 'dialogs.dart';
import 'game_state.dart';
import 'lang.dart';
import 'sim.dart';
import 'theme.dart';

/// Staff list: train people, and place job ads to find new ones while there are free desks.
class StaffScreen extends StatefulWidget {
  const StaffScreen({super.key, required this.state});

  final GameState state;

  @override
  State<StaffScreen> createState() => _StaffScreenState();
}

class _StaffScreenState extends State<StaffScreen> {
  final _random = Random();
  List<Worker> _applicants = [];
  String? _adFrom; // channel the applicants came from
  String? _message;

  GameState get _s => widget.state;
  bool get _full => _s.workers.length >= _s.maxStaff;

  void _train(Worker w) {
    setState(() {
      final error = trainWorker(_s, _s.workers.indexOf(w), _random);
      _message = error ??
          (w.present
              ? tr('${w.name} อบรมเสร็จ! เลเวล ${w.level} (พลังงาน -${trainEnergy.round()}% · เงินเดือนเป็น ${baht(_s.pay(w.salary))})', '${w.name} finished training! Level ${w.level} (energy -${trainEnergy.round()}% · salary now ${baht(_s.pay(w.salary))})')
              : tr('${w.name} อบรมเสร็จ! เลเวล ${w.level} แต่หมดแรง กลับไปพักที่บ้านก่อน', '${w.name} finished training! Level ${w.level}, but worn out and resting at home'));
    });
  }

  Future<void> _advertise(RecruitChannel c) async {
    final ok = await confirmDialog(
      context,
      tr('ลงประกาศที่${c.name}?', 'Advertise with ${c.name}?'),
      '${c.id == andromeda ? tr('ค่าส่งสัญญาณข้ามกาแล็กซี่ ${baht(c.cost)} · ตัวละครพิเศษ 3 ตน พลังสูงมาก (เงินเดือน +${baht(specialSalary)})', 'Intergalactic signal ${baht(c.cost)} · 3 special characters, hugely skilled (salary +${baht(specialSalary)})') : c.id == milkyWay ? tr('ค่าส่งสัญญาณทั่วทางช้างเผือก ${baht(c.cost)} · คนดังวงการกล้อง 3 คน เลเวล ${c.minLevel}-${c.maxLevel}', 'Milky Way broadcast ${baht(c.cost)} · 3 famous camera people, level ${c.minLevel}-${c.maxLevel}') : tr('ค่าประกาศ ${baht(c.cost)} · ผู้สมัครเลเวล ${c.minLevel}-${c.maxLevel} จำนวน 3 คน', 'Ad costs ${baht(c.cost)} · 3 applicants, level ${c.minLevel}-${c.maxLevel}')}'
          '${_full ? tr('\nโต๊ะเต็มแล้ว ถ้าได้คนถูกใจ จ้างแทนคนเดิมได้', '\nAll desks are taken: you can hire someone in place of a current worker') : ''}',
      tr('ลงประกาศ', 'Advertise'),
    );
    if (!ok || !mounted) return;
    setState(() {
      final (applicants, error) = placeAd(_s, c, _random);
      if (error != null) {
        _message = error;
      } else {
        _applicants = applicants;
        _adFrom = c.name;
        _message = c.id == andromeda
            ? tr('ยานอวกาศลงจอด! มีตัวละครพิเศษ ${applicants.length} ตนมาสมัคร', 'A spaceship landed! ${applicants.length} special characters applied')
            : c.id == milkyWay
            ? applicants.isEmpty
                ? tr('คนดังทุกคนอยู่กับเราแล้ว ไม่มีใครเหลือให้ชวน', 'Every famous name already works for us')
                : tr('คนดังวงการกล้อง ${applicants.length} คนสนใจร่วมงาน!', '${applicants.length} famous camera people want to join!')
            : tr('มีคนมาสมัคร ${applicants.length} คนจาก${c.name}', '${applicants.length} applicants from ${c.name}');
      }
    });
  }

  void _hire(Worker w) {
    setState(() {
      final error = hire(_s, w);
      if (error != null) {
        _message = error;
      } else {
        _applicants = [];
        _adFrom = null;
        _message = tr('ยินดีต้อนรับ ${w.name}! พรุ่งนี้เดินเข้าออฟฟิศเลย', 'Welcome, ${w.name}! They start tomorrow');
      }
    });
  }

  Future<void> _fire(int i) async {
    final w = _s.workers[i];
    final leads = _s.project?.lead == i;
    final ok = await confirmDialog(
      context,
      tr('เลิกจ้าง ${w.name}?', 'Dismiss ${w.name}?'),
      tr('จ่ายค่าชดเชย ${baht(severancePay(w, _s.year))} (เงินเดือน $severanceMonths เดือน)',
              'Severance ${baht(severancePay(w, _s.year))} ($severanceMonths months of salary)') +
          (leads ? tr('\nเขาเป็นหัวหน้าขั้นนี้อยู่ ต้องเลือกหัวหน้าใหม่', '\nThey lead this phase: you will pick a new lead') : ''),
      tr('เลิกจ้าง', 'Dismiss'),
    );
    if (!ok || !mounted) return;
    setState(() {
      final error = fireWorker(_s, i);
      _message = error ?? tr('${w.name} ออกจากบริษัทแล้ว', '${w.name} has left the company');
    });
  }

  /// Desks are full: pick who this applicant replaces.
  Future<void> _replace(Worker newcomer) async {
    final i = await showDialog<int>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 24),
        child: PixelPanel(
          padding: const EdgeInsets.all(12),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(tr('จ้าง ${newcomer.name} แทนใคร?', 'Hire ${newcomer.name} in place of whom?'), style: thai(17, bold: true), textAlign: TextAlign.center),
            Text(tr('${newcomer.job.name} Lv${newcomer.level} · ค่าแรกเข้า ${baht(_s.pay(newcomer.hireFee))} + ค่าชดเชยคนเดิม', '${newcomer.job.name} Lv${newcomer.level} · signing fee ${baht(_s.pay(newcomer.hireFee))} + severance'),
                style: thai(12, color: AppColors.muted), textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Flexible(
              child: SingleChildScrollView(
                child: Column(children: [
                  for (var k = 0; k < _s.workers.length; k++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: PixelButton(
                        height: 50,
                        color: AppColors.creamDark,
                        borderColor: AppColors.brown,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        onTap: () => Navigator.of(ctx).pop(k),
                        child: Row(children: [
                          staffFace(_s.workers[k], scale: 1.5),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text('${_s.workers[k].name} · Lv${_s.workers[k].level}',
                                      style: thai(14, bold: true), maxLines: 1, softWrap: false)),
                                  Text(tr('${_s.workers[k].job.name} · ค่าชดเชย ${baht(severancePay(_s.workers[k], _s.year))}', '${_s.workers[k].job.name} · severance ${baht(severancePay(_s.workers[k], _s.year))}'),
                                      style: thai(11, color: AppColors.muted)),
                                ]),
                          ),
                        ]),
                      ),
                    ),
                ]),
              ),
            ),
            PixelButton(height: 44, onTap: () => Navigator.of(ctx).pop(), child: Text(tr('ยกเลิก', 'Cancel'), style: thai(15))),
          ]),
        ),
      ),
    );
    if (i == null || !mounted) return;
    final old = _s.workers[i];
    setState(() {
      final error = replaceWorker(_s, i, newcomer);
      if (error != null) {
        _message = error;
      } else {
        _applicants = [];
        _adFrom = null;
        _message = tr('${newcomer.name} มาแทน ${old.name} แล้ว!', '${newcomer.name} replaced ${old.name}!');
      }
    });
  }

  String _status(Worker w) {
    final pillows = w.stamina > 0 ? tr(' · หมอน ${w.stamina}/$maxStamina', ' · pillows ${w.stamina}/$maxStamina') : '';
    if (w.present) return tr('อยู่ออฟฟิศ · พลังงาน ${w.energy.round()}%$pillows', 'In the office · energy ${w.energy.round()}%$pillows');
    return w.energy >= 100 ? tr('ไปออกงาน อีก ${w.awayDays} วัน$pillows', 'Away at an event, ${w.awayDays} more days$pillows') : tr('พักที่บ้าน อีก ${w.awayDays} วัน$pillows', 'Resting at home, ${w.awayDays} more days$pillows');
  }

  /// Item shop for one worker: pay idea points, the item takes effect right away.
  Future<void> _items(int i) async {
    final w = _s.workers[i];
    final item = await showDialog<Item>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 24),
        child: PixelPanel(
          padding: const EdgeInsets.all(12),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              staffFace(w, scale: 2),
              const SizedBox(width: 8),
              Expanded(child: Text(tr('ให้ไอเท็ม ${w.name}', 'Give ${w.name} an item'), style: thai(17, bold: true))),
            ]),
            Text(tr('ไอเดียพอยต์ ${_s.ideaPoints}', 'Idea points ${_s.ideaPoints}'), style: pixel(16, color: AppColors.optic)),
            const SizedBox(height: 8),
            Flexible(
              child: SingleChildScrollView(
                child: Column(children: [
                  for (final it in items)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: PixelButton(
                        height: 48,
                        color: _s.ideaPoints >= it.cost ? AppColors.creamDark : const Color(0xFFD9D0B5),
                        borderColor: AppColors.brown,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        onTap: _s.ideaPoints >= it.cost ? () => Navigator.of(ctx).pop(it) : null,
                        child: Row(children: [
                          Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(it.name, style: thai(14, bold: true)),
                                  Text(it.note, style: thai(11, color: AppColors.muted)),
                                ]),
                          ),
                          Text('${it.cost}', style: pixel(16, color: AppColors.optic)),
                        ]),
                      ),
                    ),
                ]),
              ),
            ),
            PixelButton(height: 44, onTap: () => Navigator.of(ctx).pop(), child: Text(tr('ปิด', 'Close'), style: thai(15))),
          ]),
        ),
      ),
    );
    if (item == null || !mounted) return;
    setState(() {
      final error = useItem(_s, item, i);
      _message = error ?? tr('${w.name} ได้รับ${item.name}! (${item.note})', '${w.name} got the ${item.name}! (${item.note})');
    });
  }

  @override
  Widget build(BuildContext context) {
    return GameBoard(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ScreenHeader(tr('พนักงาน', 'Staff'), trailing: Text(baht(_s.money), style: pixel(17, color: AppColors.yellow))),
            const SizedBox(height: 6),
            Text(tr('เงินเดือนรวม ${baht(_s.pay(_s.salaries))}/เดือน · โต๊ะ ${_s.workers.length}/${_s.maxStaff}', 'Salaries ${baht(_s.pay(_s.salaries))}/month · desks ${_s.workers.length}/${_s.maxStaff}'),
                style: thai(13, color: AppColors.light)),
            Text(tr('ไอเดียพอยต์ ${_s.ideaPoints} (ได้จากการแก้บั๊ก) · กด "ไอเท็ม" เพื่อให้ของพนักงาน', 'Idea points ${_s.ideaPoints} (from fixing bugs) · tap "Item" to give staff something'),
                style: thai(13, color: AppColors.yellow)),
            const SizedBox(height: 8),
            Expanded(
              child: ListView(
                children: [
                  for (final w in _s.workers) ...[
                    _WorkerCard(
                      worker: w,
                      salary: _s.pay(w.salary),
                      status: _status(w),
                      action: tr('อบรม ${baht(_s.pay(w.trainCost))}', 'Train ${baht(_s.pay(w.trainCost))}'),
                      actionHint: tr('เลเวล +1 · พลังงาน -${trainEnergy.round()}%', 'Level +1 · energy -${trainEnergy.round()}%'),
                      onAction: () => _train(w),
                      onItem: () => _items(_s.workers.indexOf(w)),
                      onFire: _s.workers.length > 1 ? () => _fire(_s.workers.indexOf(w)) : null,
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (_applicants.isNotEmpty) ...[
                    Text(tr('ผู้สมัครจาก$_adFrom', 'Applicants from $_adFrom'), style: thai(16, color: AppColors.cream, bold: true)),
                    const SizedBox(height: 6),
                    for (final c in _applicants) ...[
                      _WorkerCard(
                        worker: c,
                        salary: _s.pay(c.salary),
                        candidate: true,
                        status: tr('เงินเดือน ${baht(_s.pay(c.salary))}', 'Salary ${baht(_s.pay(c.salary))}'),
                        action: _full ? tr('จ้างแทน\nคนเดิม', 'Hire as a\nreplacement') : tr('จ้าง ${baht(_s.pay(c.hireFee))}', 'Hire ${baht(_s.pay(c.hireFee))}'),
                        actionHint: _full ? tr('โต๊ะเต็ม', 'Desks full') : tr('ค่าแรกเข้า', 'Signing fee'),
                        onAction: () => _full ? _replace(c) : _hire(c),
                      ),
                      const SizedBox(height: 8),
                    ],
                    PixelButton(
                      height: 40,
                      color: AppColors.slate,
                      borderColor: AppColors.slateLine,
                      onTap: () => setState(() {
                        _applicants = [];
                        _adFrom = null;
                      }),
                      child: Text(tr('ไม่จ้างใครรอบนี้', 'Hire nobody this time'), style: thai(14, color: AppColors.cream)),
                    ),
                    const SizedBox(height: 12),
                  ],
                  Text(_full ? tr('ประกาศรับสมัครงาน (โต๊ะเต็ม: จ้างแทนคนเดิมได้)', 'Job ads (desks full: hire as a replacement)') : tr('ประกาศรับสมัครงาน', 'Job ads'),
                      style: thai(16, color: AppColors.cream, bold: true)),
                  Text(tr('ยิ่งแหล่งแพง คนที่มาสมัครยิ่งเก่ง', 'Pricier channels bring better applicants'), style: thai(13, color: AppColors.light)),
                  const SizedBox(height: 6),
                  for (final c in recruitChannels) ...[
                    _channel(c),
                    const SizedBox(height: 6),
                  ],
                ],
              ),
            ),
            if (_message != null)
              Container(
                margin: const EdgeInsets.only(top: 6),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                color: AppColors.brown,
                child: Text(_message!, style: thai(14, color: AppColors.cream), textAlign: TextAlign.center),
              ),
          ],
        ),
      ),
    );
  }

  Widget _channel(RecruitChannel c) {
    final open = c.fromYear <= _s.year;
    final usable = open && _s.money >= c.cost;
    return PixelButton(
      height: 54,
      color: usable ? AppColors.creamDark : const Color(0xFFD9D0B5),
      borderColor: AppColors.brown,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      onTap: usable ? () => _advertise(c) : null,
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text(c.name,
                style: thai(15, bold: true, color: open ? AppColors.brown : AppColors.muted),
                maxLines: 1, softWrap: false)),
            FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text(
                !open
                    ? tr('เปิดปี ${c.fromYear}', 'Opens in ${c.fromYear}')
                    : c.id == andromeda
                        ? tr('ลิง หุ่นยนต์ พ่อมด ซูเปอร์ฮีโร่… พลังเว่อร์!', 'Monkeys, robots, wizards, heroes!')
                        : c.id == milkyWay
                        ? tr('คนดังวงการกล้อง (ชื่อคุ้น ๆ) Lv${c.minLevel}-${c.maxLevel}', 'Camera legends Lv${c.minLevel}-${c.maxLevel}')
                        : tr('ผู้สมัคร Lv${c.minLevel}-${c.maxLevel}', 'Applicants Lv${c.minLevel}-${c.maxLevel}'),
                style: thai(12, color: AppColors.muted),
                maxLines: 1, softWrap: false)),
          ]),
        ),
        Text(baht(c.cost), style: pixel(15, color: open ? AppColors.brown : AppColors.muted)),
      ]),
    );
  }
}

class _WorkerCard extends StatelessWidget {
  const _WorkerCard({
    required this.worker,
    required this.salary,
    required this.status,
    required this.action,
    required this.actionHint,
    required this.onAction,
    this.onItem,
    this.onFire,
    this.candidate = false,
  });

  final Worker worker;
  final int salary; // in this year's money
  final String status;
  final String action;
  final String actionHint;
  final VoidCallback? onAction;
  final VoidCallback? onItem; // opens the item shop for this worker
  final VoidCallback? onFire; // lets this worker go
  final bool candidate;

  @override
  Widget build(BuildContext context) {
    final w = worker;
    return PixelPanel(
      color: candidate ? AppColors.creamDark : AppColors.cream,
      padding: const EdgeInsets.all(10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          staffFace(w, scale: 2.5),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text('${w.name} · Lv${w.level}', style: thai(15, bold: true), maxLines: 1, softWrap: false)),
                Text(tr('${w.job.name} · เงินเดือน ${baht(salary)}', '${w.job.name} · salary ${baht(salary)}'), style: thai(12, color: AppColors.muted)),
                if (w.special != null)
                  Text('✦ ${specialStaff.firstWhere((sp) => sp.id == w.special).blurb}',
                      style: thai(12, color: AppColors.design, bold: true)),
                if (famousOf(w) case final f?)
                  Text('★ ${tr(f.blurbTh, f.blurbEn)}', style: thai(12, color: AppColors.optic, bold: true)),
                Text(status, style: thai(12, color: w.present || candidate ? AppColors.durability : AppColors.red)),
                const SizedBox(height: 4),
                for (final s in Stat.values)
                  Row(children: [
                    SizedBox(
                      width: 80,
                      child: Text('${s == w.job.main ? '★' : ''}${statLabel[s]}',
                          style: thai(12), maxLines: 1, softWrap: false, overflow: TextOverflow.visible),
                    ),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          height: 8,
                          width: (w.stats[s]! * 5).clamp(2, 120).toDouble(),
                          color: statColor[s],
                        ),
                      ),
                    ),
                    SizedBox(width: 24, child: Text('${w.stats[s]}', style: pixel(12), textAlign: TextAlign.right)),
                  ]),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 88,
            child: Column(children: [
              PixelButton(
                height: 44,
                color: onAction == null ? AppColors.creamDark : AppColors.yellow,
                borderColor: AppColors.brown,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                onTap: onAction,
                child: Text(action, style: thai(12, bold: true), textAlign: TextAlign.center),
              ),
              const SizedBox(height: 2),
              Text(actionHint, style: thai(11, color: AppColors.muted)),
              if (onItem != null) ...[
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  child: PixelButton(
                    height: 36,
                    color: AppColors.creamDark,
                    borderColor: AppColors.brown,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    onTap: onItem,
                    child: Text(tr('ไอเท็ม', 'Item'), style: thai(13, bold: true)),
                  ),
                ),
              ],
              if (onFire != null) ...[
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  child: PixelButton(
                    height: 36,
                    color: AppColors.cream,
                    borderColor: AppColors.red,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    onTap: onFire,
                    child: Text(tr('เลิกจ้าง', 'Dismiss'), style: thai(13, color: AppColors.red, bold: true)),
                  ),
                ),
              ],
            ]),
          ),
        ],
      ),
    );
  }
}
