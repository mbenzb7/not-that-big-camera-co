import 'dart:math';

import 'catalog.dart';
import 'game_state.dart';
import 'lang.dart';
import 'specs.dart';

// Pure Dart game rules. The office screen calls simulateDay() on every tick and turns the
// returned events into animations and dialogs. Keeping the rules here lets them be tested and
// simulated without Flutter (see tools/sim_check.dart).

// ---------------------------------------------------------------------------
// Balance numbers: placeholders, tune freely.

const double leadAptitudeMult = 1.6; // working in their speciality (the phase push, and a boost)
const double leadMult = 1.0; // outside their speciality
const int dailyPoints = 1; // everyday work adds this to one stat…
const double dailyPointChance = 0.125; // …on about one day in 8 for an average worker (more often for skilled ones)

/// How often (chance a day) someone with this skill shows progress: skilled people more often, so
/// everyone's numbers pop up at their own pace instead of all together.
double skillChance(int stat) => (0.05 + stat * 0.012).clamp(0.05, 0.6).toDouble();
const double pointScale = 1 / 8; // product points are on a 0-999 scale per stat (maxStatPoints)
const double maxExpectedPerStat = 700; // what reviewers expect never passes this (so 999 is always great)
const double autofocusMult = 1.15;
const double leadEnergyDrain = 2.0; // energy % per working day (lasts ~50 days ≈ 1.8 months)
const double helperEnergyDrain = 1.25; // lasts ~80 days ≈ 2.9 months
const int restDays = 35; // days at home after running out of energy (35 days = 10 seconds)
const double challengeChancePerDay = 1 / 84; // about once every 3 months of development
const double expectedPointsPerDay = 15; // what reviewers expect in 1960
const double expectedGrowthPerYear = 0.04; // they expect more every year
const double bugsPerMonth = 1.6; // bugs that creep in per month of development (≈29 for a camera)
const double bugPenalty = 0.1; // review points lost per bug left in at release
const double boostChancePerDay = 1 / 150; // a phase lead catches fire (once per project at most)
const double boostPointsMult = 1.5;
const double boostEnergyMult = 2.0;
const int challengeMinPoints = 10, challengeMaxPoints = 40;
const int challengeMinBugs = 10, challengeMaxBugs = 80;
const double staminaPerLevel = 0.15; // each pillow makes energy last 15% longer
const double launchDemandPerScore3 = 0.0055; // first-month units ≈ score³ × this × fan boost (so so-so products barely sell; lowered with devTimeScale since products come out more often)
const int minMonthlyUnits = 30; // below this a product is taken off the market
const int maxMonthsOnSale = 24; // cameras, lenses and accessories: 2 years at most
const int filmMonthsOnSale = 36; // film rolls: exactly 3 years (their demand never drops below the floor)

/// How many months [r] stays on the market at most.
int monthsOnSaleFor(Released r) => r.evergreen ? filmMonthsOnSale : maxMonthsOnSale;
const double sequelScoreBonus = 1.0;
const double sequelDemandBonus = 1.3;
/// Idea points and research points can't pile up past this (they fit the HUD chips).
const int maxHeldPoints = 9999;

const int awardFans = 1500; // fans for 1st place in 1960 (2nd and 3rd get a share, see below)
const List<double> awardPlaceFans = [1.0, 0.35, 0.15];
const double statAwardFans = 0.6; // stat awards (design, durability …) are smaller than Camera of the Year
const List<double> awardPlaceDemand = [1.5, 1.2, 1.1]; // sales boost by place
const int repairOffers = 3; // jobs on the board each month
// Repair job tiers (easy, fair, hard): spare time the job leaves (our weekly points × weeks ÷ work)
// and how much more it pays.
const List<(double, double)> repairTierRatio = [(1.5, 1.9), (1.15, 1.35), (0.9, 1.05)];
const List<double> repairTierPay = [0.6, 0.85, 1.6];
const double repairPayGrowthPerYear = 0.03;
const double repairLatePay = 0.3; // share of the pay (times progress) when the deadline is missed
const int repairFans = 20; // happy customers tell their friends
const double boostMinEnergy = 50; // only a lead with more energy than this can catch fire
const double trainEnergy = 30; // energy a training course uses up
const double hypeDemandPer100 = 0.5; // every 100 hype = +50% first-month sales
const int boostHype = 5, challengeHype = 10, showcaseHype = 15;
const double plantBugs = 0.9, vendingDrain = 0.9, sofaRest = 0.8, studioPoints = 1.05;

/// Sum of [Decor.value] over the owned decorations with this [Decor.effect] (the pricier ones).
double decorBonus(GameState s, String effect) {
  var sum = 0.0;
  for (final d in decorations) {
    if (d.effect == effect && s.decor.contains(d.id)) sum += d.value;
  }
  return sum;
}

/// Points multiplier from the studio corner and the other point decorations.
double decorPoints(GameState s) => (s.decor.contains('studio') ? studioPoints : 1.0) * (1 + decorBonus(s, 'points'));

// ---------------------------------------------------------------------------
// One day

class PointGain {
  const PointGain(this.worker, this.stat, this.amount);
  final int worker;
  final Stat stat;
  final int amount;
}

/// Everything that happened on one day, for the screen to show.
class DayEvents {
  final List<PointGain> gains = [];
  final List<int> wentHome = []; // ran out of energy
  final List<int> cameBack = []; // back from rest or an event
  int? defectBy; // staff index that let a bug in
  final List<(int, int)> fixes = []; // (staff index, bugs fixed) during the bug-fixing stage
  bool fixingStarted = false; // the four phases just finished and there are bugs to fix
  int? boostStart; // staff index whose boost started today
  int? officeOffer; // a bigger office can be moved into (index into offices)
  int? newPhase; // phase just entered
  bool stalled = false; // a project is running but nobody is in the office
  bool projectDone = false;
  RepairResult? jobDone; // a repair job finished (or ran out of time) today
  int? challenger; // staff index who wants to ask the CEO for a challenge
  String? researchDone; // research item finished today
  MonthReport? month; // set on the last day of a month
  bool expo = false; // PhotoExpo starts today
  int? awardsYear; // Camera of the Year for this (just finished) year
  String? news; // era news for the year that just started
}

DayEvents simulateDay(GameState s, Random r) {
  final e = DayEvents();
  s.day += 1;

  for (var i = 0; i < s.workers.length; i++) {
    final w = s.workers[i];
    if (w.present) continue;
    w.awayDays -= 1;
    if (w.awayDays <= 0) {
      w.awayDays = 0;
      w.energy = 100;
      e.cameBack.add(i);
    }
  }

  final p = s.project;
  if (p != null) _work(s, p, r, e);
  final job = s.job;
  if (job != null) _workJob(s, job, r, e);

  final researching = s.researching;
  if (researching != null) {
    s.researchDaysLeft -= 1;
    if (s.researchDaysLeft <= 0) {
      s.unlocked.add(researching);
      s.researching = null;
      s.researchDaysLeft = 0;
      e.researchDone = researching;
    }
  }

  if (s.day % daysPerMonth == 0) {
    e.month = endMonth(s, r);
    final next = s.officeLevel + 1;
    if (next < offices.length && s.officeOffered < next && s.money >= offices[next].unlockMoney) {
      s.officeOffered = next;
      e.officeOffer = next;
    }
  }
  if (s.day % daysPerYear == 0) {
    e.awardsYear = s.year - 1;
    e.news = eraNews[s.year] == null ? null : L(eraNews[s.year]!);
  }
  if (s.day % daysPerYear == (expoMonth - 1) * daysPerMonth) e.expo = true;
  return e;
}

/// Works today: in the office, has energy, and sitting at their own desk (not walking).
bool _canWork(GameState s, int i) {
  final w = s.workers[i];
  return w.present && w.energy > 0 && !s.notAtDesk.contains(i);
}

bool _anyoneIn(GameState s) => s.workers.any((w) => w.present);

/// Days at home after running out of energy (the sofa corner shortens it).
int restDaysFor(GameState s) =>
    (restDays * (s.decor.contains('sofa') ? sofaRest : 1.0) * (1 - decorBonus(s, 'rest'))).round();

/// Sends a worker home to rest.
void _sendHome(GameState s, Worker w) {
  w.energy = 0;
  w.awayDays = restDaysFor(s);
}

/// Uses up energy (pillows make it last longer); sends the worker home when it runs out.
void _drain(GameState s, int i, double amount, Random r, DayEvents e) {
  final w = s.workers[i];
  final vending = (s.decor.contains('vending') ? vendingDrain : 1.0) * (1 - decorBonus(s, 'drain'));
  w.energy -= amount * vending * (0.75 + r.nextDouble() * 0.5) / (1 + w.stamina * staminaPerLevel);
  if (w.energy <= 0) {
    _sendHome(s, w);
    e.wentHome.add(i);
  }
}

void _work(GameState s, Project p, Random r, DayEvents e) {
  if (p.fixing) {
    _fixBugs(s, p, r, e);
    return;
  }
  final type = productTypeById(p.typeId);
  final phase = phasesFor(p.typeId)[p.phase];
  final lead = p.lead;
  final working = <int>[];

  for (var i = 0; i < s.workers.length; i++) {
    final w = s.workers[i];
    if (!_canWork(s, i)) continue;
    working.add(i);
    final isLead = i == lead;
    final boosted = isLead && p.boostWorker == i;
    final a = phase.stats[0], b = phase.stats[1];
    final wa = max(1, w.stats[a]!), wb = max(1, w.stats[b]!);
    final stat = r.nextInt(wa + wb) < wa ? a : b;
    // Everyday work adds just a point now and then (more often the better they are at the phase's
    // stats); the big gains come from the phase push and a boost.
    var amount = 0;
    if (r.nextDouble() < skillChance((wa + wb) ~/ 2)) {
      // on the shared points scale: film and accessories +3, lenses +1 three times in four …
      final raw = dailyPoints * type.pointFactor;
      amount = raw.floor() + (r.nextDouble() < raw - raw.floor() ? 1 : 0);
    }
    if (boosted) {
      var mult = (hasAptitude(w, phase) ? leadAptitudeMult : leadMult) * boostPointsMult;
      if (hasAutofocusBonus(s, type)) mult *= autofocusMult;
      mult *= decorPoints(s);
      mult *= specStatMult(p.typeId, p.specs, stat);
      amount = max(1, (w.stats[stat]! * mult * pointScale * type.pointFactor * (0.8 + r.nextDouble() * 0.4)).round());
    }
    if (amount > 0) {
      // They did the work even when the stat barely moves any more (near the cap): still show it.
      final added = addPoints(p, stat, amount, expected: expectedPerStat(s, p), r: r);
      e.gains.add(PointGain(i, stat, added));
    }
    _drain(s, i, (isLead ? leadEnergyDrain : helperEnergyDrain) * (boosted ? boostEnergyMult : 1), r, e);
    if (boosted && !w.present) p.boostWorker = null; // burnt out: the boost is over
  }

  if (working.isEmpty) {
    e.stalled = !_anyoneIn(s); // nobody here (or everyone still walking): the project waits
    return;
  }

  final bugChance = bugsPerMonth / daysPerMonth * specBugs(p.typeId, p.specs) * (s.decor.contains('plant') ? plantBugs : 1) * (1 - decorBonus(s, 'bugs'));
  if (r.nextDouble() < bugChance) {
    p.defects += 1;
    e.defectBy = working[r.nextInt(working.length)];
  }

  final before = p.phase;
  p.progress = min(100, p.progress + type.progressPerDay);
  if (p.progress >= 100) {
    p.boostWorker = null;
    if (p.defects == 0) {
      e.projectDone = true;
    } else {
      e.fixingStarted = true;
    }
  } else if (p.phase != before) {
    p.boostWorker = null;
    e.newPhase = p.phase;
  } else if (!p.boostUsed &&
      lead != null &&
      working.contains(lead) &&
      s.workers[lead].energy > boostMinEnergy && // only someone with energy to spare catches fire
      r.nextDouble() < boostChancePerDay * (1 + decorBonus(s, 'boost'))) {
    p.boostUsed = true;
    p.boostWorker = lead;
    p.hype = min(maxHype, p.hype + boostHype);
    e.boostStart = lead;
  } else if (!p.challengeUsed && r.nextDouble() < challengeChancePerDay) {
    final eager = working.where((i) => s.workers[i].energy > 20).toList();
    if (eager.isNotEmpty) e.challenger = eager[r.nextInt(eager.length)];
  }
}

/// After the four phases everyone in the office fixes bugs; each fixed bug becomes an idea point.
void _fixBugs(GameState s, Project p, Random r, DayEvents e) {
  var anyone = false;
  for (var i = 0; i < s.workers.length && p.defects > 0; i++) {
    final w = s.workers[i];
    if (!_canWork(s, i)) continue;
    anyone = true;
    final n = min(p.defects, (fixRate(w, r) * (1 + decorBonus(s, 'fix'))).round());
    p.defects -= n;
    p.fixed += n;
    s.ideaPoints = min(maxHeldPoints, s.ideaPoints + n);
    e.fixes.add((i, n));
    _drain(s, i, helperEnergyDrain, r, e);
  }
  if (!anyone) e.stalled = !_anyoneIn(s);
  if (p.defects <= 0) e.projectDone = true;
}

/// Bugs one worker fixes in a day: durable, experienced people fix more.
int fixRate(Worker w, Random r) => max(1, 1 + w.stats[Stat.durability]! ~/ 4 + w.level ~/ 3 + r.nextInt(2) - (r.nextInt(3) == 0 ? 1 : 0));

// ---------------------------------------------------------------------------
// Repair jobs

class RepairResult {
  const RepairResult(this.job, this.paid, this.onTime);
  final RepairJob job;
  final int paid;
  final bool onTime;
}

/// This month's job board: the same offers until the month changes (or the staff change).
/// One easy, one fair and one hard job: the work is sized from what our staff can do in the time.
List<RepairJob> repairOffersFor(GameState s) {
  final monthIndex = s.day ~/ daysPerMonth;
  final r = Random(monthIndex * 7919 + 17);
  final years = s.year - startYear;
  final pool = repairTemplates.where((t) => t.fromYear <= s.year).toList()..shuffle(r);
  final tiers = [for (var i = 0; i < repairOffers; i++) i % 3]..shuffle(r);
  return [
    for (var k = 0; k < repairOffers && k < pool.length; k++)
      () {
        final t = pool[k];
        final tier = tiers[k];
        final (lo, hi) = repairTierRatio[tier];
        final ratio = lo + r.nextDouble() * (hi - lo); // how much spare time the job leaves
        final work = max(20, (repairRate(s, t.stat) * t.weeks / ratio).round());
        final size = 0.9 + r.nextDouble() * 0.2;
        return RepairJob(
          title: t.title,
          client: t.client,
          stat: t.stat,
          work: work,
          weeks: t.weeks,
          pay: (t.pay * size * repairTierPay[tier] * (1 + years * repairPayGrowthPerYear) * (1 + decorBonus(s, 'repair')) / 1000).round() * 1000,
        );
      }(),
  ];
}

/// Rough points per week the staff put into a job (everyone in the office, nearly every week).
double repairRate(GameState s, Stat stat) => s.workers.fold(0.0, (sum, w) => sum + w.stats[stat]!) * 0.95;

/// 0 easy, 1 fair, 2 hard (may well miss the deadline).
int repairDifficulty(GameState s, RepairJob job) {
  final ratio = repairRate(s, job.stat) * job.weeks / job.work;
  if (ratio >= 1.4) return 0;
  if (ratio >= 1.1) return 1;
  return 2;
}

List<String> get repairDifficultyLabel => isThai ? const ['ง่าย', 'พอไหว', 'ยาก'] : const ['Easy', 'Fair', 'Hard'];

/// Takes a job from the board. Returns an error message instead when it can't start.
String? startJob(GameState s, RepairJob job) {
  if (s.project != null) return tr('กำลังพัฒนาสินค้าอยู่ รับงานซ่อมไม่ได้', 'A product is in development: no repair jobs now');
  if (s.job != null) return tr('มีงานซ่อมค้างอยู่แล้ว', 'There is already a repair job in progress');
  s.job = job;
  return null;
}

void _workJob(GameState s, RepairJob job, Random r, DayEvents e) {
  job.daysLeft -= 1;
  _jobDay(s, job, r, e);

  if (job.done >= job.work) {
    s.money += job.pay;
    s.fans += repairFans;
    s.jobsDone += 1;
    s.job = null;
    e.jobDone = RepairResult(job, job.pay, true);
  } else if (job.daysLeft <= 0) {
    final paid = (job.pay * repairLatePay * job.progress / 1000).round() * 1000;
    s.money += paid;
    s.job = null;
    e.jobDone = RepairResult(job, paid, false);
  }
}

/// One day at the repair bench. Each worker puts in about their skill a week, but in their own
/// rhythm: skilled people finish a piece more often ([skillChance]), so their numbers don't all
/// pop up at once.
void _jobDay(GameState s, RepairJob job, Random r, DayEvents e) {
  var anyone = false;
  for (var i = 0; i < s.workers.length; i++) {
    final w = s.workers[i];
    if (!_canWork(s, i)) continue;
    anyone = true;
    final skill = w.stats[job.stat]!;
    final chance = skillChance(skill);
    if (r.nextDouble() < chance) {
      final amount = (skill / 7 / chance * (0.8 + r.nextDouble() * 0.4)).round();
      if (amount > 0) {
        job.done += amount;
        e.gains.add(PointGain(i, job.stat, amount));
      }
    }
    w.energy -= helperEnergyDrain / 7 * (s.decor.contains('vending') ? vendingDrain : 1.0) * (1 - decorBonus(s, 'drain')) * (0.75 + r.nextDouble() * 0.5);
    if (w.energy <= 0) {
      _sendHome(s, w);
      e.wentHome.add(i);
    }
  }
  if (!anyone) e.stalled = !_anyoneIn(s);
}

// ---------------------------------------------------------------------------
// Starting a product and choosing leads

/// The model name to use so the product's full name is unique: "SR-1", then "SR-1 #2", "SR-1 #3"…
String uniqueModelName(GameState s, String brand, String model) {
  final taken = {for (final r in s.released) r.name.toLowerCase(), if (s.project != null) s.project!.fullName.toLowerCase()};
  if (!taken.contains('$brand $model'.toLowerCase())) return model;
  var n = 2;
  while (taken.contains('$brand $model #$n'.toLowerCase())) {
    n++;
  }
  return '$model #$n';
}

/// Box colours for a new film roll: random, never the same as the films we already made
/// (once every colour has been used, only the last film's colours are avoided).
int newFilmColor(GameState s, [Random? rnd]) {
  final r = rnd ?? Random();
  final used = [for (final x in s.released) if (x.typeId == 'film' && x.filmColor >= 0) x.filmColor];
  final cur = s.project;
  if (cur != null && cur.typeId == 'film' && cur.filmColor >= 0) used.add(cur.filmColor);
  var free = [for (var i = 0; i < filmColorCount; i++) if (!used.contains(i)) i];
  if (free.isEmpty) free = [for (var i = 0; i < filmColorCount; i++) if (used.isEmpty || i != used.last) i];
  return free[r.nextInt(free.length)];
}

/// Pays for the product and starts it. Returns an error message instead when it can't start.
String? startProject(GameState s, Project p) {
  if (s.project != null) return tr('กำลังพัฒนาสินค้าอื่นอยู่', 'Another product is in development');
  if (s.job != null) return tr('มีงานซ่อมค้างอยู่ ทำให้เสร็จก่อน', 'Finish the repair job first');
  final cost = projectCost(p.typeId, p.specs, year: s.year);
  if (s.money < cost) return tr('เงินทุนไม่พอ (ต้องใช้ ${baht(cost)})', 'Not enough money (need ${baht(cost)})');
  s.money -= cost;
  s.project = p;
  if (p.typeId == 'film' && p.filmColor < 0) p.filmColor = newFilmColor(s); // a new box every time
  if (s.decor.contains('showcase')) p.hype = min(maxHype, p.hype + showcaseHype);
  p.hype = min(maxHype, p.hype + decorBonus(s, 'hype').round());
  if (!s.brands.any((b) => b.name == p.brand)) s.brands.add(Brand(p.brand, 0));
  final seq = p.sequelOf;
  if (seq != null) {
    for (final r in s.released) {
      if (r.name == seq) r.sequelMade = true;
    }
  }
  return null;
}

/// Who can lead the current phase, best first: everyone who hasn't led an earlier phase of this
/// product (if that leaves nobody, everyone). A lead who is at home takes over when they're back.
List<int> leadCandidates(GameState s) {
  final p = s.project;
  if (p == null) return const [];
  final phase = phasesFor(p.typeId)[p.phase];
  final used = {for (var k = 0; k < p.phase; k++) p.phaseLeads[k]};
  // Anyone who hasn't led an earlier phase, even if resting (work waits for them).
  var list = [for (var i = 0; i < s.workers.length; i++) if (!used.contains(i)) i];
  if (list.isEmpty) list = [for (var i = 0; i < s.workers.length; i++) i]; // everyone has led: start over
  list.sort((a, b) => phasePower(s.workers[b], phase).compareTo(phasePower(s.workers[a], phase)));
  return list;
}

// ---------------------------------------------------------------------------
// Challenges: a staff member asks the CEO to try something bold

class ChallengeOffer {
  const ChallengeOffer(this.worker, this.stat, this.chance);
  final int worker;
  final Stat stat;
  final int chance; // % to succeed
}

class ChallengeResult {
  const ChallengeResult(this.success, this.change);
  final bool success;
  final int change; // points gained, or defects added
}

ChallengeOffer challengeFor(GameState s, int worker) {
  final w = s.workers[worker];
  final p = s.project;
  final allowed = productStats(p?.typeId ?? '');
  // Film is only judged on tone and character: other specialists try their luck on character.
  final stat = allowed.contains(w.job.main) ? w.job.main : allowed.last;
  final chance = (20 + w.stats[stat]! * 3 + w.level * 3).clamp(10, 90).toInt() + decorBonus(s, 'challenge').round();
  return ChallengeOffer(worker, stat, chance);
}

/// Adds [n] points to [st], up to [maxStatPoints] (nothing once bug fixing has started). Returns how many were really added.
/// With [expected] (what reviewers expect in a stat this year, see [expectedPerStat]) raw work past it
/// bends toward [softCapMax] × expected and never passes it, so even a team of superstars only
/// reaches 999 late in the game, when reviewers expect a lot. [r] turns fractions into whole points
/// now and then, so small gains near the cap don't always round away.
int addPoints(Project p, Stat st, int n, {double? expected, Random? r}) {
  if (p.fixing) return 0; // bug fixing before the review: the stats are final
  final before = p.points[st]!;
  var after = before + n;
  if (expected != null && expected > 0 && n > 0) {
    final x = _softRaw(before / expected) + n / expected;
    final gain = max(0.0, _softCurve(x) * expected - before);
    var whole = gain.floor();
    final frac = gain - whole;
    if (r != null ? r.nextDouble() < frac : frac >= 0.5) whole += 1;
    after = max(before, min(before + whole, (expected * softCapMax).floor()));
  }
  p.points[st] = min(maxStatPoints, after);
  return p.points[st]! - before;
}

/// Diminishing returns on product points (see [addPoints]): full rate up to what reviewers expect
/// this year, then the points curve toward [softCapMax] × expected without passing it.
const double softCapMax = 1.8;

/// The most [p] can reach in a stat this year (999, or [softCapMax] × expected when lower).
int statCeiling(GameState s, Project p) => min(maxStatPoints, (expectedPerStat(s, p) * softCapMax).floor());

/// True when a stat is so close to its ceiling that more work hardly moves it ("MAX").
bool statMaxed(GameState s, Project p, Stat st) => p.points[st]! >= statCeiling(s, p) * 0.98;
const double softCapBend = 1.2; // raw work (in "expected" units) past 1× that covers ~63% of the way to the cap

/// Points (as a multiple of expected) for raw work [x] in the same units.
double _softCurve(double x) => x <= 1 ? x : 1 + (softCapMax - 1) * (1 - exp(-(x - 1) / softCapBend));

/// Raw work that gives points [y] (the inverse of [_softCurve]).
double _softRaw(double y) {
  if (y <= 1) return y;
  final f = (y - 1) / (softCapMax - 1);
  if (f >= 0.999) return 1 + softCapBend * 7; // at (or past) the cap already: nothing more to gain
  return 1 - softCapBend * log(1 - f);
}

/// Once per project. Success: that stat +10-40 points. Failure: +10-80 bugs.
ChallengeResult resolveChallenge(GameState s, ChallengeOffer o, Random r) {
  final p = s.project!;
  p.challengeUsed = true;
  if (r.nextInt(100) < o.chance) {
    final gain = ((challengeMinPoints + r.nextInt(challengeMaxPoints - challengeMinPoints + 1)) *
            productTypeById(p.typeId).pointFactor)
        .round();
    final added = addPoints(p, o.stat, gain, expected: expectedPerStat(s, p), r: r);
    p.hype = min(maxHype, p.hype + challengeHype);
    return ChallengeResult(true, added);
  }
  final added = challengeMinBugs + r.nextInt(challengeMaxBugs - challengeMinBugs + 1);
  p.defects += added;
  return ChallengeResult(false, added);
}

// ---------------------------------------------------------------------------
// Review and launch

class ReviewResult {
  const ReviewResult(this.scores, this.demand, this.newFans);
  final List<int> scores;
  final double demand; // expected first-month units
  final int newFans;

  int get total => scores.fold(0, (a, b) => a + b);
  bool get hallOfFame => total >= hallOfFameScore;
}

/// Points a reviewer expects in each stat for [p] this year.
double expectedPerStat(GameState s, Project p) {
  final type = productTypeById(p.typeId);
  final n = productStats(p.typeId).length;
  return min(maxExpectedPerStat,
      type.pointDays * expectedPointsPerDay * pointScale * (1 + (s.year - startYear) * expectedGrowthPerYear) / n);
}

/// What reviewers make of [points] in one stat when they expect [expected], 0–10: meeting
/// expectations ≈ 6, and the most a stat can reach this year (999, or [softCapMax] × expected when
/// that is lower) ≈ [reviewQualityTop], so maxing every stat is a Hall of Fame product.
double reviewQuality(int points, double expected) {
  final x = points / expected;
  const atExpected = 9.5 / 1.6; // ≈ 5.94, the old curve's value at 1× expected
  if (x <= 1) return 9.5 * x / (x + 0.6);
  final top = min(maxStatPoints.toDouble(), expected * softCapMax) / expected;
  if (top <= 1) return reviewQualityTop;
  final f = ((x - 1) / (top - 1)).clamp(0.0, 1.0);
  return atExpected + (reviewQualityTop - atExpected) * pow(f, reviewQualityBend);
}

const double reviewQualityTop = 9.2; // a stat at its ceiling
const double reviewQualityBend = 1.4; // > 1: the last points before the ceiling count the most (no easy 9s)

/// How good [p] is at each of its stats, 0–10 (meeting expectations ≈ 6, bugs pull it down).
Map<Stat, double> statRatings(GameState s, Project p) {
  final per = expectedPerStat(s, p);
  return {
    for (final st in productStats(p.typeId))
      st: () {
        return (reviewQuality(p.points[st]!, per) + (comboFit(p.typeId, p.theme) - 2) * 0.5 - p.defects * bugPenalty)
            .clamp(0.0, 10.0)
            .toDouble();
      }(),
  };
}

ReviewResult reviewProject(GameState s, Random r) {
  final p = s.project!;
  final type = productTypeById(p.typeId);
  final stats = productStats(p.typeId);
  final per = expectedPerStat(s, p);
  final fit = comboFit(p.typeId, p.theme);
  final level = s.comboLevel(p.typeId, p.theme);
  final sequel = p.sequelOf != null;
  // Each stat judged on its own (see [reviewQuality]), then averaged: meeting expectations ≈ 6 per
  // reviewer, every stat at its ceiling ≈ 9.2.
  final quality = stats.fold(0.0, (sum, st) => sum + reviewQuality(p.points[st]!, per)) / stats.length;
  final base = (quality +
          (fit - 2) +
          comboLevelBonus(level) +
          (sequel ? sequelScoreBonus : 0) +
          specReview(p.typeId, p.specs, p.theme) -
          p.defects * bugPenalty)
      .clamp(1.0, 9.8);
  final scores = [for (var i = 0; i < 4; i++) (base + r.nextDouble() * 2 - 1).round().clamp(1, 10).toInt()];
  final total = scores.fold(0, (a, b) => a + b);
  final brandFans = s.brands.where((b) => b.name == p.brand).fold(0, (sum, b) => sum + b.fans);
  final demand = launchDemand(total, s.fans, brandFans) *
      marketFactor(p.typeId, s.year) *
      (sequel ? sequelDemandBonus : 1.0) *
      specDemand(p.typeId, p.specs) *
      hypeDemand(p.hype) *
      type.volume;
  return ReviewResult(scores, demand, total * 40);
}

/// Research points from a launch: better products teach us more (score 25 → 6, 30 → 7,
/// 40 → 11, at least 2), a Hall of Fame product +3 more; all × [researchGainMult].
int researchGain(ReviewResult review) =>
    ((max(2, (review.total - 10) ~/ 3) + (review.hallOfFame ? researchHallOfFameBonus : 0)) * researchGainMult).round();
const int researchHallOfFameBonus = 3;

/// [researchGain] with the research decorations.
int researchGainFor(GameState s, ReviewResult review) => (researchGain(review) * (1 + decorBonus(s, 'research'))).round();
const double researchGainMult = 1.1;

/// First-month sales multiplier from hype.
double hypeDemand(int hype) => 1 + hype / 100 * hypeDemandPer100;

/// Puts the reviewed product on the market and frees the office for the next one.
Released launchProduct(GameState s, ReviewResult review) {
  final p = s.project!;
  final type = productTypeById(p.typeId);
  final newFans = (review.newFans * (1 + decorBonus(s, 'fans'))).round();
  s.fans += newFans;
  for (final b in s.brands) {
    if (b.name == p.brand) b.fans += newFans;
  }
  s.research = min(maxHeldPoints, s.research + researchGainFor(s, review));
  final key = '${p.typeId}|${p.theme}';
  s.comboUses[key] = (s.comboUses[key] ?? 0) + 1;
  final product = Released(
    name: p.fullName,
    score: review.total,
    typeId: p.typeId,
    theme: p.theme,
    brand: p.brand,
    model: p.model,
    year: s.year,
    profitPerUnit: max(1, ((type.profitPerUnit + specProfit(p.typeId, p.specs)) * priceInflation(s.year)).round()),
    demand: type.category == catFilm ? review.demand * filmFloor : review.demand,
    onSale: true,
    specs: {for (final e in p.specs.entries) e.key: List.of(e.value)},
    floor: type.category == catFilm ? review.demand * filmFloor : 0,
    filmColor: p.filmColor,
    ratings: statRatings(s, p),
    points: {for (final st in productStats(p.typeId)) st: p.points[st]!},
    reviews: List.of(review.scores),
    bugs: p.defects,
    hype: p.hype,
    team: [
      for (var k = 0; k < p.phaseCount; k++)
        () {
          final l = p.phaseLeads[k];
          if (l != null && l >= 0 && l < s.workers.length) return s.workers[l].rawName;
          return p.phaseBy[k];
        }(),
    ],
    sequel: p.sequelOf != null,
  );
  s.released.add(product);
  s.project = null;
  return product;
}

/// Suggested model name for a follow-up: "SR-1" → "SR-1 II", "SR-1 II" → "SR-1 III".
/// The next model in a line: a whole number at the end counts up (SR-1 → SR-2, D10 → D11);
/// otherwise " Mk2" is added (50mm f/1.8 → 50mm f/1.8 Mk2 → … Mk3).
String nextModelName(String model) {
  final m = RegExp(r'(?<![\d.])(\d+)$').firstMatch(model);
  if (m == null) return '$model Mk2';
  return '${model.substring(0, m.start)}${int.parse(m.group(1)!) + 1}';
}

/// Suggested model name for a new product of [type]: the last one of that type, one number up.
String suggestedModelName(GameState s, ProductType type, String brand, {Specs specs = const {}}) {
  final hint = specModelHint(type.id, specs);
  final last = s.released.lastWhere((r) => r.typeId == type.id, orElse: () => Released(name: '', score: 0));
  var model = hint ?? (last.name.isEmpty ? type.modelHint : nextModelName(last.model));
  // A name we already used keeps its name and gets " #2", " #3"… (Color 200 → Color 200 #2).
  return uniqueModelName(s, brand, model);
}

// ---------------------------------------------------------------------------
// Sales and the month end

class MonthSale {
  const MonthSale(this.product, this.units, this.revenue, this.endedNow);
  final Released product;
  final int units;
  final int revenue;
  final bool endedNow; // this was its last month on the market
}

class MonthReport {
  const MonthReport(this.sales, this.income, this.costs, {this.tax = 0, this.taxYear = 0, this.yearProfit = 0});
  final List<MonthSale> sales;
  final int income;
  final int costs;
  final int tax; // company tax paid this month (end of the year), 0 otherwise
  final int taxYear; // the year it was for
  final int yearProfit; // that year's profit
  int get net => income - costs;
}

/// Expected first-month units for a product that scored [score]/40. Fans help, with diminishing returns.
double launchDemand(int score, int companyFans, int brandFans) =>
    score * score * score * launchDemandPerScore3 * (1 + sqrt(companyFans) / fanBoostCompany + sqrt(brandFans) / fanBoostBrand);

/// Fans make a launch sell more, with diminishing returns (bigger = fewer extra sales per fan).
const double fanBoostCompany = 130;
const double fanBoostBrand = 105;

/// How much demand is kept from one month to the next: better reviews sell for longer.
double monthlyKeep(int score) => 0.78 + (score / 40) * 0.14; // 0.78 .. 0.92

/// Rolls one month of sales for every product on the market and updates them.
List<MonthSale> sellOneMonth(
  List<Released> products,
  Random random, {
  double Function(String typeId)? market,
  double Function(Released product)? boost,
}) {
  final results = <MonthSale>[];
  for (final r in products.where((r) => r.onSale).toList()) {
    final factor = (market == null ? 1.0 : market(r.typeId)) * (boost == null ? 1.0 : boost(r));
    // Film rolls sell steadily at their floor, going up and down from month to month (no fade);
    // everything else sells its fading demand ±30%.
    final base = r.evergreen
        ? r.floor * (1 - filmSwing + random.nextDouble() * 2 * filmSwing) * (1 + filmSeason * sin(r.months * pi / 3))
        : r.demand * (0.7 + random.nextDouble() * 0.6);
    final units = max(0, (base * factor).round());
    final money = units * r.profitPerUnit;
    r
      ..months += 1
      ..unitsSold += units
      ..revenue += money
      ..demand = r.evergreen ? r.floor : r.demand * monthlyKeep(r.score);
    r.history.add(units);
    if (r.history.length > filmMonthsOnSale) r.history.removeAt(0);
    final ended = r.months >= monthsOnSaleFor(r) || (!r.evergreen && r.demand * factor < minMonthlyUnits);
    if (ended) r.onSale = false;
    results.add(MonthSale(r, units, money, ended));
  }
  return results;
}

/// End of a month: products sell, then salaries and rent are paid.
MonthReport endMonth(GameState s, Random r) {
  final salesDecor = 1 + decorBonus(s, 'sales');
  final sales = sellOneMonth(s.released, r,
      market: (id) => marketFactor(id, s.year), boost: (p) => mountBoost(s, p) * filmShare(s, p) * salesDecor);
  final income = sales.fold(0, (sum, m) => sum + m.revenue);
  final costs = s.monthlyCosts;
  s.money += income - costs;
  s.lastMonthIncome = income;
  s.lastMonthCosts = costs;
  s.yearProfit += income - costs;
  var tax = 0, taxYear = 0, profit = 0;
  if (s.day % daysPerYear == 0) {
    // End of the year: company tax on the year's profit.
    taxYear = s.year - 1;
    profit = s.yearProfit;
    if (profit > 0) tax = (profit * profitTax / 1000).round() * 1000;
    s.money -= tax;
    s.yearProfit = 0;
  }
  s.debtMonths = s.money < 0 ? s.debtMonths + 1 : 0;
  return MonthReport(sales, income, costs, tax: tax, taxYear: taxYear, yearProfit: profit);
}

// ---------------------------------------------------------------------------
// Research

/// Starts a research item. Returns an error message instead when it can't start.
String? startResearch(GameState s, ResearchItem item) {
  if (s.researching != null) return tr('กำลังวิจัย ${researchById(s.researching!).name} อยู่', 'Already researching ${researchById(s.researching!).name}');
  if (s.unlocked.contains(item.id)) return tr('วิจัยเสร็จไปแล้ว', 'Already researched');
  if (s.year < item.fromYear) return tr('ยังเร็วเกินไป รอถึงปี ${item.fromYear}', 'Too early: wait until ${item.fromYear}');
  if (s.research < item.points) return tr('แต้มวิจัยไม่พอ (มี ${s.research} ต้องใช้ ${item.points})', 'Not enough research points (have ${s.research}, need ${item.points})');
  if (s.money < item.cost) return tr('เงินไม่พอ (ต้องใช้ ${baht(item.cost)})', 'Not enough money (need ${baht(item.cost)})');
  s.research -= item.points;
  s.money -= item.cost;
  s.researching = item.id;
  s.researchDaysTotal = item.months * daysPerMonth;
  s.researchDaysLeft = s.researchDaysTotal;
  return null;
}

// ---------------------------------------------------------------------------
// Recruiting

List<RecruitChannel> openChannels(GameState s) => recruitChannels.where((c) => c.fromYear <= s.year).toList();

/// Pays for an ad and returns three applicants (or an error message when there isn't enough money).
(List<Worker>, String?) placeAd(GameState s, RecruitChannel c, Random r) {
  if (s.money < c.cost) return (const <Worker>[], tr('เงินไม่พอลงประกาศ (ต้องใช้ ${baht(c.cost)})', 'Not enough money for the ad (need ${baht(c.cost)})'));
  if (c.id == andromeda) {
    // Up to three special characters the company doesn't employ yet.
    final taken = {for (final w in s.workers) w.special};
    final pool = specialStaff.where((sp) => !taken.contains(sp.id)).toList()..shuffle(r);
    if (pool.isEmpty) return (const <Worker>[], tr('ตัวละครพิเศษทุกคนอยู่บริษัทเราแล้ว!', 'Every special character already works for us!'));
    s.money -= c.cost;
    return ([for (final sp in pool.take(3)) Worker.special(sp)], null);
  }
  if (c.id == milkyWay) {
    // Famous camera people (parody names) not on the staff yet.
    final taken = {for (final w in s.workers) w.rawName};
    final pool = famousStaff.where((f) => !taken.contains(f.th) && !taken.contains(f.en)).toList()..shuffle(r);
    if (pool.isEmpty) return (const <Worker>[], tr('คนดังทุกคนอยู่บริษัทเราแล้ว!', 'Every famous name already works for us!'));
    s.money -= c.cost;
    return ([for (final f in pool.take(3)) Worker.famous(f, c.minLevel + r.nextInt(c.maxLevel - c.minLevel + 1), r)], null);
  }
  s.money -= c.cost;
  final openJobs = jobs.entries.where((e) => e.value.fromYear <= s.year).map((e) => e.key).toList();
  final others = openJobs.where((j) => j != 'elec').toList();
  String pickJob() =>
      openJobs.contains('elec') && (others.isEmpty || r.nextDouble() < elecApplicantShare) ? 'elec' : others[r.nextInt(others.length)];
  final taken = s.workers.map((w) => w.name).toSet();
  final names = staffNames.where((n) => !taken.contains(n)).toList()..shuffle(r);
  final applicants = [
    for (var i = 0; i < 3; i++)
      Worker.random(
        r,
        pickJob(),
        c.minLevel + r.nextInt(c.maxLevel - c.minLevel + 1),
        name: names.isEmpty ? null : names[i % names.length],
      ),
  ];
  return (applicants, null);
}

/// Hires an applicant. Returns an error message instead when it isn't possible.
String? hire(GameState s, Worker w) {
  if (s.workers.length >= s.maxStaff) return tr('โต๊ะเต็มแล้ว (${s.maxStaff} คน)', 'All desks are taken (${s.maxStaff})');
  final fee = s.pay(w.hireFee);
  if (s.money < fee) return tr('เงินไม่พอจ้าง ${w.name} (ค่าแรกเข้า ${baht(fee)})', 'Not enough money to hire ${w.name} (signing fee ${baht(fee)})');
  s.money -= fee;
  s.workers.add(w);
  return null;
}

const int severanceMonths = 1; // salary paid to someone who is let go

int severancePay(Worker w, [int year = startYear]) => (w.salary * severanceMonths * costInflation(year) / 100).round() * 100;

/// Lets worker [i] go (pays severance). Returns an error message instead when it isn't possible.
String? fireWorker(GameState s, int i) {
  if (s.workers.length <= 1) return tr('ต้องมีพนักงานเหลืออย่างน้อย 1 คน', 'You need at least 1 staff member');
  final pay = severancePay(s.workers[i], s.year);
  if (s.money < pay) return tr('เงินไม่พอจ่ายค่าชดเชย (${baht(pay)})', 'Not enough money for severance (${baht(pay)})');
  s.money -= pay;
  s.workers.removeAt(i);
  _forgetWorker(s, i, removed: true);
  return null;
}

/// Lets worker [i] go and gives their desk to [newcomer] (severance + hire fee).
String? replaceWorker(GameState s, int i, Worker newcomer) {
  final cost = severancePay(s.workers[i], s.year) + s.pay(newcomer.hireFee);
  if (s.money < cost) return tr('เงินไม่พอ (ค่าชดเชย + ค่าแรกเข้า ${baht(cost)})', 'Not enough money (severance + signing fee ${baht(cost)})');
  s.money -= cost;
  s.workers[i] = newcomer;
  _forgetWorker(s, i, removed: false);
  return null;
}

/// Fixes staff indexes stored in the project after worker [i] left (and, if [removed], everyone
/// after them moved up one). Earlier phases they led stay "used" (-1) so nobody leads twice.
void _forgetWorker(GameState s, int i, {required bool removed}) {
  final p = s.project;
  if (p != null) {
    for (var k = 0; k < p.phaseLeads.length; k++) {
      final l = p.phaseLeads[k];
      if (l == null || l < 0) continue;
      if (l == i) {
        // Earlier phases (and this one if their push is done) stay used; otherwise pick again.
        p.phaseLeads[k] = k < p.phase || p.phaseBy[k] != null ? -1 : null;
      } else if (removed && l > i) {
        p.phaseLeads[k] = l - 1;
      }
    }
    final b = p.boostWorker;
    if (b == i) {
      p.boostWorker = null;
    } else if (removed && b != null && b > i) {
      p.boostWorker = b - 1;
    }
  }
  s.notAtDesk = {};
}

// ---------------------------------------------------------------------------
// PhotoExpo: a camera show. Fans walk the hall; the booth that draws the most visitors wins.

/// This year's show names for the three booth sizes (small local fair → big world show).
/// They change every year (always the same for a given year).
List<String> expoEventNames(int year) {
  final r = Random(year * 7919);
  String pick(List<(String, String)> pool) {
    final e = pool[r.nextInt(pool.length)];
    return tr(e.$1, e.$2);
  }

  return [
    pick(expoSmallNames),
    pick(expoMediumNames),
    pick(expoLargeNames),
  ].map((n) => '$n $year').toList();
}

class ExpoEntry {
  ExpoEntry(this.name, this.score, {this.ours = false});
  final String name;
  final double score; // how much the booth pulls people in
  final bool ours;
  int visitors = 0;
}

class ExpoResult {
  const ExpoResult(this.event, this.boothIndex, this.entries, this.place, this.fansGained, this.trophy,
      {this.orders = 0, this.hype = 0, this.salesBoost = false});
  final String event; // the show's name this year
  final int boothIndex; // 0 small, 1 medium, 2 large
  final List<ExpoEntry> entries; // in booth order (ours first)
  final int place; // 0 = first
  final int fansGained;
  final Trophy? trophy;
  final int orders; // baht from shops that ordered at the show
  final int hype; // added to the product in development
  final bool salesBoost; // first place: products on sale sell more

  int get totalVisitors => entries.fold(0, (a, e) => a + e.visitors);
  List<ExpoEntry> get ranking => List.of(entries)
    ..sort((a, b) => b.visitors != a.visitors ? b.visitors.compareTo(a.visitors) : (a.ours ? 1 : -1));
}

/// How strongly our booth pulls people in.
double ourBoothScore(GameState s, Booth booth, List<int> staff) {
  var score = booth.base.toDouble();
  for (final i in staff) {
    final w = s.workers[i];
    score += (w.stats[Stat.design]! + w.stats[Stat.usability]!) * 1.2;
  }
  final onSale = s.released.where((r) => r.onSale).map((r) => r.score);
  if (onSale.isNotEmpty) score += onSale.reduce(max) * 1.2;
  score += min(30.0, s.fans / 800);
  score += decorBonus(s, 'expo');
  return score;
}

/// People who come to the show (all booths together).
int expoCrowd(int boothIndex, int year) => (expoCrowdBase * boothFansMult[boothIndex] * (1 + (year - startYear) * expoGrowthPerYear)).round();

ExpoResult runExpo(GameState s, int boothIndex, List<int> staff, Random r) {
  final booth = booths[boothIndex];
  final event = expoEventNames(s.year)[boothIndex];
  s.money -= booth.cost;
  final entries = <ExpoEntry>[ExpoEntry(s.companyName, ourBoothScore(s, booth, staff), ours: true)];
  final rivals = List.of(rivalBrands)..shuffle(r);
  final eraBoost = 1 + (s.year - startYear) * 0.01;
  for (var i = 0; i < 4; i++) {
    entries.add(ExpoEntry('${rivals[i]} Camera', (35 + r.nextInt(60)) * eraBoost));
  }

  // Visitors split by pull (score squared, with a little luck per booth).
  final crowd = expoCrowd(boothIndex, s.year);
  final weights = [for (final e in entries) e.score * e.score * (0.8 + r.nextDouble() * 0.4)];
  final sum = weights.fold(0.0, (a, b) => a + b);
  for (var k = 0; k < entries.length; k++) {
    entries[k].visitors = (crowd * weights[k] / sum).round();
  }

  final ranking = List.of(entries)
    ..sort((a, b) => b.visitors != a.visitors ? b.visitors.compareTo(a.visitors) : (a.ours ? 1 : -1));
  final place = ranking.indexWhere((e) => e.ours);
  // Our share of the crowd, counted like the old 5 judge votes.
  final share = entries[0].visitors / max(1, crowd) * expoJudges;
  final grow = 1 + (s.year - startYear) * expoGrowthPerYear;
  final luck = 0.75 + r.nextDouble() * 0.5;
  final fans = ((expoFans[place] * boothFansMult[boothIndex] * grow + share * expoFansPerVote * grow +
              s.fans * expoFansShare * share) *
          luck)
      .round();
  s.fans += fans;
  final orders = (booth.cost * expoOrders[place] * (0.7 + r.nextDouble() * 0.6) * (1 + (s.year - startYear) * 0.02) / 1000)
          .round() *
      1000;
  s.money += orders;
  var hype = 0;
  final p = s.project;
  if (p != null) {
    hype = max(0, min(maxHype - p.hype, (expoHype[place] * (0.8 + boothIndex * 0.3)).round()));
    p.hype += hype;
  }
  final boost = place == 0 && s.released.any((x) => x.onSale);
  if (boost) {
    for (final x in s.released) {
      if (x.onSale) x.demand *= expoWinDemand;
    }
  }
  for (final i in staff) {
    s.workers[i].awayDays = max(s.workers[i].awayDays, expoAwayDays);
  }
  Trophy? trophy;
  if (place == 0) {
    trophy = Trophy(s.year, tr('บูธยอดนิยม $event', 'Most Popular Booth, $event'),
        tr('ผู้เข้าชม ${commas(entries[0].visitors)} คน', '${commas(entries[0].visitors)} visitors'),
        kind: 'expo');
    s.trophies.add(trophy);
  }
  return ExpoResult(event, boothIndex, entries, place, fans, trophy, orders: orders, hype: hype, salesBoost: boost);
}

// ---------------------------------------------------------------------------
// Yearly awards: a ceremony with a category per product kind and per stat.

class AwardDef {
  const AwardDef(this.id, this.th, this.en, {this.category, this.stat});
  final String id;
  final String th;
  final String en;
  final String? category; // product kind award (judged on the whole review) ...
  final Stat? stat; // ... or a stat award (judged on that stat, cameras / lenses / accessories)
  String get title => tr(th, en);
}

const List<AwardDef> awardDefs = [
  AwardDef('camera', 'กล้องเทพแห่งปี', 'Camera of the Year', category: catCamera),
  AwardDef('lens', 'เลนส์เทพแห่งปี', 'Lens of the Year', category: catLens),
  AwardDef('accessory', 'อุปกรณ์เสริมแห่งปี', 'Accessory of the Year', category: catAccessory),
  AwardDef('film', 'ฟิล์มแห่งปี', 'Film of the Year', category: catFilm),
  AwardDef('optic', 'ภาพคมชัดยอดเยี่ยม', 'Best Image Quality', stat: Stat.optic),
  AwardDef('design', 'ดีไซน์สวยที่สุด', 'Best Design', stat: Stat.design),
  AwardDef('usability', 'ใช้งานง่ายที่สุด', 'Easiest to Use', stat: Stat.usability),
  AwardDef('durability', 'ทนทานที่สุด', 'Toughest Build', stat: Stat.durability),
];

AwardDef awardById(String id) => awardDefs.firstWhere((a) => a.id == id, orElse: () => awardDefs.first);

const int awardJudges = 4; // each raises a 0–10 paddle for every entrant

class AwardNominee {
  AwardNominee(this.name, this.typeId, this.scores, {this.ours = false, this.filmColor = -1, this.product});
  final String name;
  final String typeId; // for the icon
  final List<int> scores; // one per judge, 0..10
  final bool ours;
  final int filmColor;
  final Released? product; // ours only
  int get total => scores.fold(0, (a, b) => a + b);
}

class AwardCategory {
  AwardCategory(this.award, this.nominees, this.places, this.fans);
  final AwardDef award;
  final List<AwardNominee> nominees; // in stage order
  final List<int> places; // places[i] = finishing place (1..4) of nominees[i]
  final int fans; // fans we gained here
  String get title => award.title;
  int get winner => places.indexOf(1);
  int get ourIndex => nominees.indexWhere((n) => n.ours);
  int get ourPlace => places[ourIndex];
  bool get weWon => ourPlace == 1;
}

/// Our best product of [year] for each award against three rivals; awards we had nothing for
/// are skipped. 1st–3rd place give the product a medal (gold / silver / bronze), fans and sales;
/// 1st also a cup in the trophy history.
List<AwardCategory> yearAwards(GameState s, int year, Random r) {
  const suffixes = ['X', 'Pro ', 'S', 'Z', 'Max ', 'Neo ', 'GT', 'Mk'];
  final grow = 1 + (year - startYear) * expoGrowthPerYear;
  final result = <AwardCategory>[];
  for (final a in awardDefs) {
    final eligible = s.released.where((p) {
      if (p.year != year) return false;
      final cat = productTypeById(p.typeId).category;
      if (a.category != null) return cat == a.category;
      return cat != catFilm && productStats(p.typeId).contains(a.stat);
    }).toList();
    if (eligible.isEmpty) continue;
    double base(Released p) => a.stat == null ? p.score / 4 : p.rating(a.stat!);
    eligible.sort((x, y) => base(y).compareTo(base(x)));
    final best = eligible.first;
    List<int> judge(double b) =>
        [for (var j = 0; j < awardJudges; j++) (b + r.nextDouble() * 1.6 - 0.8).round().clamp(0, 10).toInt()];
    final rivals = List.of(rivalBrands)..shuffle(r);
    final nominees = <AwardNominee>[
      AwardNominee(best.name, best.typeId, judge(base(best)), ours: true, filmColor: best.filmColor, product: best),
      for (var i = 0; i < 3; i++)
        AwardNominee(
          '${rivals[i]} ${suffixes[r.nextInt(suffixes.length)]}${r.nextInt(9) + 1}',
          best.typeId,
          // rivals get better over the years
          judge(min(9.6, (23 + r.nextInt(13) + (year - startYear) ~/ 5) / 4)),
          filmColor: best.typeId == 'film' ? r.nextInt(12) : -1,
        ),
    ]..shuffle(r);
    // Rank by total; ties go to the rival.
    final order = List.generate(nominees.length, (i) => i)
      ..sort((x, y) {
        final d = nominees[y].total - nominees[x].total;
        if (d != 0) return d;
        return (nominees[x].ours ? 1 : 0) - (nominees[y].ours ? 1 : 0);
      });
    final places = List.filled(nominees.length, 0);
    for (var k = 0; k < order.length; k++) {
      places[order[k]] = k + 1;
    }
    final ourPlace = places[nominees.indexWhere((n) => n.ours)];
    var fans = 0;
    if (ourPlace <= 3) {
      fans = (awardFans * awardPlaceFans[ourPlace - 1] * grow * (a.stat == null ? 1 : statAwardFans) * (1 + decorBonus(s, 'award'))).round();
      s.fans += fans;
      best.medals.add(Medal(year, a.id, ourPlace));
      if (best.onSale) best.demand *= awardPlaceDemand[ourPlace - 1];
      s.trophies.add(Trophy(year, '${a.th} $year', best.name, kind: 'award:${a.id}', place: ourPlace));
    }
    result.add(AwardCategory(a, nominees, places, fans));
  }
  return result;
}

/// Older name kept for the balance bot and tests.
List<AwardCategory> cameraOfTheYear(GameState s, int year, Random r) => yearAwards(s, year, r);

// ---------------------------------------------------------------------------
// Items and offices

/// What an item costs this year (money prices grow with the years; idea points don't).
int itemCost(GameState s, Item item) => item.money ? shopPrice(item.cost, s.year) : item.cost;

/// Gives [item] to worker [i]. Returns an error message instead when it can't be used.
String? useItem(GameState s, Item item, int i) {
  final w = s.workers[i];
  final cost = itemCost(s, item);
  if (item.money && s.money < cost) return tr('เงินไม่พอ (ต้องใช้ ${baht(cost)})', 'Not enough money (need ${baht(cost)})');
  if (!item.money && s.ideaPoints < cost) return tr('ไอเดียพอยต์ไม่พอ (มี ${s.ideaPoints} ต้องใช้ $cost)', 'Not enough idea points (have ${s.ideaPoints}, need $cost)');
  switch (item.kind) {
    case ItemKind.energy:
      if (!w.present) return tr('${w.name} ไม่อยู่ออฟฟิศ', '${w.name} is not in the office');
      if (w.energy >= 100) return tr('${w.name} พลังงานเต็มอยู่แล้ว', '${w.name} already has full energy');
      w.energy = min(100, w.energy + item.amount);
    case ItemKind.wakeUp:
      if (w.present && w.energy >= 100) return tr('${w.name} พลังงานเต็มอยู่แล้ว', '${w.name} already has full energy');
      w.energy = 100;
      w.awayDays = 0;
    case ItemKind.stamina:
      if (w.stamina >= maxStamina) return tr('${w.name} มีหมอนครบ $maxStamina ใบแล้ว', '${w.name} already has $maxStamina pillows');
      w.stamina += 1;
    case ItemKind.stats:
      for (final e in item.stats.entries) {
        w.stats[e.key] = w.stats[e.key]! + e.value;
      }
  }
  if (item.money) {
    s.money -= cost;
  } else {
    s.ideaPoints -= cost;
  }
  return null;
}

/// Ads on sale this year.
List<Ad> openAds(GameState s) => ads.where((a) => a.fromYear <= s.year).toList();

/// Buys an ad for the product in development. Returns an error message instead when it can't.
String? buyAd(GameState s, Ad ad) {
  final p = s.project;
  if (p == null) return tr('ยังไม่มีสินค้าที่กำลังพัฒนา ลงโฆษณาไม่ได้', 'Nothing in development to advertise');
  if (p.hype >= maxHype) return tr('กระแสเต็มแล้ว ($maxHype)', 'Hype is maxed out ($maxHype)');
  final cost = shopPrice(ad.cost, s.year);
  if (s.money < cost) return tr('เงินไม่พอ (ต้องใช้ ${baht(cost)})', 'Not enough money (need ${baht(cost)})');
  s.money -= cost;
  p.hype = min(maxHype, p.hype + ad.hype);
  return null;
}

/// Buys an office decoration (once). Returns an error message instead when it can't.
String? buyDecor(GameState s, Decor d) {
  if (s.decor.contains(d.id)) return tr('มี${d.name}แล้ว', 'Already have the ${d.name}');
  if (s.officeLevel < d.minOffice) {
    return tr('ต้องย้ายไป${offices[d.minOffice].name}ก่อน', 'Needs the ${offices[d.minOffice].name} first');
  }
  final cost = shopPrice(d.cost, s.year);
  if (s.money < cost) return tr('เงินไม่พอ (ต้องใช้ ${baht(cost)})', 'Not enough money (need ${baht(cost)})');
  s.money -= cost;
  s.decor.add(d.id);
  return null;
}

// ---------------------------------------------------------------------------
// Training

/// What training [w] costs this year (cheaper with the VR training pod).
int trainPrice(GameState s, Worker w) => (s.pay(w.trainCost) * (1 - decorBonus(s, 'train')) / 1000).round() * 1000;

/// Sends worker [i] on a course: one level up, costs money and uses up [trainEnergy] energy
/// (if that empties them, they go home to rest). Returns an error message instead when it can't.
String? trainWorker(GameState s, int i, Random r) {
  final w = s.workers[i];
  if (!w.present) return tr('${w.name} ไม่อยู่ออฟฟิศ รอกลับมาก่อน', '${w.name} is not in the office; wait until they are back');
  final cost = trainPrice(s, w);
  if (s.money < cost) return tr('เงินไม่พอส่ง ${w.name} ไปอบรม', 'Not enough money to send ${w.name} to training');
  s.money -= cost;
  w.train(r);
  w.energy -= trainEnergy;
  if (w.energy <= 0) _sendHome(s, w);
  return null;
}

// ---------------------------------------------------------------------------
// Phase work: who does the big push of each phase (the first one is the proposal)

/// Who can do the current phase: the staff who haven't led an earlier phase of this product (best
/// first, see [leadCandidates]), then two outsiders who get better (and pricier) with the years.
/// Outsiders cost more for long phases.
List<ProposalWriter> proposalWriters(GameState s) {
  final years = s.year - startYear;
  final p = s.project;
  final phaseDays = p == null ? daysPerMonth * 3 : productTypeById(p.typeId).workDays / p.phaseCount;
  final length = max(1.0, phaseDays / (daysPerMonth * 3));
  int price(int base) => (shopPrice(base, s.year) * length / 1000).round() * 1000;
  final staff = p == null ? [for (var i = 0; i < s.workers.length; i++) i] : leadCandidates(s);
  return [
    for (final i in staff)
      ProposalWriter(s.workers[i].name, s.workers[i].job.name, 0, s.workers[i].stats, s.workers[i].level, worker: i),
    ProposalWriter(tr('นักเขียนฟรีแลนซ์', 'Freelance Writer'), tr('ฟรีแลนซ์', 'Freelancer'), price(freelancerCost),
        {for (final st in Stat.values) st: 4 + years ~/ 3}, 2 + years ~/ 10),
    ProposalWriter(tr('ที่ปรึกษาชื่อดัง', 'Star Consultant'), tr('ที่ปรึกษา', 'Consultant'), price(consultantCost),
        {for (final st in Stat.values) st: 10 + years ~/ 2}, 6 + years ~/ 8),
  ];
}

class ProposalResult {
  const ProposalResult(this.times, this.gains, this.hype);
  final int times; // how many drafts / work sessions (more for experienced people)
  final Map<Stat, int> gains; // points in each of the phase's stats
  final int hype;
}

/// Why [w] can't do the phase now, or null. (Staff resting at home can: they work from home.)
String? proposalProblem(GameState s, ProposalWriter w) {
  if (w.cost > 0 && s.money < w.cost) return tr('เงินไม่พอจ้าง${w.name} (${baht(w.cost)})', 'Not enough money to hire the ${w.name} (${baht(w.cost)})');
  return null;
}

/// [writer] does the big push of the current phase: most of its points in the phase's two stats,
/// some hype, and the writer's energy (or money for an outsider). Staff also lead the phase.
ProposalResult writeProposal(GameState s, ProposalWriter writer, Random r) {
  final p = s.project!;
  final type = productTypeById(p.typeId);
  final phase = phasesFor(p.typeId)[p.phase];
  final phaseDays = type.pointDays / p.phaseCount; // points scale, not the real time
  final i = writer.worker;
  final apt = i == null ? outsiderPushMult : (hasAptitude(s.workers[i], phase) ? leadAptitudeMult : leadMult);
  final times = 1 + min(3, writer.level ~/ 4).toInt();
  final gains = <Stat, int>{};
  for (final st in phase.stats.toSet()) {
    var mult = apt * phasePushShare * (1 + 0.1 * (times - 1));
    if (hasAutofocusBonus(s, type)) mult *= autofocusMult;
    mult *= decorPoints(s);
    mult *= specStatMult(p.typeId, p.specs, st);
    final total = (max(1, writer.stats[st]!) * phaseDays * mult * (0.7 + r.nextDouble() * 0.6)).round();
    gains[st] = addPoints(p, st, total, expected: expectedPerStat(s, p), r: r);
  }
  final hypeShare = p.phase == 0 ? 1.0 : 0.5; // the proposal makes the most noise
  final hype = ((writer.stats[Stat.design]! + writer.stats[Stat.usability]!) / 3 * hypeShare * (0.8 + r.nextDouble() * 0.4)).round();
  p.hype = min(maxHype, p.hype + hype);
  p.phaseBy[p.phase] = writer.name;
  p.phaseLeads[p.phase] = i ?? -1; // an outsider: nobody from our staff leads this phase
  s.money -= writer.cost;
  if (i != null) {
    final w = s.workers[i];
    if (!w.present) {
      w.awayDays += homePushDays; // done from home: they rest a bit longer (and lead once back)
    } else {
      w.energy -= proposalEnergy;
      if (w.energy <= 0) _sendHome(s, w);
    }
  }
  return ProposalResult(times, gains, hype);
}

// ---------------------------------------------------------------------------
// Sales chart: our best seller against the rivals this month

/// Our best-selling product last month, or null.
Released? bestSeller(GameState s) {
  Released? best;
  for (final r in s.released) {
    if (!r.onSale || r.history.isEmpty) continue;
    if (best == null || r.lastMonthUnits * r.profitPerUnit > best.lastMonthUnits * best.profitPerUnit) best = r;
  }
  return best;
}

/// Place of [r] in this month's top 20 chart (1 = best seller in the country). Rival sales are
/// made up from the month and grow with the years. Film rolls are counted per 10 rolls.
int salesRank(GameState s, Released r) {
  final monthIndex = s.day ~/ daysPerMonth;
  final rnd = Random(monthIndex * 7349 + 11);
  final ours = r.lastMonthUnits / productTypeById(r.typeId).volume;
  final scale = 140 * (1 + (s.year - startYear) * 0.09);
  var place = 1;
  for (var k = 0; k < 19; k++) {
    final units = scale * (0.25 + pow(rnd.nextDouble(), 2) * 6);
    if (units > ours) place++;
  }
  return place;
}

/// The next office the company could move into, or null.
Office? nextOffice(GameState s) => s.officeLevel + 1 < offices.length ? offices[s.officeLevel + 1] : null;

/// Moves to the next office. Returns an error message instead when it isn't possible.
String? moveOffice(GameState s) {
  final next = nextOffice(s);
  if (next == null) return tr('อยู่ออฟฟิศที่ดีที่สุดแล้ว', 'Already in the best office');
  if (s.money < next.unlockMoney) return tr('ต้องมีเงินถึง ${baht(next.unlockMoney)} ก่อน', 'You need ${baht(next.unlockMoney)} first');
  s.money -= next.moveCost;
  s.officeLevel += 1;
  s.officeOffered = max(s.officeOffered, s.officeLevel);
  return null;
}
