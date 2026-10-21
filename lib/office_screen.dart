import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import 'catalog.dart';
import 'company_screen.dart';
import 'develop_screen.dart';
import 'dialogs.dart';
import 'game_state.dart';
import 'office_scene.dart';
import 'owner_screen.dart';
import 'repair_screen.dart';
import 'research_screen.dart';
import 'review_dialog.dart';
import 'sales_screen.dart';
import 'sim.dart';
import 'specs.dart';
import 'staff_screen.dart';
import 'storage.dart';
import 'theme.dart';

const int monthMs = 8000; // real milliseconds per in-game month (8 s)
// A month is 28 days (daysPerMonth), so one day lasts about 286 ms.
const Duration dayLength = Duration(microseconds: monthMs * 1000 ~/ daysPerMonth);
const double officeY = 108; // where the office picture starts on the board
const double helperBubbleChance = 0.35; // how often non-lead staff show their points

class OfficeScreen extends StatefulWidget {
  const OfficeScreen({super.key, required this.state});

  final GameState state;

  @override
  State<OfficeScreen> createState() => _OfficeScreenState();
}

class _OfficeScreenState extends State<OfficeScreen> {
  final _random = Random();
  late final GameState _s = widget.state;
  final _scene = OfficeSceneController();
  Timer? _timer;
  int _holds = 0; // dialogs and menu screens open: the clock stops while any are
  bool _gameOver = false;
  bool _stallShown = false;

  /// Dialogs waiting their turn (phase lead, challenge, review, news, expo, awards ...).
  final List<Future<void> Function()> _queue = [];
  bool _runningQueue = false;

  String? _toast;
  Timer? _toastTimer;

  bool get _paused => _holds > 0 || _gameOver;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(dayLength, (_) => _tick());
    // A game saved mid-phase without a lead asks again.
    final p = _s.project;
    if (p != null && p.lead == null) _enqueue(_chooseLead);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _toastTimer?.cancel();
    super.dispose();
  }

  // ---------- pausing and the dialog queue ----------

  /// Runs [job] with the clock stopped.
  Future<T> _hold<T>(Future<T> Function() job) async {
    setState(() => _holds++);
    try {
      return await job();
    } finally {
      if (mounted) setState(() => _holds--);
    }
  }

  void _enqueue(Future<void> Function() job) {
    _queue.add(job);
    _runQueue();
  }

  Future<void> _runQueue() async {
    if (_runningQueue) return;
    _runningQueue = true;
    while (_queue.isNotEmpty && mounted && !_gameOver) {
      final job = _queue.removeAt(0);
      await _hold(job);
    }
    _runningQueue = false;
  }

  // ---------- game loop ----------

  void _tick() {
    if (_paused) return;
    late DayEvents e;
    _s.notAtDesk = _scene.notSeated(); // only staff sitting at their own desk work today
    setState(() => e = simulateDay(_s, _random));
    _show(e);
  }

  void _show(DayEvents e) {
    final p = _s.project;
    for (final g in e.gains) {
      if (g.worker == p?.lead || _random.nextDouble() < helperBubbleChance) {
        _scene.bubble(g.worker, '+${g.amount}', AppColors.cream, AppColors.cream, icon: 'stat_${g.stat.name}');
      }
    }
    final found = e.defectBy;
    if (found != null) _scene.bubble(found, '', AppColors.red, AppColors.red, icon: 'bug');
    for (final (i, n) in e.fixes) {
      if (_random.nextDouble() < 0.5) _scene.bubble(i, 'แก้บั๊ก $n · ไอเดีย +$n', AppColors.ink, AppColors.green);
    }
    if (e.fixingStarted) _showToast('ครบ 4 ขั้นแล้ว! ทุกคนช่วยกันแก้บั๊ก บั๊กที่แก้ได้กลายเป็นไอเดียพอยต์');
    final boost = e.boostStart;
    if (boost != null) {
      _scene.bubble(boost, 'ไฟลุก! แต้ม x1.5', AppColors.cream, AppColors.red);
      _showToast('${_s.workers[boost].name} ไฟลุก! แต้ม x1.5 แต่ใช้พลังงาน x2 จนจบขั้นนี้');
    }
    final office = e.officeOffer;
    if (office != null) _enqueue(() => _offerMove(office));
    for (final i in e.wentHome) {
      _scene.bubble(i, 'หมดแรง กลับบ้านก่อน', AppColors.cream, AppColors.muted);
    }

    if (e.stalled && !_stallShown) {
      _stallShown = true;
      _showToast('ไม่มีใครอยู่ออฟฟิศ งานหยุดรอ');
    } else if (!e.stalled) {
      _stallShown = false;
    }

    if (e.newPhase != null) _enqueue(_chooseLead);
    final ch = e.challenger;
    if (ch != null) _scene.sendToCeo(ch, () => _enqueue(() => _challenge(ch)));
    if (e.projectDone) _enqueue(_finishProject);
    final job = e.jobDone;
    if (job != null) {
      _scene.bubbleAt(const Offset(100, 24), job.paid > 0 ? '+${baht(job.paid)}' : 'ไม่ได้เงิน',
          job.onTime ? AppColors.durability : AppColors.red, AppColors.cream);
      _enqueue(() => _message(
            job.onTime ? 'ซ่อมเสร็จทันกำหนด!' : 'ซ่อมไม่ทันกำหนด',
            job.onTime
                ? '${job.job.title}\n${job.job.client} จ่ายค่าซ่อม ${baht(job.paid)} และบอกต่อเพื่อน ๆ (แฟน +$repairFans)'
                : '${job.job.title} ทำไปได้ ${(job.job.progress * 100).round()}%\n'
                    '${job.job.client} จ่ายให้แค่ ${baht(job.paid)}',
          ));
    }
    final research = e.researchDone;
    if (research != null) {
      _enqueue(() => _message('วิจัยเสร็จแล้ว!', '${researchById(research).name}\n${researchById(research).description}'));
    }

    final month = e.month;
    if (month != null) {
      final net = month.net;
      _scene.bubbleAt(const Offset(100, 24), net >= 0 ? '+${baht(net)}' : baht(net),
          net >= 0 ? AppColors.durability : AppColors.red, AppColors.cream);
      if (_s.debtMonths >= bankruptAfterMonths) {
        _bankrupt(); // deletes the save, so don't save this month
        return;
      }
      saveGame(_s);
      final ended = month.sales.where((m) => m.endedNow).map((m) => m.product.name).toList();
      if (_s.money < 0) {
        _showToast('เงินติดลบ! อีก ${bankruptAfterMonths - _s.debtMonths} เดือนถ้ายังติดลบ บริษัทจะล้มละลาย');
      } else if (ended.isNotEmpty) {
        _showToast('${ended.join(', ')} เลิกวางขายแล้ว');
      } else {
        _showToast('สิ้นเดือน: ขาย +${baht(month.income)} · จ่าย -${baht(month.costs)}');
      }
    }

    final awardsYear = e.awardsYear;
    if (awardsYear != null) {
      final categories = cameraOfTheYear(_s, awardsYear, _random);
      if (categories.isNotEmpty) {
        _enqueue(() => showDialog<void>(
              context: context,
              barrierDismissible: false,
              builder: (_) => AwardsDialog(year: awardsYear, categories: categories),
            ));
      }
    }
    final news = e.news;
    if (news != null) _enqueue(() => _message('ข่าววงการกล้อง · ค.ศ. ${_s.year}', news));
    if (e.expo) {
      _enqueue(() => showDialog<void>(
            context: context,
            barrierDismissible: false,
            builder: (_) => ExpoDialog(state: _s, random: _random),
          ));
    }
  }

  // ---------- dialogs ----------

  Future<void> _message(String title, String body) => showDialog<void>(
        context: context,
        builder: (_) => MessageDialog(title: title, body: body, button: 'รับทราบ'),
      );

  Future<void> _chooseLead() async {
    final p = _s.project;
    if (p == null || p.fixing) return;
    final pick = await pickPhaseLead(context, _s);
    if (pick != null && mounted) setState(() => p.phaseLeads[p.phase] = pick);
  }

  Future<void> _challenge(int worker) async {
    final p = _s.project;
    if (p != null && !p.fixing && !p.challengeUsed && _s.workers[worker].present) {
      await showChallenge(context, _s, challengeFor(_s, worker), _random);
    }
    if (mounted) setState(() {});
    _scene.backToSeat(worker);
  }

  Future<void> _finishProject() async {
    final p = _s.project;
    if (p == null) return;
    final review = reviewProject(_s, _random);
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ReviewDialog(
        productName: p.fullName,
        scores: review.scores,
        expectedUnits: review.demand.round(),
        newFans: review.newFans,
        researchPoints: review.total,
      ),
    );
    if (!mounted) return;
    final oldRank = _s.rankIndex;
    setState(() => launchProduct(_s, review));
    saveGame(_s);
    _showToast(_s.rankIndex > oldRank
        ? 'บริษัทเติบโต! → ${ranks[_s.rankIndex]} (ค่าเช่าออฟฟิศเพิ่มขึ้น)'
        : '${p.fullName} วางขายแล้ว! ยอดขายจะเข้าทุกเดือน');
  }

  Future<void> _bankrupt() async {
    _gameOver = true;
    _timer?.cancel();
    await deleteSave();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => MessageDialog(
        title: 'บริษัทล้มละลาย',
        body: '${_s.companyName} เงินติดลบ $bankruptAfterMonths เดือนติดต่อกัน\n'
            'ออกสินค้าไปทั้งหมด ${_s.released.length} ชิ้น · แฟน ${commas(_s.fans)} คน',
        button: 'เริ่มบริษัทใหม่',
      ),
    );
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const OwnerScreen()),
      (_) => false,
    );
  }

  Future<void> _offerMove(int level) async {
    if (_s.officeLevel + 1 != level) return;
    final o = offices[level];
    final ok = await confirmDialog(
      context,
      'ย้ายไป${o.name}?',
      'บริษัทมีเงินถึง ${baht(o.unlockMoney)} แล้ว!\n'
          'ค่าย้าย ${baht(o.moveCost)} · มีโต๊ะให้พนักงาน ${o.desks} คน · ค่าเช่า x${o.rentMult}\n'
          'ถ้ายังไม่ย้าย กดย้ายทีหลังได้ที่หน้าบริษัท',
      'ย้ายเลย',
    );
    if (!ok || !mounted) return;
    _move();
  }

  void _move() {
    String? error;
    setState(() => error = moveOffice(_s));
    final problem = error;
    if (problem != null) {
      _showToast(problem);
      return;
    }
    saveGame(_s);
    _showToast('ย้ายมา${_s.office.name}แล้ว! รับพนักงานได้ ${_s.maxStaff} คน');
  }

  // ---------- menus (the clock stops on every one) ----------

  Future<void> _openMenu(Widget screen) async {
    final hadLead = _s.project?.lead != null;
    await _hold(() => Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => screen)));
    if (!mounted) return;
    saveGame(_s);
    setState(() {});
    final p = _s.project;
    if (hadLead && p != null && !p.fixing && p.lead == null) _enqueue(_chooseLead); // their lead was let go
  }

  Future<void> _openDevelop() async {
    if (_s.project != null) {
      _showToast('กำลังพัฒนาอยู่ รอให้เสร็จก่อน');
      return;
    }
    if (_s.job != null) {
      _showToast('กำลังทำงานซ่อมอยู่ ทำให้เสร็จก่อนค่อยพัฒนาสินค้า');
      return;
    }
    final project = await _hold(() => Navigator.of(context).push<Project>(
          MaterialPageRoute(builder: (_) => DevelopScreen(state: _s)),
        ));
    if (project == null || !mounted) return;
    String? error;
    setState(() => error = startProject(_s, project));
    final problem = error;
    if (problem != null) {
      _showToast(problem);
      return;
    }
    saveGame(_s);
    _showToast('เริ่มพัฒนา ${project.fullName}!');
    _enqueue(_chooseLead);
  }

  Future<void> _openRepair() async {
    if (_s.project != null || _s.job != null) {
      _showToast(_s.job != null ? 'มีงานซ่อมค้างอยู่แล้ว' : 'กำลังพัฒนาสินค้าอยู่ รับงานซ่อมไม่ได้');
      return;
    }
    final job = await _hold(() => Navigator.of(context).push<RepairJob>(
          MaterialPageRoute(builder: (_) => RepairScreen(state: _s)),
        ));
    if (job == null || !mounted) return;
    String? error;
    setState(() => error = startJob(_s, job));
    final problem = error;
    if (problem != null) {
      _showToast(problem);
      return;
    }
    saveGame(_s);
    _showToast('รับงาน ${job.title} แล้ว! ต้องเสร็จใน ${job.days} วัน');
  }

  void _showToast(String message) {
    _toastTimer?.cancel();
    setState(() => _toast = message);
    _toastTimer = Timer(const Duration(milliseconds: 2600), () {
      if (mounted) setState(() => _toast = null);
    });
  }

  // ---------- layout ----------

  @override
  Widget build(BuildContext context) {
    final s = _s;
    final p = s.project;
    final job = s.job;
    return GameBoard(
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          // HUD
          Positioned(left: 14, top: 10, child: Text(dateLabel(s.day), style: thai(13, color: AppColors.light))),
          Positioned(
            right: 14,
            top: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
              color: AppColors.yellow,
              child: Text('Lv${s.rankIndex + 1} · ${ranks[s.rankIndex]}', style: pixel(13)),
            ),
          ),
          Positioned(
            left: 14,
            right: 14,
            top: 32,
            child: Text(s.companyName,
                style: pixel(22, color: AppColors.yellow), maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
          Positioned(
            left: 14,
            top: 66,
            width: 160,
            height: 36,
            child: _hudBox(icon: 'coin', value: baht(s.money), valueColor: s.money < 0 ? AppColors.red : AppColors.brown),
          ),
          Positioned(
            left: 180,
            top: 66,
            width: 100,
            height: 36,
            child: _hudBox(icon: 'heart', value: commas(s.fans)),
          ),
          // Idea points (from fixed bugs); tap to spend them on items in the staff screen
          Positioned(
            left: 286,
            top: 66,
            width: 90,
            height: 36,
            child: Semantics(
              button: true,
              label: 'ไอเดียพอยต์ ${s.ideaPoints} เปิดหน้าพนักงานเพื่อใช้ไอเท็ม',
              child: GestureDetector(
                onTap: () => _openMenu(StaffScreen(state: s)),
                child: _hudBox(icon: 'idea', value: commas(s.ideaPoints), valueColor: AppColors.optic),
              ),
            ),
          ),

          // The office with everyone in it
          Positioned(
            left: 0,
            top: officeY,
            child: OfficeScene(
              state: s,
              controller: _scene,
              paused: _paused,
              onOwnerTap: () => _openMenu(CompanyScreen(state: s, onMove: _move)),
            ),
          ),
          if (_holds > 0 && !_gameOver)
            Positioned(
              right: 8,
              top: officeY + 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                color: AppColors.ink,
                child: Text('หยุดเวลา', style: thai(12, color: AppColors.yellow)),
              ),
            ),

          // Current project, or an invitation to start one
          Positioned(left: 14, top: 474, width: 362, height: 262, child: p != null ? _projectCard(s, p) : job != null ? _jobCard(s, job) : _idleCard(s)),

          // Bottom menu
          Positioned(left: 0, top: gameH - 84, width: gameW, height: 84, child: _nav()),

          if (_toast != null)
            Positioned(
              left: 10,
              right: 10,
              top: gameH - 124,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  color: AppColors.brown,
                  child: Text(_toast!, style: thai(14, color: AppColors.cream), textAlign: TextAlign.center),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _hudBox({required String icon, String? label, required String value, Color valueColor = AppColors.brown}) {
    return PixelPanel(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          PixelImage(icon, width: 16, height: 16),
          if (label != null) ...[const SizedBox(width: 6), Text(label, style: thai(13))],
          const SizedBox(width: 4),
          Expanded(
            child: FittedBox(
              alignment: Alignment.centerRight,
              fit: BoxFit.scaleDown,
              child: Text(value, style: pixel(17, color: valueColor)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _idleCard(GameState s) {
    final onSale = s.released.where((r) => r.onSale).length;
    final researching = s.researching;
    return PixelPanel(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('ยังไม่มีสินค้าที่กำลังพัฒนา', style: thai(18, bold: true)),
          const SizedBox(height: 4),
          Text(
            s.released.isEmpty
                ? 'เริ่มจากอุปกรณ์เสริม (6 เดือน) ก่อนก็ได้นะ'
                : 'วางขายอยู่ $onSale ชิ้น · ล่าสุด ${s.released.last.name}',
            style: thai(14, color: AppColors.muted),
            textAlign: TextAlign.center,
          ),
          Text('ค่าใช้จ่ายต่อเดือน ${baht(s.monthlyCosts)} · ไอเดียพอยต์ ${s.ideaPoints}',
              style: thai(14, color: AppColors.muted)),
          if (researching != null)
            Text('กำลังวิจัย ${researchById(researching).name} (อีก ${(s.researchDaysLeft / daysPerMonth).ceil()} เดือน)',
                style: thai(13, color: AppColors.optic)),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
              flex: 3,
              child: PixelButton(
                height: 58,
                color: AppColors.yellow,
                borderColor: AppColors.brown,
                onTap: _openDevelop,
                child: Text('พัฒนาสินค้าใหม่', style: thai(18, bold: true)),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: PixelButton(
                height: 58,
                color: AppColors.creamDark,
                borderColor: AppColors.brown,
                onTap: _openRepair,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('รับงานซ่อม', style: thai(16, bold: true)),
                  Text('ได้เงินเร็ว', style: thai(11, color: AppColors.muted)),
                ]),
              ),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _jobCard(GameState s, RepairJob job) {
    final rate = repairRate(s, job.stat);
    final daysNeeded = rate <= 0 ? 999 : ((job.work - job.done) / rate).ceil();
    final late = daysNeeded > job.daysLeft;
    return PixelPanel(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('งานซ่อม · เหลือ ${job.daysLeft} วัน', style: thai(13, color: AppColors.muted)),
          Text(job.title, style: thai(18, bold: true), maxLines: 1, overflow: TextOverflow.ellipsis),
          Text('ลูกค้า: ${job.client}', style: thai(14, color: AppColors.muted)),
          const SizedBox(height: 10),
          Row(children: [
            Text('ทักษะ${statLabel[job.stat]}', style: thai(14, color: statColor[job.stat]!, bold: true)),
            const Spacer(),
            Text('${min(job.done, job.work)}/${job.work}', style: pixel(15)),
          ]),
          const SizedBox(height: 4),
          Container(
            height: 16,
            decoration: BoxDecoration(color: AppColors.creamDark, border: Border.all(color: AppColors.brown, width: 2)),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(widthFactor: job.progress, child: Container(color: statColor[job.stat]!)),
            ),
          ),
          const SizedBox(height: 4),
          Text(late ? 'ท่าทางจะไม่ทันกำหนด!' : 'น่าจะทันกำหนด',
              style: thai(13, color: late ? AppColors.red : AppColors.durability, bold: true)),
          const Spacer(),
          Row(children: [
            Text('ค่าจ้างเมื่อเสร็จ', style: thai(15)),
            const Spacer(),
            Text(baht(job.pay), style: pixel(20, color: AppColors.durability)),
          ]),
          Text('ไม่ทันกำหนดได้แค่ส่วนหนึ่ง (${(repairLatePay * 100).round()}% × งานที่ทำไป)',
              style: thai(12, color: AppColors.muted)),
        ],
      ),
    );
  }

  Widget _fixingCard(GameState s, Project p) {
    final type = productTypeById(p.typeId);
    final total = p.fixed + p.defects;
    final penalty = p.defects * bugPenalty;
    return PixelPanel(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            PixelImage(type.icon, width: 32, height: 32),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('ครบ 4 ขั้นแล้ว · ทุกคนช่วยกันแก้บั๊ก', style: thai(13, color: AppColors.muted)),
                Text(p.fullName, style: thai(16, bold: true), maxLines: 1, overflow: TextOverflow.ellipsis),
              ]),
            ),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Text('บั๊กที่เหลือ', style: thai(16)),
            const Spacer(),
            Text('${p.defects}', style: pixel(28, color: p.defects == 0 ? AppColors.durability : AppColors.red)),
          ]),
          Container(
            height: 14,
            decoration: BoxDecoration(color: AppColors.creamDark, border: Border.all(color: AppColors.brown, width: 2)),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: total == 0 ? 1 : p.fixed / total,
                child: Container(color: AppColors.green),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text('แก้ไปแล้ว ${p.fixed} · ได้ไอเดียพอยต์ +${p.fixed} (รวม ${s.ideaPoints})',
              style: thai(14, color: AppColors.optic, bold: true)),
          Text('ไอเดียพอยต์ใช้ซื้อไอเท็มให้พนักงานได้ที่หน้าพนักงาน', style: thai(12, color: AppColors.muted)),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            child: PixelButton(
              height: 50,
              color: AppColors.creamDark,
              borderColor: AppColors.brown,
              onTap: () => _enqueue(_finishProject),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('ออกขายเลย ไม่รอแก้บั๊ก', style: thai(15, bold: true)),
                Text('บั๊กที่เหลือทำให้คะแนนรีวิวลดราว ${penalty.toStringAsFixed(1)} ต่อคน',
                    style: thai(11, color: AppColors.red)),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _projectCard(GameState s, Project p) {
    if (p.fixing) return _fixingCard(s, p);
    final type = productTypeById(p.typeId);
    final lead = p.lead;
    final leader = lead == null ? null : s.workers[lead];
    final monthsLeft = ((100 - p.progress) / type.progressPerDay / daysPerMonth).ceil();

    Widget stat(Stat st) => Expanded(
          child: Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Row(children: [
              Text(statLabel[st]!, style: thai(14)),
              const Spacer(),
              Text('${p.points[st]}', style: pixel(15, color: statColor[st]!)),
            ]),
          ),
        );

    return PixelPanel(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PixelImage(type.icon, width: 32, height: 32),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.sequelOf == null ? 'กำลังพัฒนา · เหลือราว $monthsLeft เดือน' : 'ภาคต่อ · เหลือราว $monthsLeft เดือน',
                        style: thai(13, color: AppColors.muted)),
                    Text('${p.fullName} · ${type.name} × ${p.theme}',
                        style: thai(16, bold: true), maxLines: 1, overflow: TextOverflow.ellipsis),
                    if (p.specs.isNotEmpty)
                      Text(specSummary(p.typeId, p.specs),
                          style: thai(12, color: AppColors.muted), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              Text('${p.progress.floor()}%', style: pixel(15)),
            ],
          ),
          const SizedBox(height: 8),

          // Phase steps: done / current / waiting
          Row(
            children: [
              for (var i = 0; i < phases.length; i++)
                Expanded(
                  child: Container(
                    height: 26,
                    margin: EdgeInsets.only(right: i < phases.length - 1 ? 4 : 0),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: i < p.phase
                          ? AppColors.green
                          : i == p.phase
                              ? AppColors.yellow
                              : AppColors.creamDark,
                      border: Border.all(color: AppColors.brown, width: i == p.phase ? 2 : 1),
                    ),
                    child: Text(phases[i].name, style: thai(12, bold: i == p.phase)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Row(children: [
            Expanded(
              child: Text(
                leader == null
                    ? 'ขั้น${phases[p.phase].name}: ยังไม่มีหัวหน้า'
                    : 'หัวหน้า: ${hasAptitude(leader, phases[p.phase]) ? '★ ' : ''}${leader.name}'
                        '${p.boostWorker == lead ? ' 🔥' : ''}${leader.present ? '' : ' (พักอยู่ รอกลับมา)'}',
                style: thai(13, color: leader == null ? AppColors.red : AppColors.muted, bold: leader == null),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            // Once picked, a phase lead stays until the phase ends; the button is only for an empty slot.
            if (leader == null)
              PixelButton(
                height: 30,
                color: AppColors.yellow,
                borderColor: AppColors.brown,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                onTap: () => _enqueue(_chooseLead),
                child: Text('เลือก', style: thai(13, bold: true)),
              ),
          ]),
          const SizedBox(height: 6),
          Container(
            height: 14,
            decoration: BoxDecoration(color: AppColors.creamDark, border: Border.all(color: AppColors.brown, width: 2)),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(widthFactor: p.progress / 100, child: Container(color: AppColors.green)),
            ),
          ),
          const SizedBox(height: 8),
          Row(children: [stat(Stat.optic), stat(Stat.usability)]),
          const SizedBox(height: 2),
          Row(children: [stat(Stat.design), stat(Stat.durability)]),
          const Spacer(),
          Row(children: [
            Text('บั๊ก (แก้หลังครบ 4 ขั้น)', style: thai(14)),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              color: p.defects == 0 ? AppColors.green : AppColors.red,
              child: Text('${p.defects}', style: pixel(15, color: AppColors.cream)),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _nav() {
    final labels = ['พัฒนา', 'พนักงาน', 'วิจัย', 'ยอดขาย', 'บริษัท'];
    final actions = <VoidCallback>[
      _openDevelop,
      () => _openMenu(StaffScreen(state: _s)),
      () => _openMenu(ResearchScreen(state: _s)),
      () => _openMenu(SalesScreen(state: _s)),
      () => _openMenu(CompanyScreen(state: _s, onMove: _move)),
    ];
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 10, 6, 14),
      decoration: const BoxDecoration(
        color: AppColors.ink,
        border: Border(top: BorderSide(color: AppColors.yellow, width: 3)),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: PixelButton(
                  color: i == 0 ? AppColors.yellow : AppColors.slate,
                  borderColor: i == 0 ? AppColors.cream : AppColors.slateLine,
                  padding: EdgeInsets.zero,
                  onTap: actions[i],
                  child: Text(
                    labels[i],
                    style: thai(14, color: i == 0 ? AppColors.brown : AppColors.cream, bold: i == 0),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
