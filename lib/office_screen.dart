import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'catalog.dart';
import 'cloud.dart';
import 'company_screen.dart';
import 'develop_screen.dart';
import 'achievements.dart';
import 'awards_screen.dart';
import 'dialogs.dart';
import 'expo_screen.dart';
import 'game_state.dart';
import 'lang.dart';
import 'office_scene.dart';
import 'product_icon.dart';
import 'products_screen.dart';
import 'proposal_dialog.dart';
import 'repair_screen.dart';
import 'research_screen.dart';
import 'review_dialog.dart';
import 'sales_screen.dart';
import 'title_screen.dart';
import 'trophy_screen.dart';
import 'account_screen.dart';
import 'shop_screen.dart';
import 'sim.dart';
import 'specs.dart';
import 'staff_screen.dart';
import 'storage.dart';
import 'theme.dart';

const int monthMs = 16000; // real milliseconds per in-game month (16 s)
// A month is 28 days (daysPerMonth), so one day lasts about 286 ms.
const Duration dayLength = Duration(microseconds: monthMs * 1000 ~/ daysPerMonth);
const double topBarH = 34; // date and money bar
const double officeY = topBarH; // where the office picture starts on the board
const double infoYBase = officeY + sceneH; // status bar under the office on the base 390 × 844 board (644)
const double helperBubbleChance = 1.0; // how often non-lead staff show their points (points are rare now: show them all)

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

  /// The app is in the background (another app on top, screen off): time stops.
  bool _away = false;
  late final AppLifecycleListener _life;

  bool get _paused => _holds > 0 || _gameOver || _away;

  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(onStateChange: (st) {
      final away = st != AppLifecycleState.resumed;
      if (away != _away && mounted) setState(() => _away = away);
    });
    _timer = Timer.periodic(dayLength, (_) => _tick());
    // A game saved mid-phase without a lead asks again.
    final p = _s.project;
    if (p != null && !p.fixing && !p.phasePicked) _enqueue(_chooseLead);
  }

  @override
  void dispose() {
    _life.dispose();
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
        _scene.bubble(g.worker, g.amount > 0 ? '+${g.amount}' : (p != null && statMaxed(_s, p, g.stat) ? 'MAX' : ''), AppColors.cream, AppColors.cream,
            icon: _s.job != null ? 'stat_${g.stat.name}' : statIcon(p?.typeId, g.stat));
      }
    }
    final found = e.defectBy;
    if (found != null) _scene.bubble(found, '', AppColors.red, AppColors.red, icon: 'bug');
    for (final (i, n) in e.fixes) {
      // Fixing bugs: the fixed-bug icon with how many (each one is also an idea point).
      if (_random.nextDouble() < 0.5) _scene.bubble(i, '-$n', AppColors.cream, AppColors.cream, icon: 'bug_fix');
    }
    if (e.fixingStarted) _showToast(tr('ครบทุกขั้นแล้ว! ทุกคนช่วยกันแก้บั๊ก บั๊กที่แก้ได้กลายเป็นไอเดียพอยต์', 'All phases done! Everyone fixes bugs now; each fix becomes an idea point'));
    final boost = e.boostStart;
    if (boost != null) {
      _scene.bubble(boost, tr('ไฟลุก! แต้ม x1.5', 'On fire! Points x1.5'), AppColors.cream, AppColors.red);
      _showToast(tr('${_s.workers[boost].name} ไฟลุก! แต้ม x1.5 แต่ใช้พลังงาน x2 จนจบขั้นนี้', '${_s.workers[boost].name} is on fire! Points x1.5 but energy x2 until this phase ends'));
    }
    final office = e.officeOffer;
    if (office != null) _enqueue(() => _offerMove(office));
    for (final i in e.wentHome) {
      final (th, en) = goHomeLines[_random.nextInt(goHomeLines.length)];
      _scene.bubble(i, tr(th, en), AppColors.cream, AppColors.muted);
    }

    if (e.stalled && !_stallShown) {
      _stallShown = true;
      _showToast(tr('ไม่มีใครอยู่ออฟฟิศ งานหยุดรอ', 'Nobody is in the office; work is on hold'));
    } else if (!e.stalled) {
      _stallShown = false;
    }

    if (e.newPhase != null) _enqueue(_chooseLead);
    final ch = e.challenger;
    if (ch != null) _scene.sendToCeo(ch, () => _enqueue(() => _challenge(ch)));
    if (e.projectDone) _enqueue(_finishProject);
    final job = e.jobDone;
    if (job != null) {
      _scene.bubbleOwner(job.paid > 0 ? '+${baht(job.paid)}' : tr('ไม่ได้เงิน', 'No pay'),
          job.onTime ? AppColors.durability : AppColors.red, AppColors.cream);
      _enqueue(() => _message(
            job.onTime ? tr('ซ่อมเสร็จทันกำหนด!', 'Repair done on time!') : tr('ซ่อมไม่ทันกำหนด', 'Repair missed the deadline'),
            job.onTime
                ? tr('${job.job.title}\n${job.job.client} จ่ายค่าซ่อม ${baht(job.paid)} และบอกต่อเพื่อน ๆ (แฟน +$repairFans)', '${job.job.title}\n${job.job.client} paid ${baht(job.paid)} and told their friends (fans +$repairFans)')
                : tr('${job.job.title} ทำไปได้ ${(job.job.progress * 100).round()}%\n${job.job.client} จ่ายให้แค่ ${baht(job.paid)}',
                    '${job.job.title} got to ${(job.job.progress * 100).round()}%\n${job.job.client} paid only ${baht(job.paid)}'),
          ));
    }
    final research = e.researchDone;
    if (research != null) {
      _enqueue(() => _message(tr('วิจัยเสร็จแล้ว!', 'Research complete!'), '${researchById(research).name}\n${researchById(research).description}'));
    }

    final month = e.month;
    if (month != null) {
      final net = month.net;
      _scene.bubbleOwner(net >= 0 ? '+${baht(net)}' : baht(net),
          net >= 0 ? AppColors.durability : AppColors.red, AppColors.cream);
      if (_s.debtMonths >= bankruptAfterMonths) {
        _bankrupt(); // deletes the save
        return;
      }
      // No auto save: the game is only saved when the player presses Save (like Game Dev Story).
      if (month.taxYear > 0) {
        final body = month.tax > 0
            ? tr('กำไรทั้งปี ${month.taxYear}: ${baht(month.yearProfit)}\nจ่ายภาษีนิติบุคคล ${(profitTax * 100).round()}% = ${baht(month.tax)}', 'Profit for ${month.taxYear}: ${baht(month.yearProfit)}\nCorporate tax ${(profitTax * 100).round()}% = ${baht(month.tax)}')
            : tr('ปี ${month.taxYear} ไม่มีกำไร (${baht(month.yearProfit)})\nไม่ต้องเสียภาษี', 'No profit in ${month.taxYear} (${baht(month.yearProfit)})\nNo tax to pay');
        _enqueue(() => _message(tr('ภาษีสิ้นปี', 'Year-end tax'), body));
      }
      final ended = month.sales.where((m) => m.endedNow).map((m) => m.product.name).toList();
      if (_s.money < 0) {
        _showToast(tr('เงินติดลบ! อีก ${bankruptAfterMonths - _s.debtMonths} เดือนถ้ายังติดลบ บริษัทจะล้มละลาย', 'In the red! ${bankruptAfterMonths - _s.debtMonths} more months below zero and the company goes bankrupt'));
      } else if (ended.isNotEmpty) {
        _showToast(tr('${ended.join(', ')} เลิกวางขายแล้ว', '${ended.join(', ')} left the shops'));
      } else {
        _showToast(tr('สิ้นเดือน: ขาย +${baht(month.income)} · จ่าย -${baht(month.costs)}', 'Month end: sales +${baht(month.income)} · costs -${baht(month.costs)}'));
      }
    }

    final awardsYear = e.awardsYear;
    if (awardsYear != null) {
      final categories = yearAwards(_s, awardsYear, _random);
      if (categories.isNotEmpty) {
        _enqueue(() async {
          await Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => AwardsCeremonyScreen(year: awardsYear, categories: categories),
          ));
          _badges();
        });
      }
    }
    final news = e.news;
    if (news != null) _enqueue(() => _message(tr('ข่าววงการกล้อง · ค.ศ. ${_s.year}', 'Camera news · ${_s.year}'), news));
    if (e.expo) {
      _enqueue(() async {
        final run = await showDialog<ExpoRun>(
          context: context,
          barrierDismissible: false,
          builder: (_) => ExpoDialog(state: _s, random: _random),
        );
        if (run == null || !mounted) return;
        await Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => ExpoEventScreen(state: _s, result: run.result, staff: run.staff),
        ));
        _badges();
      });
    }
    if (month != null) _badges();
    _checkRank();
  }

  /// Unlocks trophy badges whose goals are met and says so.
  void _badges() {
    if (!mounted) return;
    final fresh = checkAchievements(_s);
    if (fresh.isEmpty) return;
    setState(() {});
    _enqueue(() async {
      if (await showBadgesUnlocked(context, fresh) && mounted) {
        await _openMenu(TrophyScreen(state: _s));
      }
    });
  }

  /// The company level we last told the player about (Lv shown next to the name).
  late int _shownRank = _s.rankIndex;

  /// A popup when the company reaches a new level (more fans).
  void _checkRank() {
    if (!mounted || _s.rankIndex <= _shownRank) return;
    _shownRank = _s.rankIndex;
    final lv = _s.rankIndex;
    final next = lv + 1 < ranks.length ? rankFans[lv + 1] : null;
    _enqueue(() => showDialog<void>(
          context: context,
          builder: (_) => MessageDialog(
            title: tr('บริษัทเลื่อนระดับ!', 'Company level up!'),
            body: tr(
                'Lv${lv + 1} · ${ranks[lv]}\nแฟน ${commas(_s.fans)} คน · ค่าเช่าออฟฟิศเพิ่มเป็น ${baht(_s.pay(_s.rent))}/เดือน'
                    '${next == null ? '\nบริษัทใหญ่ที่สุดแล้ว!' : '\nขั้นถัดไปเมื่อมีแฟน ${commas(next)} คน'}',
                'Lv${lv + 1} · ${ranks[lv]}\n${commas(_s.fans)} fans · office rent is now ${baht(_s.pay(_s.rent))}/month'
                    '${next == null ? '\nAs big as it gets!' : '\nNext level at ${commas(next)} fans'}'),
            button: tr('ปิด', 'Close'),
          ),
        ));
  }

  // ---------- dialogs ----------

  Future<void> _message(String title, String body) => showDialog<void>(
        context: context,
        builder: (_) => MessageDialog(title: title, body: body, button: tr('รับทราบ', 'OK')),
      );

  /// Who does the current phase (staff or an outsider): the card picker, then their big push.
  Future<void> _chooseLead() async {
    final p = _s.project;
    if (p == null || p.fixing || p.phasePicked) return;
    await runProposal(context, _s, _random);
    if (mounted) setState(() {});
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
        expectedUnits: (review.demand * (productTypeById(p.typeId).category == catFilm ? filmFloor : 1)).round(),
        newFans: (review.newFans * (1 + decorBonus(_s, 'fans'))).round(),
        researchPoints: researchGainFor(_s, review),
      ),
    );
    if (!mounted) return;
    setState(() => launchProduct(_s, review));
    _showToast(tr('${p.fullName} วางขายแล้ว! ยอดขายจะเข้าทุกเดือน', '${p.fullName} is on sale! Sales come in every month'));
    _checkRank();
  }

  Future<void> _bankrupt() async {
    _gameOver = true;
    _timer?.cancel();
    await deleteSave();
    await CloudSave.instance.deleteSlot(currentSlot);
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => MessageDialog(
        title: tr('บริษัทล้มละลาย', 'Bankrupt'),
        body: tr(
            '${_s.companyName} เงินติดลบ $bankruptAfterMonths เดือนติดต่อกัน\nออกสินค้าไปทั้งหมด ${_s.released.length} ชิ้น · แฟน ${commas(_s.fans)} คน',
            '${_s.companyName} was in the red for $bankruptAfterMonths months in a row\n${_s.released.length} products launched · ${commas(_s.fans)} fans'),
        button: tr('เริ่มบริษัทใหม่', 'Start a new company'),
      ),
    );
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const TitleScreen()),
      (_) => false,
    );
  }

  Future<void> _offerMove(int level) async {
    if (_s.officeLevel + 1 != level) return;
    final o = offices[level];
    final ok = await confirmDialog(
      context,
      tr('ย้ายไป${o.name}?', 'Move to the ${o.name}?'),
      tr(
          'บริษัทมีเงินถึง ${baht(o.unlockMoney)} แล้ว!\nค่าย้าย ${baht(o.moveCost)} · มีโต๊ะให้พนักงาน ${o.desks} คน · ค่าเช่า x${o.rentMult}\nถ้ายังไม่ย้าย กดย้ายทีหลังได้ที่หน้าบริษัท',
          'The company has reached ${baht(o.unlockMoney)}!\nMoving costs ${baht(o.moveCost)} · desks for ${o.desks} staff · rent x${o.rentMult}\nYou can also move later from the Company screen'),
      tr('ย้ายเลย', 'Move now'),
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
    _showToast(tr('ย้ายมา${_s.office.name}แล้ว! รับพนักงานได้ ${_s.maxStaff} คน', 'Moved to the ${_s.office.name}! Room for ${_s.maxStaff} staff'));
  }

  // ---------- menus (the clock stops on every one) ----------

  Future<void> _openMenu(Widget screen) async {
    final hadPick = _s.project?.phasePicked ?? false;
    await _hold(() => Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => screen)));
    if (!mounted) return;
    setState(() {});
    final p = _s.project;
    if (hadPick && p != null && !p.fixing && !p.phasePicked) _enqueue(_chooseLead); // their lead was let go
  }

  Future<void> _openDevelop() async {
    if (_s.project != null) {
      _showToast(tr('กำลังพัฒนาอยู่ รอให้เสร็จก่อน', 'Already developing; wait until it is done'));
      return;
    }
    if (_s.job != null) {
      _showToast(tr('กำลังทำงานซ่อมอยู่ ทำให้เสร็จก่อนค่อยพัฒนาสินค้า', 'Finish the repair job before developing a product'));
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
    await _hold(() => runProposal(context, _s, _random)); // the first phase: writing the proposal
    if (!mounted) return;
    setState(() {});
    _showToast(tr('เริ่มพัฒนา ${project.fullName}!', 'Started developing ${project.fullName}!'));
  }

  Future<void> _openRepair() async {
    if (_s.project != null || _s.job != null) {
      _showToast(_s.job != null ? tr('มีงานซ่อมค้างอยู่แล้ว', 'There is already a repair job in progress') : tr('กำลังพัฒนาสินค้าอยู่ รับงานซ่อมไม่ได้', 'A product is in development: no repair jobs now'));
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
    _showToast(tr('รับงาน ${job.title} แล้ว! ต้องเสร็จใน ${job.weeks} สัปดาห์', 'Took the job: ${job.title}! Due in ${job.weeks} weeks'));
  }

  void _showToast(String message) {
    _toastTimer?.cancel();
    setState(() => _toast = message);
    _toastTimer = Timer(const Duration(milliseconds: 2600), () {
      if (mounted) setState(() => _toast = null);
    });
  }

  // ---------- saving ----------

  /// Saves on the phone, and to the cloud when signed in. This is the only way the game is saved:
  /// quitting without saving goes back to the last save.
  Future<void> _save() async {
    await saveGame(_s);
    final cloud = CloudSave.instance;
    if (!cloud.signedIn) {
      _showToast(tr('บันทึกลงช่อง ${currentSlot + 1} แล้ว (ล็อกอินที่ เมนู → ระบบ → บัญชี เพื่อเซฟขึ้นคลาวด์)', 'Saved to slot ${currentSlot + 1} (sign in from Menu → System → Sign in to save to the cloud)'));
      return;
    }
    final error = await cloud.upload(_s, currentSlot);
    if (mounted) _showToast(error ?? tr('บันทึกลงช่อง ${currentSlot + 1} แล้ว ทั้งในเครื่องและบนคลาวด์ ☁', 'Saved to slot ${currentSlot + 1} on this phone and in the cloud ☁'));
  }

  // ---------- layout ----------

  @override
  Widget build(BuildContext context) {
    final s = _s;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: _board(s),
    );
  }

  Widget _board(GameState s) {
    return GameBoard(
      // The board can be wider (unfolded phones) or taller than 390 × 844: the office window
      // grows to fill it, the status bar and buttons stay at the bottom.
      child: Builder(builder: (context) {
        final board = boardSize(context);
        final infoY = board.height - (gameH - infoYBase); // status bar sits the same distance from the bottom
        return _boardContent(s, board, infoY);
      }),
    );
  }

  Widget _boardContent(GameState s, Size board, double infoY) {
    return Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          // The office with everyone in it
          Positioned(
            left: 0,
            top: officeY,
            child: OfficeScene(
              state: s,
              controller: _scene,
              paused: _paused,
              width: board.width,
              height: infoY - officeY,
              onOwnerTap: () => _openMenu(CompanyScreen(state: s, onMove: _move)),
            ),
          ),
          Positioned(left: 0, top: 0, right: 0, height: topBarH, child: _topBar(s)),
          // Company, fans, idea points and research floating over the sky
          Positioned(left: 8, top: topBarH + 6, child: _companyTag(s)),
          Positioned(right: 8, top: topBarH + 6, child: _skyStats(s)),
          if (_holds > 0 && !_gameOver)
            Positioned(
              left: 8,
              top: topBarH + 52,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                color: AppColors.ink,
                child: Text(tr('หยุดเวลา', 'PAUSED'), style: thai(12, color: AppColors.yellow)),
              ),
            ),

          // Status of what's going on (tap for details)
          Positioned(left: 0, top: infoY, right: 0, height: 92, child: _infoBar(s)),

          // Save · Shop · Menu
          if (_menuOpen) Positioned.fill(child: _menuOverlay()),
          Positioned(left: 0, top: infoY + 92, right: 0, bottom: 0, child: _buttons()),

          if (_toast != null)
            Positioned(
              left: 10,
              right: 10,
              top: infoY - 44,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: AppColors.brown, border: Border.all(color: AppColors.ink, width: 2)),
                  child: Text(_toast!, style: thai(14, color: AppColors.cream), textAlign: TextAlign.center),
                ),
              ),
            ),
        ],
    );
  }

  /// Date on the left, money on the right.
  Widget _topBar(GameState s) {
    final week = (s.day % daysPerMonth) ~/ 7 + 1;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFF6D5), Color(0xFFF1E3B8)],
        ),
        border: Border(bottom: BorderSide(color: AppColors.ink, width: 3)),
      ),
      child: Row(children: [
        Text(tr('ปี ${s.year}', 'Y ${s.year}'), style: pixel(18, color: AppColors.navy)),
        const SizedBox(width: 6),
        Text(tr('ด.${s.month} ส.$week', 'M${s.month} W$week'), style: thai(15, color: AppColors.navy, bold: true)),
        const SizedBox(width: 4),
        // a blinking dot shows time is running
        Container(width: 5, height: 5, color: _paused || s.day.isEven ? AppColors.creamDark : AppColors.red),
        const Spacer(),
        const PixelImage('coin', width: 14, height: 14),
        const SizedBox(width: 4),
        Text(baht(s.money), style: pixel(19, color: s.money < 0 ? AppColors.red : AppColors.navy)),
      ]),
    );
  }

  static const List<Shadow> _outline = [
    Shadow(color: AppColors.ink, offset: Offset(-1.5, 0)),
    Shadow(color: AppColors.ink, offset: Offset(1.5, 0)),
    Shadow(color: AppColors.ink, offset: Offset(0, -1.5)),
    Shadow(color: AppColors.ink, offset: Offset(0, 1.5)),
  ];

  Widget _companyTag(GameState s) => GestureDetector(
        onTap: () => _openMenu(CompanyScreen(state: s, onMove: _move)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            width: 220,
            child: FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text(s.companyName,
                style: pixel(17, color: AppColors.cream).copyWith(shadows: _outline),
                maxLines: 1, softWrap: false)),
          ),
          const SizedBox(height: 2),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            decoration: BoxDecoration(color: AppColors.yellow, border: Border.all(color: AppColors.ink, width: 2)),
            child: Text('Lv${s.rankIndex + 1} · ${ranks[s.rankIndex]}', style: pixel(11)),
          ),
        ]),
      );

  Widget _chip(String icon, String value, Color color, {VoidCallback? onTap, String? label, double? width}) {
    final chip = Container(
      width: width,
      margin: const EdgeInsets.only(bottom: 3),
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(color: const Color(0xE6FFF6D5), border: Border.all(color: AppColors.ink, width: 2)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        PixelImage(icon, width: 12, height: 12),
        const SizedBox(width: 4),
        if (width == null)
          Text(value, style: pixel(14, color: color))
        else
          Expanded(child: Text(value, style: pixel(14, color: color), textAlign: TextAlign.right)),
      ]),
    );
    if (onTap == null) return chip;
    return Semantics(button: true, label: label, child: GestureDetector(onTap: onTap, child: chip));
  }

  static const double _pointChipWidth = 66; // icon + "9999"

  Widget _skyStats(GameState s) => Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        _chip('heart', commas(s.fans), AppColors.design),
        // idea and research points: same width, at most 9999, no commas
        _chip('idea', '${min(s.ideaPoints, maxHeldPoints)}', AppColors.optic, width: _pointChipWidth,
            onTap: () => _openMenu(ShopScreen(state: s)), label: tr('ไอเดียพอยต์ ${s.ideaPoints} เปิดร้านค้า', 'Idea points ${s.ideaPoints}, open the shop')),
        _chip('hud_research', '${min(s.research, maxHeldPoints)}', AppColors.durability, width: _pointChipWidth,
            onTap: () => _openMenu(ResearchScreen(state: s)), label: tr('แต้มวิจัย ${s.research} เปิดหน้าวิจัย', 'Research points ${s.research}, open research')),
      ]);

  // ---------- status bar ----------

  Widget _infoBar(GameState s) {
    final p = s.project;
    final job = s.job;
    final Widget content;
    if (p != null && p.fixing) {
      content = _fixingInfo(s, p);
    } else if (p != null) {
      content = _projectInfo(s, p);
    } else if (job != null) {
      content = _jobInfo(s, job);
    } else {
      content = _salesInfo(s);
    }
    return Semantics(
      button: true,
      label: tr('รายละเอียด', 'Details'),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => p != null || job != null ? _showDetails() : _openMenu(SalesScreen(state: s)),
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
          decoration: const BoxDecoration(
            color: AppColors.cream,
            border: Border(
              top: BorderSide(color: AppColors.ink, width: 3),
              bottom: BorderSide(color: AppColors.ink, width: 3),
            ),
          ),
          child: content,
        ),
      ),
    );
  }

  Widget _num(String icon, String value, Color color, {double size = 16, bool max = false}) => Row(mainAxisSize: MainAxisSize.min, children: [
        PixelImage(icon, width: 18, height: 18),
        const SizedBox(width: 3),
        // "MAX" floats just above the number, so the status bar keeps its height
        Stack(clipBehavior: Clip.none, children: [
          Text(value, style: pixel(size, color: color)),
          if (max)
            Positioned(
              left: 0,
              top: -10,
              child: Container(
                color: AppColors.yellow,
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Text('MAX', style: pixel(9, color: AppColors.brown)),
              ),
            ),
        ]),
      ]);

  /// While developing: phase and %, hype, fans; points in each stat and bugs.
  Widget _projectInfo(GameState s, Project p) {
    final phase = phasesFor(p.typeId)[p.phase];
    final noLead = !p.phasePicked;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        productIcon(p.typeId, 24, filmColor: p.filmColor),
        const SizedBox(width: 6),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text(p.fullName, style: thai(14, bold: true), maxLines: 1, softWrap: false)),
            Text(noLead ? tr('ขั้น${phase.name}: แตะเพื่อเลือกคนทำ', '${phase.name}: tap to pick who does it') : tr('ขั้น${phase.name} · ${p.progress.floor()}%', '${phase.name} · ${p.progress.floor()}%'),
                style: thai(12, color: noLead ? AppColors.red : AppColors.muted, bold: noLead), maxLines: 1),
          ]),
        ),
        _num('hud_hype', '${p.hype}', AppColors.red), // fans are already in the top right
      ]),
      const SizedBox(height: 3),
      // progress strip
      Container(
        height: 6,
        color: AppColors.creamDark,
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(widthFactor: p.progress / 100, child: Container(color: AppColors.green)),
      ),
      const Spacer(),
      Row(children: [
        for (final st in productStats(p.typeId)) ...[
          _num(statIcon(p.typeId, st), '${p.points[st]}', statMaxed(s, p, st) ? AppColors.brown : statColor[st]!, max: statMaxed(s, p, st)),
          const Spacer(),
        ],
        _num('bug', '${p.defects}', p.defects == 0 ? AppColors.durability : AppColors.red),
      ]),
    ]);
  }

  Widget _fixingInfo(GameState s, Project p) {
    return Row(children: [
      productIcon(p.typeId, 32, filmColor: p.filmColor),
      const SizedBox(width: 8),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
          FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text(tr('${p.fullName} · แก้บั๊ก', '${p.fullName} · bug fixing'), style: thai(14, bold: true), maxLines: 1, softWrap: false)),
          Row(children: [
            _num('bug', '${p.defects}', p.defects == 0 ? AppColors.durability : AppColors.red),
            const SizedBox(width: 12),
            _num('idea', '+${p.fixed}', AppColors.optic),
            const SizedBox(width: 12),
            _num('hud_hype', '${p.hype}', AppColors.red),
          ]),
        ]),
      ),
      PixelButton(
        height: 50,
        color: AppColors.yellow,
        borderColor: AppColors.brown,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        onTap: () => _enqueue(_finishProject),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(tr('ออกขายเลย', 'Launch now'), style: thai(14, bold: true)),
          Text(tr('ไม่รอแก้บั๊ก', 'skip bug fixing'), style: thai(10, color: AppColors.muted)),
        ]),
      ),
    ]);
  }

  Widget _jobInfo(GameState s, RepairJob job) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          PixelImage('stat_${job.stat.name}', width: 20, height: 20),
          const SizedBox(width: 6),
          Expanded(child: FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text(tr('งานซ่อม: ${job.title}', 'Repair: ${job.title}'), style: thai(14, bold: true), maxLines: 1, softWrap: false))),
          Text(tr('เหลือ ${job.weeksLeft} สัปดาห์', '${job.weeksLeft} weeks left'), style: thai(12, color: AppColors.muted)),
        ]),
        const Spacer(),
        Row(children: [
          Expanded(
            child: Container(
              height: 18,
              decoration: BoxDecoration(color: AppColors.creamDark, border: Border.all(color: AppColors.brown, width: 2)),
              child: Stack(children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(widthFactor: job.progress, child: Container(color: statColor[job.stat]!)),
                ),
                // points done / points needed, e.g. 50/500
                Center(
                  child: Text('${min(job.done, job.work)}/${job.work}',
                      style: pixel(12, color: AppColors.ink).copyWith(shadows: const [
                        Shadow(color: AppColors.cream, offset: Offset(1, 0)),
                        Shadow(color: AppColors.cream, offset: Offset(-1, 0)),
                        Shadow(color: AppColors.cream, offset: Offset(0, 1)),
                        Shadow(color: AppColors.cream, offset: Offset(0, -1)),
                      ])),
                ),
              ]),
            ),
          ),
          const SizedBox(width: 8),
          Text(baht(job.pay), style: pixel(16, color: AppColors.durability)),
        ]),
        const Spacer(),
      ]);

  /// Nothing in development: our best seller this month, its place in the chart and its sales.
  Widget _salesInfo(GameState s) {
    final best = bestSeller(s);
    if (best == null) {
      return Row(children: [
        Expanded(
          child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(s.released.isEmpty ? tr('ยังไม่มีสินค้าวางขาย', 'Nothing on sale yet') : tr('ไม่มีสินค้าที่ขายอยู่ตอนนี้', 'Nothing on sale right now'), style: thai(15, bold: true)),
            Text(tr('กด เมนู → พัฒนาสินค้า หรือ รับงานซ่อม', 'Tap Menu → Develop a product, or take a repair job'), style: thai(13, color: AppColors.muted)),
          ]),
        ),
        PixelButton(
          height: 50,
          color: AppColors.yellow,
          borderColor: AppColors.brown,
          onTap: _openDevelop,
          child: Text(tr('พัฒนา!', 'Develop!'), style: thai(16, bold: true)),
        ),
      ]);
    }
    final type = productTypeById(best.typeId);
    final rank = salesRank(s, best);
    final bars = best.history.length > 8 ? best.history.sublist(best.history.length - 8) : best.history;
    final top = bars.fold(1, max);
    return Row(children: [
      releasedIcon(best, 28),
      const SizedBox(width: 8),
      Expanded(
        flex: 5,
        child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
          FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text(best.name, style: thai(15, bold: true), maxLines: 1, softWrap: false)),
          Text('${commas(best.unitsSold)} ${type.category == catFilm ? tr('ม้วน', 'rolls') : tr('ชิ้น', 'units')}', style: pixel(16)),
        ]),
      ),
      Container(width: 2, height: 56, color: AppColors.creamDark),
      const SizedBox(width: 8),
      Expanded(
        flex: 3,
        child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr('อันดับ', 'Rank'), style: thai(12, color: AppColors.optic)),
          Text('#$rank', style: pixel(24, color: rank <= 3 ? AppColors.red : AppColors.optic)),
        ]),
      ),
      // little sales chart, last months
      SizedBox(
        width: 54,
        height: 56,
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          for (final b in bars)
            Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 1),
                height: max(2, 54 * b / top).toDouble(),
                color: b == bars.last ? AppColors.optic : AppColors.slateLine,
              ),
            ),
        ]),
      ),
    ]);
  }

  /// The full project (or repair job) card in a popup.
  Future<void> _showDetails() => _hold(() => showDialog<void>(
        context: context,
        builder: (ctx) => Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 14),
          child: StatefulBuilder(builder: (ctx, setInner) {
            final p = _s.project;
            final job = _s.job;
            // At least 300 tall; grows when long names wrap onto more lines.
            return ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 300),
              child: IntrinsicHeight(
                child: p != null
                    ? _projectCard(_s, p, close: () => Navigator.of(ctx).pop())
                    : job != null
                        ? _jobCard(_s, job)
                        : const SizedBox(),
              ),
            );
          }),
        ),
      ));

  // ---------- menu (like Game Dev Story: a column of big buttons, sub-menus to the right) ----------

  bool _menuOpen = false;
  int? _menuGroup; // which main entry is open (shows its sub-menu)

  List<_MenuGroup> get _menuGroups => [
        _MenuGroup('ic_slr', tr('พัฒนา', 'Develop'), [
          _MenuItem('ic_slr', tr('พัฒนาสินค้าใหม่', 'New product'), _openDevelop),
          _MenuItem('stat_durability', tr('รับงานซ่อม', 'Repair jobs'), _openRepair),
        ]),
        _MenuGroup('av1', tr('พนักงาน', 'Staff'), [], action: () => _openMenu(StaffScreen(state: _s))),
        _MenuGroup('hud_shop', tr('กิจกรรม', 'Activities'), [
          _MenuItem('hud_shop', tr('ร้านค้า', 'Shop'), () => _openMenu(ShopScreen(state: _s))),
          _MenuItem('shop_tv', tr('ลงโฆษณา', 'Advertise'), () => _openMenu(ShopScreen(state: _s, tab: 2))),
          _MenuItem('deco_plant', tr('ของตกแต่ง', 'Decor'), () => _openMenu(ShopScreen(state: _s, tab: 3))),
          _MenuItem('hud_research', tr('วิจัย', 'Research'), () => _openMenu(ResearchScreen(state: _s))),
        ]),
        _MenuGroup('coin', tr('ข้อมูล', 'Info'), [
          _MenuItem('coin', tr('ยอดขาย', 'Sales'), () => _openMenu(SalesScreen(state: _s))),
          _MenuItem('ic_slr', tr('สินค้า', 'Products'), () => _openMenu(ProductsScreen(state: _s))),
          _MenuItem('heart', tr('บริษัท', 'Company'), () => _openMenu(CompanyScreen(state: _s, onMove: _move))),
        ]),
        _MenuGroup('hud_menu', tr('ระบบ', 'System'), [
          _MenuItem('hud_save', tr('บันทึกเกม', 'Save game'), () => _save()),
          _MenuItem('hud_save', CloudSave.instance.signedIn ? tr('บัญชีของคุณ', 'Your account') : tr('เข้าสู่ระบบ', 'Sign in'),
              () => _openMenu(AccountScreen(state: _s))),
          _MenuItem('logo', tr('กลับหน้าแรก', 'Title screen'), _toTitle),
          _MenuItem('hud_menu', tr('ออกจากเกม', 'Quit'), _quit),
        ]),
      ];

  void _toggleMenu() {
    setState(() {
      if (_menuOpen) {
        _closeMenu();
      } else {
        _menuOpen = true;
        _menuGroup = null;
        _holds++; // time stops while the menu is open
      }
    });
  }

  void _closeMenu() {
    if (!_menuOpen) return;
    _menuOpen = false;
    _menuGroup = null;
    _holds--;
  }

  /// "กลับ": closes the sub-menu first, then the menu.
  void _back() => setState(() {
        if (_menuGroup != null) {
          _menuGroup = null;
        } else {
          _closeMenu();
        }
      });

  Future<void> _run(Future<void> Function() action) async {
    setState(_closeMenu);
    await action();
  }

  /// Before leaving the game: save, leave without saving, or stay. Returns true to leave.
  Future<bool> _askSave(String title) async {
    final choice = await _hold(() => showDialog<_Leave>(
          context: context,
          builder: (_) => _LeaveDialog(title: title, slot: currentSlot),
        ));
    if (choice == null || choice == _Leave.stay || !mounted) return false;
    if (choice == _Leave.save) await _save();
    return mounted;
  }

  Future<void> _toTitle() async {
    if (!await _askSave(tr('กลับหน้าแรก', 'Title screen')) || !mounted) return;
    _timer?.cancel();
    Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const TitleScreen()), (_) => false);
  }

  Future<void> _quit() async {
    if (!await _askSave(tr('ออกจากเกม', 'Quit'))) return;
    _timer?.cancel();
    await SystemNavigator.pop();
  }

  /// The phone's back button: closes the menu first, otherwise asks before quitting.
  void _onBack() {
    if (_menuOpen) {
      _back();
    } else {
      _quit();
    }
  }

  Widget _menuButton(String icon, String label, VoidCallback onTap, {bool selected = false, double height = 52}) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            height: height,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: selected
                    ? const [Color(0xFFFFD97A), AppColors.yellow]
                    : const [AppColors.cream, AppColors.creamDark],
              ),
              border: Border.all(color: selected ? AppColors.brown : AppColors.ink, width: 2),
            ),
            child: Row(children: [
              PixelImage(icon, width: 24, height: 24),
              const SizedBox(width: 8),
              Expanded(
                child: Text(label,
                    style: thai(17, color: AppColors.brown, bold: selected), textAlign: TextAlign.center, maxLines: 1),
              ),
            ]),
          ),
        ),
      );

  Widget _menuPanel({required double width, required List<Widget> children}) => Container(
        width: width,
        padding: const EdgeInsets.fromLTRB(6, 6, 6, 0),
        decoration: BoxDecoration(
          color: AppColors.slate,
          border: Border.all(color: AppColors.ink, width: 3),
          boxShadow: const [BoxShadow(color: Color(0x88000000), offset: Offset(3, 3))],
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: children),
      );

  /// The open menu: main column on the left, the chosen group's items next to it.
  Widget _menuOverlay() {
    final groups = _menuGroups;
    final g = _menuGroup;
    return Stack(children: [
      // tap outside closes it
      Positioned.fill(child: GestureDetector(onTap: () => setState(_closeMenu), child: const ColoredBox(color: Color(0x33000000)))),
      Positioned(
        left: 12,
        top: officeY + 130,
        child: _menuPanel(width: 180, children: [
          for (var k = 0; k < groups.length; k++)
            _menuButton(groups[k].icon, groups[k].label, () {
              final action = groups[k].action;
              if (action != null) {
                _run(action);
              } else {
                setState(() => _menuGroup = k);
              }
            }, selected: g == k || (g == null && k == 0)),
        ]),
      ),
      if (g != null)
        Positioned(
          left: 196,
          top: officeY + 130 + g * 58.0,
          child: _menuPanel(width: 182, children: [
            for (final item in groups[g].items) _menuButton(item.icon, item.label, () => _run(item.action), height: 48),
          ]),
        ),
    ]);
  }

  Widget _buttons() {
    Widget big(String icon, String label, VoidCallback? onTap, {bool main = false}) => SizedBox(
          width: 150,
          child: PixelButton(
            height: 58,
            color: onTap == null ? AppColors.slate : (main ? AppColors.yellow : AppColors.cream),
            borderColor: AppColors.ink,
            padding: EdgeInsets.zero,
            onTap: onTap,
            child: onTap == null
                ? const SizedBox()
                : Row(mainAxisSize: MainAxisSize.min, children: [
                    PixelImage(icon, width: 20, height: 20),
                    const SizedBox(width: 6),
                    Text(label, style: thai(18, bold: true)),
                  ]),
          ),
        );
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.slate, AppColors.navy],
        ),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _menuOpen ? big('hud_menu', tr('กลับ', 'Back'), _back) : big('hud_menu', tr('เมนู', 'Menu'), _toggleMenu, main: true),
        const Spacer(),
        big('hud_save', tr('บันทึก', 'Save'), _menuOpen ? null : () => _save()),
      ]),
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
          Text(tr('งานซ่อม · เหลือ ${job.daysLeft} วัน', 'Repair job · ${job.daysLeft} days left'), style: thai(13, color: AppColors.muted)),
          FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text(job.title, style: thai(18, bold: true), maxLines: 1, softWrap: false)),
          Text(tr('ลูกค้า: ${job.client}', 'Client: ${job.client}'), style: thai(14, color: AppColors.muted)),
          const SizedBox(height: 10),
          Row(children: [
            Text(tr('ทักษะ${statLabel[job.stat]}', 'Skill: ${statLabel[job.stat]}'), style: thai(14, color: statColor[job.stat]!, bold: true)),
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
          Text(late ? tr('ท่าทางจะไม่ทันกำหนด!', 'Looks like it will be late!') : tr('น่าจะทันกำหนด', 'Should be on time'),
              style: thai(13, color: late ? AppColors.red : AppColors.durability, bold: true)),
          const Spacer(),
          Row(children: [
            Text(tr('ค่าจ้างเมื่อเสร็จ', 'Pay when done'), style: thai(15)),
            const Spacer(),
            Text(baht(job.pay), style: pixel(20, color: AppColors.durability)),
          ]),
          Text(tr('ไม่ทันกำหนดได้แค่ส่วนหนึ่ง (${(repairLatePay * 100).round()}% × งานที่ทำไป)', 'Late pays only part (${(repairLatePay * 100).round()}% × work done)'),
              style: thai(12, color: AppColors.muted)),
        ],
      ),
    );
  }

  Widget _fixingCard(GameState s, Project p, {VoidCallback? close}) {
    final total = p.fixed + p.defects;
    final penalty = p.defects * bugPenalty;
    return PixelPanel(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            productIcon(p.typeId, 32, filmColor: p.filmColor),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tr('ครบทุกขั้นแล้ว · ทุกคนช่วยกันแก้บั๊ก', 'All phases done · everyone is fixing bugs'), style: thai(13, color: AppColors.muted)),
                FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text(p.fullName, style: thai(16, bold: true), maxLines: 1, softWrap: false)),
              ]),
            ),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Text(tr('บั๊กที่เหลือ', 'Bugs left'), style: thai(16)),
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
          Text(tr('แก้ไปแล้ว ${p.fixed} · ได้ไอเดียพอยต์ +${p.fixed} (รวม ${s.ideaPoints})', 'Fixed ${p.fixed} · idea points +${p.fixed} (total ${s.ideaPoints})'),
              style: thai(14, color: AppColors.optic, bold: true)),
          Text(tr('ไอเดียพอยต์ใช้ซื้อไอเท็มให้พนักงานได้ที่หน้าพนักงาน', 'Spend idea points on items for staff in the shop'), style: thai(12, color: AppColors.muted)),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            child: PixelButton(
              height: 50,
              color: AppColors.creamDark,
              borderColor: AppColors.brown,
              onTap: () {
                close?.call();
                _enqueue(_finishProject);
              },
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(tr('ออกขายเลย ไม่รอแก้บั๊ก', 'Launch now, skip bug fixing'), style: thai(15, bold: true)),
                Text(tr('บั๊กที่เหลือทำให้คะแนนรีวิวลดราว ${penalty.toStringAsFixed(1)} ต่อคน', 'Bugs left cost about ${penalty.toStringAsFixed(1)} per reviewer'),
                    style: thai(11, color: AppColors.red)),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _projectCard(GameState s, Project p, {VoidCallback? close}) {
    if (p.fixing) return _fixingCard(s, p, close: close);
    final steps = phasesFor(p.typeId);
    final type = productTypeById(p.typeId);
    final lead = p.lead;
    final leader = lead == null ? null : s.workers[lead];
    final monthsLeft = ((100 - p.progress) / type.progressPerDay / daysPerMonth).ceil();

    Widget stat(Stat st) => Expanded(
          child: Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Row(children: [
              Text(statName(p.typeId, st), style: thai(14)),
              const Spacer(),
              if (statMaxed(s, p, st))
                Container(
                  margin: const EdgeInsets.only(right: 4),
                  color: AppColors.yellow,
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Text('MAX', style: pixel(11, color: AppColors.brown)),
                ),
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
              productIcon(p.typeId, 32, filmColor: p.filmColor),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.sequelOf == null ? tr('กำลังพัฒนา · เหลือราว $monthsLeft เดือน', 'In development · about $monthsLeft months left') : tr('ภาคต่อ · เหลือราว $monthsLeft เดือน', 'Sequel · about $monthsLeft months left'),
                        style: thai(13, color: AppColors.muted)),
                    Text(p.fullName, style: thai(16, bold: true)),
                    Text('${type.name} × ${L(p.theme)}', style: thai(14, bold: true)),
                    if (p.specs.isNotEmpty) SpecLine(specLabels(p.typeId, p.specs), style: thai(12, color: AppColors.muted)),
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
              for (var i = 0; i < steps.length; i++)
                Expanded(
                  child: Container(
                    height: 26,
                    margin: EdgeInsets.only(right: i < steps.length - 1 ? 4 : 0),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: i < p.phase
                          ? AppColors.green
                          : i == p.phase
                              ? AppColors.yellow
                              : AppColors.creamDark,
                      border: Border.all(color: AppColors.brown, width: i == p.phase ? 2 : 1),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(steps[i].short, style: thai(12, bold: i == p.phase), maxLines: 1),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Row(children: [
            Expanded(
              child: Text(
                leader != null
                    ? '${tr('หัวหน้า', 'Lead')}: ${hasAptitude(leader, steps[p.phase]) ? '★ ' : ''}${leader.name}'
                        '${p.boostWorker == lead ? ' 🔥' : ''}${leader.present ? '' : tr(' (พักอยู่ รอกลับมา)', ' (resting, back soon)')}'
                    : p.phasePicked
                        ? tr('ขั้นนี้ทำโดย ${_outsiderName(p.phaseBy[p.phase]) ?? 'คนนอก'} (จ้างคนนอก)', 'Done by ${_outsiderName(p.phaseBy[p.phase]) ?? 'an outsider'} (hired)')
                        : tr('ขั้น${steps[p.phase].name}: ยังไม่ได้เลือกคนทำ', '${steps[p.phase].name}: nobody picked yet'),
                style: thai(13, color: p.phasePicked ? AppColors.muted : AppColors.red, bold: !p.phasePicked),
              ),
            ),
            // Once picked, a phase lead stays until the phase ends; the button is only for an empty slot.
            if (!p.phasePicked)
              PixelButton(
                height: 30,
                color: AppColors.yellow,
                borderColor: AppColors.brown,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                onTap: () {
                  close?.call();
                  _enqueue(_chooseLead);
                },
                child: Text(tr('เลือก', 'Pick'), style: thai(13, bold: true)),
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
          if (p.typeId == 'film')
            Row(children: [stat(Stat.optic), stat(Stat.design)])
          else ...[
            Row(children: [stat(Stat.optic), stat(Stat.usability)]),
            const SizedBox(height: 2),
            Row(children: [stat(Stat.design), stat(Stat.durability)]),
          ],
          const SizedBox(height: 4),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Padding(padding: EdgeInsets.only(top: 3), child: PixelImage('hud_hype', width: 14, height: 14)),
            const SizedBox(width: 4),
            Expanded(
              child: Text(tr('กระแส ${p.hype} (ยอดขายเดือนแรก x${hypeDemand(p.hype).toStringAsFixed(2)})', 'Hype ${p.hype} (first-month sales x${hypeDemand(p.hype).toStringAsFixed(2)})'),
                  style: thai(13, color: AppColors.red)),
            ),
          ]),
          const Spacer(),
          Row(children: [
            Text(tr('บั๊ก (แก้หลังครบทุกขั้น)', 'Bugs (fixed after the last phase)'), style: thai(14)),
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

}

class _MenuItem {
  const _MenuItem(this.icon, this.label, this.action);
  final String icon;
  final String label;
  final Future<void> Function() action;
}

class _MenuGroup {
  const _MenuGroup(this.icon, this.label, this.items, {this.action});
  final String icon;
  final String label;
  final List<_MenuItem> items;
  final Future<void> Function()? action; // opens a screen straight away (no sub-menu)
}

enum _Leave { save, discard, stay }

/// "Save before leaving?": save and leave, leave without saving, or stay.
class _LeaveDialog extends StatelessWidget {
  const _LeaveDialog({required this.title, required this.slot});
  final String title;
  final int slot;

  @override
  Widget build(BuildContext context) {
    Widget button(String label, _Leave value, Color color, {bool bold = false}) => Padding(
          padding: const EdgeInsets.only(top: 8),
          child: SizedBox(
            width: double.infinity,
            child: PixelButton(
              height: 50,
              color: color,
              borderColor: AppColors.brown,
              onTap: () => Navigator.of(context).pop(value),
              child: Text(label, style: thai(17, bold: bold)),
            ),
          ),
        );
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(24),
      child: PixelPanel(
        padding: const EdgeInsets.all(18),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('$title?', style: thai(19, color: AppColors.red, bold: true), textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text(tr('บันทึกเกมลงช่อง ${slot + 1} ก่อนไหม?\nถ้าไม่บันทึก ความคืบหน้าหลังการบันทึกครั้งล่าสุดจะหายไป', 'Save to slot ${slot + 1} first?\nIf you don\'t, progress since your last save is lost'),
              style: thai(15), textAlign: TextAlign.center),
          const SizedBox(height: 6),
          button(tr('บันทึกแล้ว$title', 'Save first'), _Leave.save, AppColors.yellow, bold: true),
          button(tr('$titleโดยไม่บันทึก', 'Don\'t save'), _Leave.discard, AppColors.creamDark),
          button(tr('ยกเลิก (เล่นต่อ)', 'Cancel (keep playing)'), _Leave.stay, AppColors.cream),
        ]),
      ),
    );
  }
}

/// An outsider's name as stored (in whichever language was on at the time), in today's language.
String? _outsiderName(String? stored) {
  switch (stored) {
    case 'นักเขียนฟรีแลนซ์':
    case 'Freelance Writer':
      return tr('นักเขียนฟรีแลนซ์', 'Freelance Writer');
    case 'ที่ปรึกษาชื่อดัง':
    case 'Star Consultant':
      return tr('ที่ปรึกษาชื่อดัง', 'Star Consultant');
  }
  return stored;
}

/// What a worn-out worker says on the way home (one picked at random).
const List<(String, String)> goHomeLines = [
  ('หมดแรง กลับบ้านก่อน', 'Worn out, going home'),
  ('แบตหมด ขอไปชาร์จก่อน', 'Battery empty, off to recharge'),
  ('ขอไปนอนสักตื่นนะ', 'I need a long nap'),
  ('ตาจะปิดแล้ว ไปก่อนนะ', "Can't keep my eyes open, bye"),
  ('พรุ่งนี้มาลุยต่อ!', "I'll be back tomorrow!"),
  ('หัวตื้อแล้ว ขอพักหน่อย', 'My brain is fried, need a rest'),
  ('ไปหาของอร่อยกินก่อน', 'Off to find some good food'),
  ('ขอไปพักผ่อนแป๊บ', 'Taking a little break'),
  ('ไม่ไหวแล้ว ขอกลับบ้าน', "Can't go on, heading home"),
  ('ฝันถึงเลนส์แน่คืนนี้', "I'll dream of lenses tonight"),
];
