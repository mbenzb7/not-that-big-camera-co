import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:notthatbigcamera/achievements.dart';
import 'package:notthatbigcamera/catalog.dart';
import 'package:notthatbigcamera/game_state.dart';
import 'package:notthatbigcamera/lang.dart';
import 'package:notthatbigcamera/owner_look.dart';
import 'package:notthatbigcamera/owner_parts.dart';
import 'package:notthatbigcamera/sim.dart';
import 'package:notthatbigcamera/specs.dart';

void main() {
  test('dateLabel counts weeks, months and calendar years from 1960', () {
    lang = Lang.th;
    expect(dateLabel(0), 'ค.ศ. 1960 · เดือน 1 · สัปดาห์ 1');
    expect(dateLabel(7), 'ค.ศ. 1960 · เดือน 1 · สัปดาห์ 2');
    expect(dateLabel(28), 'ค.ศ. 1960 · เดือน 2 · สัปดาห์ 1');
    expect(dateLabel(28 * 12), 'ค.ศ. 1961 · เดือน 1 · สัปดาห์ 1');
    expect(yearOf(28 * 12 * 15), 1975);
    lang = Lang.en;
    expect(dateLabel(7), 'Year 1960 · Month 1 · Week 2');
  });

  test('newer products: unlocked by research, valid default specs, research-locked specs', () {
    final s = GameState.newGame('T')..day = daysPerYear * 60; // 2020
    for (final id in ['instant', 'medium', 'fisheye', 'macro', 'action', 'gimbal', 'drone']) {
      final t = productTypeById(id);
      expect(t.research, isNotNull);
      expect(researchItems.any((r) => r.id == t.research), isTrue);
      if (!s.unlocked.contains(t.research)) expect(isAvailable(s, t), isFalse);
      s.unlocked.add(t.research!);
      expect(isAvailable(s, t), isTrue);
      final specs = defaultSpecs(s, t);
      for (final g in specGroupsFor(t)) {
        if (!g.optional) expect(specs[g.id]!.length, 1, reason: '$id ${g.id}');
      }
      expect(projectCost(id, specs, year: s.year), greaterThan(0));
    }
    for (final t in productTypes) {
      expect(t.research == null || researchItems.any((r) => r.id == t.research), isTrue, reason: t.id);
    }
    // full frame and 8K wait for their research, not just the year
    final ff = specGroupsFor(productTypeById('dslr')).firstWhere((g) => g.id == 'sensor').option('fullframe');
    expect(ff.available(s), isFalse);
    s.unlocked.add('fullframe');
    expect(ff.available(s), isTrue);
    final v8 = specGroupsFor(productTypeById('mirrorless')).firstWhere((g) => g.id == 'features').option('video8k');
    expect(v8.available(s), isFalse);
    s.unlocked.add('video8k');
    expect(v8.available(s), isTrue);
    expect(specModelHint('macro', {'focal': ['100']}), '100mm Macro');
  });

  test('every Thai data text has an English version', () {
    lang = Lang.en;
    for (final t in productTypes) {
      expect(RegExp('[\u0E00-\u0E7F]').hasMatch(t.name), isFalse);
    }
    for (final x in [...researchItems.map((r) => r.name), ...researchItems.map((r) => r.description),
        ...recruitChannels.map((c) => c.name), ...items.map((i) => i.name), ...items.map((i) => i.note),
        ...ads.map((a) => a.name), ...decorations.map((d) => d.name), ...decorations.map((d) => d.note),
        ...repairTemplates.map((r) => r.title), ...repairTemplates.map((r) => r.client),
        ...offices.map((o) => o.name), ...jobs.values.map((j) => j.name), ...themes.map(L),
        ...staffNames.map(L), ...specialStaff.map((sp) => sp.name), ...specialStaff.map((sp) => sp.blurb),
        ...phases.map((p) => p.name), ...filmPhases.map((p) => p.name), ...eraNews.values.map(L)]) {
      expect(RegExp('[\u0E00-\u0E7F]').hasMatch(x), isFalse);
    }
    for (final t in productTypes) {
      for (final g in specGroupsFor(t)) {
        expect(RegExp('[\u0E00-\u0E7F]').hasMatch(g.label), isFalse, reason: g.labelTh);
        for (final o in g.options) {
          expect(RegExp('[\u0E00-\u0E7F]').hasMatch(o.label), isFalse, reason: o.labelTh);
        }
      }
    }
    lang = Lang.th;
    expect(productTypeById('flash').name, 'แฟลช');
    lang = Lang.en;
    expect(productTypeById('flash').name, 'Flash');
  });

  test('money formatting', () {
    expect(commas(0), '0');
    expect(commas(1250000), '1,250,000');
    expect(commas(-80000), '-80,000');
    expect(baht(1500), '฿1,500');
    expect(baht(-1500), '-฿1,500');
  });

  test('save data survives a round trip', () {
    final s = GameState.newGame('Test Co.')
      ..project = Project(typeId: 'slr', theme: 'กีฬา', brand: 'Saeng', model: 'SR-1', phaseLeads: [1, 1, null, null])
      ..brands.add(Brand('Saeng', 120))
      ..research = 42
      ..unlocked.add('zoom')
      ..comboUses['slr|ข่าว'] = 2
      ..debtMonths = 1;
    s.project!.points[Stat.optic] = 12;
    s.workers[0].train(Random(1));
    s.released.add(Released(name: 'Saeng SR-1', score: 36, profitPerUnit: 900, demand: 500, onSale: true, history: [480]));
    s.trophies.add(const Trophy(1961, 'Camera of the Year', 'Saeng SR-1'));
    s.researching = 'zoom';
    s.researchDaysLeft = 50;
    s.researchDaysTotal = 252;
    s.workers[1]
      ..energy = 0
      ..awayDays = 4;

    final back = GameState.fromJson(s.toJson());
    expect(back.companyName, 'Test Co.');
    expect(back.project!.points[Stat.optic], 12);
    expect(back.project!.phaseLeads, [1, 1, null, null]);
    expect(back.released.single.onSale, isTrue);
    expect(back.released.single.history, [480]);
    expect(back.brands.single.fans, 120);
    expect(back.workers.length, 3);
    expect(back.workers[0].level, 4);
    expect(back.research, 42);
    expect(back.unlocked, {'zoom'});
    expect(back.comboLevel('slr', 'กีฬา'), 3);
    expect(back.debtMonths, 1);
    expect(back.released.single.canMakeSequel, isTrue);
    expect(back.trophies.single.title, 'Camera of the Year');
    expect(back.researching, 'zoom');
    expect(back.researchDaysLeft, 50);
    expect(back.workers[1].present, isFalse);
    expect(back.workers[1].awayDays, 4);
  });

  test('a new company has three staff and pays salaries plus rent', () {
    final s = GameState.newGame('Test Co.');
    expect(s.workers.length, 3);
    expect(s.money, startingMoney);
    expect(s.monthlyCosts, s.salaries + rentForRank(0));
    expect(s.monthlyCosts, greaterThan(0));
  });

  test('training raises level, main stat and salary', () {
    final w = Worker.random(Random(3), 'optic', 2);
    final optic = w.stats[Stat.optic]!;
    final salary = w.salary;
    w.train(Random(4));
    expect(w.level, 3);
    expect(w.stats[Stat.optic], optic + 2);
    expect(w.salary, greaterThan(salary));
  });

  test('work moves through the four phases in order', () {
    final p = Project(typeId: 'slr', theme: 'กีฬา', brand: 'B', model: 'M');
    expect(p.phase, 0);
    p.progress = 30;
    expect(p.phase, 1);
    p.progress = 99;
    expect(p.phase, 3);
    p.progress = 100;
    expect(p.phase, 3);
  });

  test('products take different times: lens > camera > accessory (work size), development shorter', () {
    expect(productTypeById('slr').months, 18);
    expect(productTypeById('lens50').months, 24);
    expect(productTypeById('flash').months, 6);
    // development itself is shorter than the work size
    expect(productTypeById('slr').devMonths, (18 * devTimeScale).round());
    expect(productTypeById('lens50').devMonths, (24 * devTimeScale).round());
    expect(productTypeById('slr').workDays, 18 * daysPerMonth);
    // every product measures points on the same scale (per phase, like an 18-month camera)
    expect(productTypeById('flash').pointDays, productTypeById('slr').pointDays);
    expect(productTypeById('lens50').pointDays, productTypeById('slr').pointDays);
    expect(productTypeById('film').pointDays * 2, productTypeById('slr').pointDays);
    expect(productTypeById('film').pointFactor, 3.0);
    expect(productTypeById('flash').days, productTypeById('flash').devMonths * daysPerMonth);
  });

  test('staff get tired, go home and come back rested', () {
    final s = GameState.newGame('Test Co.');
    final r = Random(5);
    expect(startProject(s, Project(typeId: 'slr', theme: 'กีฬา', brand: 'B', model: 'M')), isNull);
    s.project!.phaseLeads[0] = 0;
    var wentHome = false, cameBack = false;
    for (var d = 0; d < 120; d++) {
      final e = simulateDay(s, r);
      if (e.wentHome.isNotEmpty) wentHome = true;
      if (e.cameBack.isNotEmpty) cameBack = true;
      for (final w in s.workers) {
        expect(w.energy, inInclusiveRange(0, 100));
      }
    }
    expect(wentHome, isTrue);
    expect(cameBack, isTrue);
    expect(s.project!.totalPoints, greaterThan(0));
  });

  test('a phase lead who fits the phase earns more than one who does not', () {
    final concept = phases[0];
    final fit = startingStaff().firstWhere((w) => hasAptitude(w, concept));
    final s1 = GameState.newGame('A'), s2 = GameState.newGame('B');
    for (final s in [s1, s2]) {
      s.workers
        ..clear()
        ..add(Worker.random(Random(1), fit.jobId, 3, name: 'x'));
    }
    final other = jobs.keys.firstWhere((j) => !concept.stats.contains(jobs[j]!.main));
    s2.workers[0] = Worker.random(Random(1), other, 3, name: 'x')..stats.addAll(s1.workers[0].stats);
    for (final s in [s1, s2]) {
      startProject(s, Project(typeId: 'slr', theme: 'กีฬา', brand: 'B', model: 'M'));
      writeProposal(s, proposalWriters(s).first, Random(2)); // the phase push
    }
    expect(s1.project!.totalPoints, greaterThan(s2.project!.totalPoints));
  });

  test('a challenge adds 50-300 points or 10-80 bugs, once per project', () {
    final s = GameState.newGame('Test Co.');
    startProject(s, Project(typeId: 'slr', theme: 'กีฬา', brand: 'B', model: 'M'));
    final p = s.project!;
    final win = resolveChallenge(s, const ChallengeOffer(0, Stat.optic, 100), Random(1));
    expect(win.success, isTrue);
    expect(win.change, inInclusiveRange(challengeMinPoints, challengeMaxPoints));
    expect(p.points[Stat.optic], win.change);
    expect(p.challengeUsed, isTrue);
    p.challengeUsed = false;
    final lose = resolveChallenge(s, const ChallengeOffer(0, Stat.optic, 0), Random(1));
    expect(lose.success, isFalse);
    expect(lose.change, inInclusiveRange(challengeMinBugs, challengeMaxBugs));
    expect(p.defects, lose.change);
    expect(challengeFor(s, 0).chance, inInclusiveRange(10, 90));

    // once used, nobody asks again during this project
    final r = Random(9);
    for (var d = 0; d < 300; d++) {
      expect(simulateDay(s, r).challenger, isNull);
    }
  });

  test('anyone can lead a phase, even someone resting at home', () {
    final s = GameState.newGame('Test Co.');
    startProject(s, Project(typeId: 'slr', theme: 'กีฬา', brand: 'B', model: 'M'));
    s.workers[2]
      ..energy = 0
      ..awayDays = 5;
    expect(leadCandidates(s).length, 3);
    expect(leadCandidates(s), contains(2));
  });

  test('after the four phases everyone fixes bugs and they become idea points', () {
    final s = GameState.newGame('Test Co.');
    startProject(s, Project(typeId: 'flash', theme: 'กีฬา', brand: 'B', model: 'M'));
    final p = s.project!
      ..progress = 99.99
      ..defects = 20;
    final r = Random(3);
    var e = simulateDay(s, r);
    expect(e.fixingStarted, isTrue);
    expect(p.fixing, isTrue);
    var days = 0;
    while (!e.projectDone && days < 60) {
      e = simulateDay(s, r);
      days++;
    }
    expect(e.projectDone, isTrue);
    expect(p.defects, 0);
    expect(p.fixed, greaterThanOrEqualTo(20)); // a bug may slip in on the last day of the phases
    expect(s.ideaPoints, p.fixed);
    expect(days, lessThan(15));
  });

  test('a phase lead can catch fire once per project', () {
    final s = GameState.newGame('Test Co.');
    startProject(s, Project(typeId: 'lens50', theme: 'กีฬา', brand: 'B', model: 'M'));
    final p = s.project!;
    final r = Random(4);
    var boosts = 0;
    for (var d = 0; d < 600 && !p.fixing; d++) {
      p.phaseLeads[p.phase] ??= 0;
      s.workers[0]
        ..energy = 100
        ..awayDays = 0;
      if (simulateDay(s, r).boostStart != null) boosts++;
    }
    expect(boosts, lessThanOrEqualTo(1));
    expect(p.boostUsed, boosts == 1);
  });

  test('items cost idea points and change the worker', () {
    final s = GameState.newGame('Test Co.')..ideaPoints = 100;
    final w = s.workers[0];
    final optic = w.stats[Stat.optic]!;
    expect(useItem(s, items.firstWhere((i) => i.id == 'lensbook'), 0), isNull);
    expect(w.stats[Stat.optic], optic + 3);
    w
      ..energy = 0
      ..awayDays = 6;
    expect(useItem(s, items.firstWhere((i) => i.id == 'coffee'), 0), isNotNull); // not in the office
    expect(useItem(s, items.firstWhere((i) => i.id == 'energy'), 0), isNull);
    expect(w.present, isTrue);
    expect(w.energy, 100);
    final pillow = items.firstWhere((i) => i.id == 'pillow');
    for (var k = 0; k < maxStamina; k++) {
      expect(useItem(s, pillow, 0), isNull);
    }
    expect(useItem(s, pillow, 0), isNotNull);
    expect(s.ideaPoints, 100 - 25 - 8 - 20 * maxStamina);
    s.ideaPoints = 0;
    expect(useItem(s, items.first, 1), isNotNull);
  });

  test('bigger offices open at 10 and 50 million with 6 and 8 desks', () {
    final s = GameState.newGame('Test Co.');
    expect(s.maxStaff, 4);
    expect(moveOffice(s), isNotNull);
    s.money = 14000000;
    s.day = daysPerMonth - 1;
    expect(simulateDay(s, Random(1)).officeOffer, isNull); // offered at ฿15M
    s.money = 15200000;
    s.day = daysPerMonth * 2 - 1;
    final e = simulateDay(s, Random(1));
    expect(e.officeOffer, 1);
    expect(moveOffice(s), isNull);
    expect(s.maxStaff, 6);
    expect(s.money, lessThan(6000000)); // moving costs ฿10M
    s.money = 39000000;
    expect(moveOffice(s), isNotNull); // the luxury office needs ฿40M
    s.money = 40000000;
    expect(moveOffice(s), isNull);
    expect(s.maxStaff, 8);
    expect(moveOffice(s), isNotNull);
    expect(GameState.fromJson(s.toJson()).officeLevel, 2);
  });

  test('pricier job ads bring better applicants', () {
    final s = GameState.newGame('Test Co.')..money = 10000000;
    final r = Random(3);
    final paper = recruitChannels.firstWhere((c) => c.id == 'newspaper');
    final (cheap, e1) = placeAd(s, paper, r);
    expect(e1, isNull);
    expect(cheap.length, 3);
    for (final w in cheap) {
      expect(w.level, inInclusiveRange(paper.minLevel, paper.maxLevel));
    }
    expect(s.money, 10000000 - paper.cost);
    final best = recruitChannels.firstWhere((c) => c.id == 'institute');
    expect(best.cost, 1000000);
    expect(best.minLevel, greaterThan(paper.maxLevel));
    expect(hire(s, cheap.first), isNull);
    expect(s.workers.length, 4);
    // every channel is open from the first year
    expect(recruitChannels.every((c) => c.fromYear <= 1960), isTrue);
  });

  test('the Milky Way brings famous staff', () {
    final s = GameState.newGame('Test Co.')..money = 50000000;
    final mw = recruitChannels.firstWhere((c) => c.id == milkyWay);
    final (stars, e) = placeAd(s, mw, Random(5));
    expect(e, isNull);
    expect(stars.length, 3);
    final names = famousStaff.map((f) => f.name).toSet();
    for (final w in stars) {
      expect(names.contains(w.name), isTrue);
    }
  });

  test('research takes months and finishes on its own', () {
    final s = GameState.newGame('Test Co.')..research = 999;
    final zoom = researchById('tripod');
    expect(zoom.months, inInclusiveRange(6, 18));
    expect(startResearch(s, zoom), isNull);
    expect(startResearch(s, researchById('zoom')), isNotNull); // one at a time
    expect(s.unlocked.contains('tripod'), isFalse);
    final r = Random(1);
    String? done;
    for (var d = 0; d < zoom.months * daysPerMonth && done == null; d++) {
      done = simulateDay(s, r).researchDone;
    }
    expect(done, 'tripod');
    expect(s.unlocked.contains('tripod'), isTrue);
    expect(s.researching, isNull);
  });

  test('Hall of Fame products get one sequel with the next model name', () {
    expect(nextModelName('SR-1'), 'SR-2');
    expect(nextModelName('SR-9'), 'SR-10');
    expect(nextModelName('D10'), 'D11');
    expect(nextModelName('50mm f/1.8'), '50mm f/1.8 Mk2');
    expect(nextModelName('50mm f/1.8 Mk2'), '50mm f/1.8 Mk3');
    expect(nextModelName('35-70mm'), '35-70mm Mk2');
    final s = GameState.newGame('Test Co.');
    s.released.add(Released(name: 'Saeng SR-1', score: hallOfFameScore, brand: 'Saeng', model: 'SR-1'));
    s.released.add(Released(name: 'Saeng X', score: hallOfFameScore - 1));
    expect(s.released[0].canMakeSequel, isTrue);
    expect(s.released[1].canMakeSequel, isFalse);
    startProject(s, Project(typeId: 'slr', theme: 'กีฬา', brand: 'Saeng', model: 'SR-1 II', sequelOf: 'Saeng SR-1'));
    expect(s.released[0].canMakeSequel, isFalse);
  });

  test('repair jobs pay on time, pay a little when late, and never overlap a project', () {
    final s = GameState.newGame('Test Co.');
    final offers = repairOffersFor(s);
    expect(offers.length, repairOffers);
    expect(repairOffersFor(s).map((o) => o.title).toList(), offers.map((o) => o.title).toList()); // same all month

    final easy = RepairJob(title: 'A', client: 'B', stat: Stat.optic, work: 10, weeks: 2, pay: 20000);
    expect(startJob(s, easy), isNull);
    expect(startProject(s, Project(typeId: 'slr', theme: 'กีฬา', brand: 'B', model: 'M')), isNotNull);
    final money = s.money;
    final r = Random(2);
    RepairResult? done;
    for (var d = 0; d < 14 && done == null; d++) {
      done = simulateDay(s, r).jobDone;
    }
    expect(done!.onTime, isTrue);
    expect(s.money, money + 20000);
    expect(s.job, isNull);
    expect(s.jobsDone, 1);

    final hard = RepairJob(title: 'C', client: 'D', stat: Stat.optic, work: 100000, weeks: 1, pay: 50000);
    startJob(s, hard);
    for (var d = 0; d < 7 && (done = simulateDay(s, r).jobDone) == null; d++) {}
    expect(done!.onTime, isFalse);
    expect(done.paid, lessThan(50000 * repairLatePay));
    expect(s.jobsDone, 1);

    final saved = GameState.newGame('X')..job = RepairJob(title: 'E', client: 'F', stat: Stat.design, work: 90, weeks: 9, pay: 30000);
    saved.job!.done = 40;
    final back = GameState.fromJson(saved.toJson());
    expect(back.job!.done, 40);
    expect(back.job!.stat, Stat.design);
    expect(back.job!.weeks, 9);
    expect(back.job!.weeksLeft, 9);
  });

  test('only staff sitting at their own desk work', () {
    final s = GameState.newGame('Test Co.');
    startProject(s, Project(typeId: 'slr', theme: 'กีฬา', brand: 'B', model: 'M'));
    s.notAtDesk = {0, 1, 2}; // everyone still walking in
    final e = simulateDay(s, Random(1));
    expect(e.gains, isEmpty);
    expect(s.project!.progress, 0);
    expect(e.stalled, isFalse); // they are in the office, just not seated yet
    expect(s.workers[0].energy, 100);
    s.notAtDesk = {1};
    final r = Random(1);
    final gains = [for (var d = 0; d < 40; d++) ...simulateDay(s, r).gains]; // a point now and then
    expect(gains.map((g) => g.worker).toSet().contains(1), isFalse);
    expect(gains, isNotEmpty);
    expect(gains.every((g) => g.amount == dailyPoints), isTrue);
  });

  test('letting staff go and replacing them keeps the project leads right', () {
    final s = GameState.newGame('Test Co.');
    startProject(s, Project(typeId: 'slr', theme: 'กีฬา', brand: 'B', model: 'M'));
    final p = s.project!
      ..progress = 30 // phase 1
      ..phaseLeads[0] = 2
      ..phaseLeads[1] = 1;
    final money = s.money;
    final pay = severancePay(s.workers[0]);
    final third = s.workers[2];
    expect(fireWorker(s, 0), isNull);
    expect(s.money, money - pay);
    expect(s.workers.length, 2);
    expect(identical(s.workers[1], third), isTrue);
    expect(p.phaseLeads[0], 1); // moved up with them
    expect(p.lead, 0);

    final newcomer = Worker.random(Random(2), 'design', 3, name: 'คนใหม่');
    expect(replaceWorker(s, 0, newcomer), isNull);
    expect(s.workers[0].name, 'คนใหม่');
    expect(p.lead, isNull); // their lead left: pick a new one
    expect(leadCandidates(s), isNot(contains(1))); // led phase 0 already

    expect(fireWorker(s, 1), isNull);
    expect(p.phaseLeads[0], -1); // that phase's lead is gone, still counts as used
    expect(fireWorker(s, 0), isNotNull); // can't let the last person go
  });

  test('film rolls sell for exactly 3 years', () {
    final r = Released(name: 'Color 200', score: 30, typeId: 'film', profitPerUnit: 40, demand: 5000, onSale: true, floor: 1500);
    final random = Random(3);
    for (var m = 0; m < 35; m++) {
      sellOneMonth([r], random);
    }
    expect(r.onSale, isTrue); // never drops off early
    expect(r.demand, 1500);
    expect(sellOneMonth([r], random).single.endedNow, isTrue);
    expect(r.onSale, isFalse);
    expect(r.months, filmMonthsOnSale);
    expect(r.evergreen, isTrue);
    // steady: no fade, months go up and down around the same level
    final h = r.history;
    final firstYear = h.take(12).fold(0, (a, b) => a + b), lastYear = h.skip(24).fold(0, (a, b) => a + b);
    expect((lastYear / firstYear - 1).abs() < 0.25, isTrue);
    var ups = 0;
    for (var i = 1; i < h.length; i++) {
      if (h[i] > h[i - 1]) ups++;
    }
    expect(ups, greaterThan(8)); // not a falling line
  });

  test('film specs: cine film only in 35mm with 250D/500T, stills get 160-800', () {
    final s = GameState.newGame('Test Co.')..day = daysPerYear * 20;
    final film = productTypeById('film');
    final picks = defaultSpecs(s, film);
    expect(picks['format'], ['35']);
    picks['kind'] = ['cine'];
    fixSpecs(s, film, picks);
    expect(picks['iso'], ['250d']);
    expect(specModelHint('film', picks), 'Cine 250D');
    picks['format'] = ['120'];
    fixSpecs(s, film, picks);
    expect(picks['kind'], isNot(contains('cine'))); // no 120 cine film
    expect(['160', '200', '400', '800'], contains(picks['iso']!.first));
    expect(specModelHint('film', {'format': ['120'], 'kind': ['bw'], 'iso': ['400']}), 'Pan 400 120');
  });

  test('specs change cost, profit, review and points', () {
    final s = GameState.newGame('Test Co.')..day = daysPerYear * 30;
    final specs = {'focal': ['300'], 'mount': ['bayonet'], 'color': ['white'], 'weight': ['normal'], 'features': ['fast']};
    expect(projectCost('tele', specs), productTypeById('tele').cost + 20000 + 10000 + 5000 + 20000);
    expect(specProfit('tele', specs), 500 + 600);
    expect(specReview('tele', specs, 'กีฬา'), greaterThan(specReview('tele', specs, 'อีเวนต์')));
    expect(specStatMult('tele', specs, Stat.optic), 1.15);
    expect(specModelHint('tele', specs), '300mm');
    final p = Project(typeId: 'tele', theme: 'กีฬา', brand: 'B', model: 'M', specs: specs);
    final money = s.money;
    expect(startProject(s, p), isNull);
    expect(s.money, money - projectCost('tele', specs, year: s.year));
    expect(projectCost('tele', specs, year: s.year), greaterThan(projectCost('tele', specs))); // budgets grow with the years
    // camera-only features never show up on film cameras
    final slr = productTypeById('slr');
    final wifi = specGroupsFor(slr).firstWhere((g) => g.id == 'features').option('wifi');
    expect(optionFits(slr, wifi, {}), isFalse);
    expect(optionFits(productTypeById('dslr'), wifi, {}), isTrue);
  });

  test('cameras and lenses with the same mount sell better together', () {
    final s = GameState.newGame('Test Co.');
    final cam = Released(name: 'A', score: 30, typeId: 'slr', onSale: true, specs: {'mount': ['bayonet']});
    s.released.add(cam);
    expect(mountBoost(s, cam), 1.0);
    s.released.add(Released(name: 'B', score: 30, typeId: 'lens50', onSale: true, specs: {'mount': ['bayonet']}));
    s.released.add(Released(name: 'C', score: 30, typeId: 'tele', onSale: true, specs: {'mount': ['screw']}));
    s.released.add(Released(name: 'D', score: 30, typeId: 'rf', onSale: true, specs: {'mount': ['bayonet']}));
    expect(mountBoost(s, cam), 1 + mountSynergyPerProduct); // only the bayonet lens counts
  });

  test('the Andromeda Galaxy sends special characters with huge stats', () {
    final s = GameState.newGame('Test Co.')..money = 100000000;
    final galaxy = recruitChannels.firstWhere((c) => c.id == andromeda);
    final (aliens, err) = placeAd(s, galaxy, Random(1));
    expect(err, isNull);
    expect(aliens.length, 3);
    expect(s.money, 100000000 - galaxy.cost);
    for (final w in aliens) {
      expect(w.special, isNotNull);
      expect(w.stats.values.reduce(max), greaterThanOrEqualTo(65));
      expect(w.salary, greaterThan(specialSalary));
    }
    expect(aliens.map((w) => w.special).toSet().length, 3);
    expect(hire(s, aliens.first), isNull);
    final back = GameState.fromJson(s.toJson());
    expect(back.workers.last.special, aliens.first.special);
    expect(back.workers.first.special, isNull);
    // never offered twice
    for (var k = 0; k < 10; k++) {
      final (more, _) = placeAd(s, galaxy, Random(k));
      expect(more.any((w) => w.special == aliens.first.special), isFalse);
    }
  });

  test('awards: 4 entrants, judges score 0-10, top 3 get medals', () {
    final s = GameState.newGame('Test Co.');
    s.released.add(Released(name: 'Saeng SR-1', score: 39, typeId: 'slr', year: startYear,
        ratings: {Stat.optic: 9.5, Stat.design: 9.5, Stat.usability: 9.5, Stat.durability: 9.5}));
    final cats = yearAwards(s, startYear, Random(4));
    // camera of the year + the four stat awards
    expect(cats.map((c) => c.award.id).toSet(), {'camera', 'optic', 'design', 'usability', 'durability'});
    for (final c in cats) {
      expect(c.nominees.length, 4);
      expect(c.nominees.where((n) => n.ours).length, 1);
      expect(c.places.toSet(), {1, 2, 3, 4});
      for (final n in c.nominees) {
        expect(n.scores.length, awardJudges);
        for (final x in n.scores) {
          expect(x, inInclusiveRange(0, 10));
        }
      }
      // places follow the totals
      final first = c.nominees[c.winner];
      expect(c.nominees.every((n) => n.total <= first.total), isTrue);
    }
    final p = s.released.single;
    final top3 = cats.where((c) => c.ourPlace <= 3).length;
    expect(p.medals.length, top3);
    if (top3 > 0) expect(p.bestMedal, inInclusiveRange(1, 3));
    final back = Released.fromJson(p.toJson());
    expect(back.medals.length, p.medals.length);
    expect((back.rating(Stat.design) - 9.5).abs() < 0.01, isTrue);
    // older saves without ratings use the average review
    expect(Released(name: 'Old', score: 28).rating(Stat.optic), 7);
  });

  test('expo: visitors decide the winner and show names change every year', () {
    final s = GameState.newGame('Test Co.')..money = 10000000;
    final res = runExpo(s, 1, [0], Random(9));
    expect(res.entries.length, 5);
    expect((res.totalVisitors - expoCrowd(1, s.year)).abs() <= 5, isTrue);
    expect(res.ranking.first.visitors, greaterThanOrEqualTo(res.ranking.last.visitors));
    expect(res.ranking[res.place].ours, isTrue);
    expect(expoEventNames(1960), expoEventNames(1960));
    expect(expoEventNames(1960).length, 3);
    final names = {for (var y = 1960; y < 1970; y++) expoEventNames(y).first};
    expect(names.length, greaterThan(3));
  });

  test('trophy badges unlock once and are saved', () {
    final s = GameState.newGame('Test Co.');
    expect(checkAchievements(s), isEmpty);
    s.released.add(Released(name: 'Saeng SR-1', score: 40, typeId: 'slr'));
    final fresh = checkAchievements(s).map((a) => a.id).toSet();
    expect(fresh.containsAll(['first_product', 'hof_1', 'perfect']), isTrue);
    expect(checkAchievements(s), isEmpty); // never twice
    final back = GameState.fromJson(s.toJson());
    expect(back.achievements.keys.toSet(), s.achievements.keys.toSet());
    expect(badgeOrder(back).take(3).every((a) => back.achievements.containsKey(a.id)), isTrue);
    expect(achievements.length, greaterThanOrEqualTo(18));
    expect(achievements.map((a) => a.id).toSet().length, achievements.length);
  });

  test('products sell every month and fade off the market', () {
    final r = Released(name: 'A', score: 30, profitPerUnit: 100, demand: launchDemand(30, 0, 0), onSale: true);
    final random = Random(7);
    var months = 0;
    while (r.onSale && months < 100) {
      final sale = sellOneMonth([r], random).single;
      expect(sale.revenue, sale.units * 100);
      months++;
    }
    expect(r.onSale, isFalse);
    expect(r.months, months);
    expect(r.unitsSold, r.history.fold(0, (a, b) => a + b));
    expect(months, lessThanOrEqualTo(maxMonthsOnSale));

    // A hit still leaves after 2 years.
    final hit = Released(name: 'B', score: 40, profitPerUnit: 100, demand: 1e9, onSale: true);
    for (var m = 0; m < maxMonthsOnSale; m++) {
      sellOneMonth([hit], random);
    }
    expect(hit.onSale, isFalse);
    expect(hit.months, 24);
  });

  test('better reviews keep selling for longer', () {
    expect(monthlyKeep(36), greaterThan(monthlyKeep(16)));
  });

  test('the market changes with the eras', () {
    expect(marketFactor('slr', 1970), 1.0);
    expect(marketFactor('slr', 2005), lessThan(1.0)); // digital took over
    expect(marketFactor('slr', 2018), greaterThan(marketFactor('slr', 2005))); // film revival
    expect(marketFactor('compact', 2012), lessThan(0.5)); // phones
    expect(marketFactor('flash', 2012), 1.0);
  });

  test('research gates products', () {
    final s = GameState.newGame('Test Co.');
    expect(isAvailable(s, productTypeById('slr')), isTrue);
    expect(isAvailable(s, productTypeById('zoom')), isFalse);
    s.unlocked.add('zoom');
    expect(isAvailable(s, productTypeById('zoom')), isTrue);
    for (final t in productTypes) {
      if (t.research != null) expect(researchItems.any((r) => r.id == t.research), isTrue, reason: t.id);
    }
  });

  test('combo level grows with use and caps at 5', () {
    final s = GameState.newGame('Test Co.');
    expect(s.comboLevel('slr', 'กีฬา'), 1);
    s.comboUses['slr|กีฬา'] = 10;
    expect(s.comboLevel('slr', 'กีฬา'), 5);
    expect(comboLevelBonus(5), greaterThan(comboLevelBonus(1)));
  });

  test('the owner is saved with the company', () {
    final look = OwnerLook.forGender(Gender.female)
      ..hairColor = 3
      ..shoes = 2;
    final s = GameState.newGame('Test Co.', ownerName: 'เบนซ์', owner: look);
    final back = GameState.fromJson(s.toJson());
    expect(back.ownerName, 'เบนซ์');
    expect(back.owner.gender, Gender.female);
    expect(back.owner.hairColor, 3);
    expect(back.owner.shoes, 2);
  });

  test('older saves without an owner still load', () {
    final json = GameState.newGame('Old Co.').toJson()
      ..remove('owner')
      ..remove('ownerName');
    final back = GameState.fromJson(json);
    expect(back.ownerName, isNotEmpty);
    expect(back.owner.gender, Gender.male);
  });

  test('random owner looks stay inside the part lists', () {
    final r = Random(9);
    for (var i = 0; i < 50; i++) {
      final l = OwnerLook.random(r);
      expect(l.hair, lessThan(ownerHair.length));
      expect(l.top, lessThan(ownerTops.length));
      expect(l.bottom, lessThan(ownerBottoms.length));
      expect(l.shoes, lessThan(ownerShoes.length));
      expect(l.topColor, lessThan(ownerClothColors.length));
    }
  });

  test('owner layers are all 16 pixels wide and fit in 32 rows', () {
    final layers = <OwnerLayer>[
      ownerBody,
      ownerFaceMale,
      ownerFaceFemale,
      for (final h in ownerHair) ...[h.front, if (h.back != null) h.back!],
      for (final p in [...ownerTops, ...ownerBottoms, ...ownerShoes]) p.layer,
    ];
    for (final l in layers) {
      expect(l.top + l.rows.length, lessThanOrEqualTo(ownerH));
      for (final row in l.rows) {
        expect(row.length, ownerW);
      }
    }
  });

  test('rank grows with fans', () {
    expect(rankIndexForFans(0), 0);
    expect(rankIndexForFans(1999), 0);
    expect(rankIndexForFans(2000), 1);
    expect(rankIndexForFans(30000), 3);
    expect(rankIndexForFans(999999), ranks.length - 2);
    expect(rankIndexForFans(1000000), ranks.length - 1); // Very Big needs a million fans
    expect(ranks.last, 'Very Big');
  });

  test('points past what reviewers expect come slower (no easy 999)', () {
    final p = Project(typeId: 'slr', theme: 'กีฬา', brand: 'B', model: 'M');
    expect(addPoints(p, Stat.optic, 200, expected: 300), 200); // below: full rate
    final second = addPoints(p, Stat.optic, 200, expected: 300); // 100 full, then slower
    expect(second > 130 && second < 200, true);
    p.points[Stat.design] = 0;
    final huge = addPoints(p, Stat.design, 1500, expected: 300); // a superstar's push
    expect(huge < 300 * softCapMax, true); // a superstar push no longer maxes out
    expect(huge > 450, true);
    p.points[Stat.usability] = 0;
    // A 1978 zoom lens (reviewers expect ~542): a whole superstar team keeps pushing, never 999.
    for (var k = 0; k < 20; k++) {
      addPoints(p, Stat.usability, 2000, expected: 542, r: Random(k));
    }
    expect(p.points[Stat.usability]! < 542 * softCapMax, true);
    expect(p.points[Stat.usability]! < maxStatPoints, true);
    // Small gains near the cap still land now and then (so the work shows).
    p.points[Stat.durability] = 500;
    var landed = 0;
    for (var k = 0; k < 200; k++) {
      landed += addPoints(p, Stat.durability, 1, expected: 300, r: Random(k));
    }
    expect(landed > 0, true);
    final q = Project(typeId: 'slr', theme: 'กีฬา', brand: 'B', model: 'M');
    expect(addPoints(q, Stat.optic, 5000), maxStatPoints); // without expectations: plain cap
  });

  test('a used product name gets #2, #3', () {
    final s = GameState.newGame('T');
    expect(uniqueModelName(s, 'Saeng', 'SR-1'), 'SR-1');
    s.released.add(Released(name: 'Saeng SR-1', score: 30, brand: 'Saeng', model: 'SR-1'));
    expect(uniqueModelName(s, 'Saeng', 'SR-1'), 'SR-1 #2');
    s.released.add(Released(name: 'Saeng SR-1 #2', score: 30, brand: 'Saeng', model: 'SR-1 #2'));
    expect(uniqueModelName(s, 'Saeng', 'SR-1'), 'SR-1 #3');
    // the suggested name keeps a spec name and adds #2 instead of changing the number
    s.released.add(Released(name: 'E Color 200', score: 30, typeId: 'film', brand: 'E', model: 'Color 200'));
    final film = productTypeById('film');
    final sug = suggestedModelName(s, film, 'E', specs: {'iso': ['200'], 'kind': ['color'], 'format': ['35']});
    expect(sug.startsWith('Color 200') || !sug.contains('201'), isTrue);
    expect(s.released.any((r) => r.name == 'E $sug'), isFalse);
  });

  test('a lead with half their energy or less never catches fire', () {
    final s = GameState.newGame('T');
    s.project = Project(typeId: 'slr', theme: 'กีฬา', brand: 'B', model: 'M', phaseLeads: [0, null, null, null]);
    final r = Random(3);
    for (var d = 0; d < 400; d++) {
      s.workers[0].energy = 50; // tired: no boost
      s.workers[0].awayDays = 0;
      final e = simulateDay(s, r);
      expect(e.boostStart, isNull);
      if (s.project!.phase > 0) break;
    }
  });

  test('progress pops up at each worker\'s own pace: skilled people more often', () {
    expect(skillChance(20), greaterThan(skillChance(5)));
    final s = GameState.newGame('T');
    s.workers[0].stats[Stat.optic] = 30;
    s.workers[1].stats[Stat.optic] = 2;
    s.job = RepairJob(title: 'A', client: 'B', stat: Stat.optic, work: 100000, weeks: 30, pay: 1);
    final r = Random(9);
    final hits = <int, int>{};
    final sameDay = <bool>[];
    for (var d = 0; d < 140; d++) {
      for (final w in s.workers) {
        w.energy = 100;
      }
      final g = simulateDay(s, r).gains;
      for (final x in g) {
        hits[x.worker] = (hits[x.worker] ?? 0) + 1;
      }
      if (g.isNotEmpty) sameDay.add(g.length == s.workers.length);
    }
    expect(hits[0]!, greaterThan(hits[1] ?? 0)); // the skilled one shows up more often
    expect(sameDay.where((b) => b).length, lessThan(sameDay.length)); // not everyone at once
  });

  test('product points stop at 999 per stat; old saves are scaled down', () {
    final p = Project(typeId: 'slr', theme: 'กีฬา', brand: 'B', model: 'M');
    expect(addPoints(p, Stat.optic, 990), 990);
    expect(addPoints(p, Stat.optic, 50), maxStatPoints - 990);
    expect(p.points[Stat.optic], maxStatPoints);
    final old = p.toJson()..remove('pv');
    (old['points'] as Map)['design'] = 4000;
    final back = Project.fromJson(old);
    expect(back.points[Stat.design], 500);
    expect(Project.fromJson(p.toJson()).points[Stat.optic], maxStatPoints);
    p.progress = 100; // bug fixing: the stats are final
    expect(addPoints(p, Stat.design, 50), 0);
  });

  test('costs grow with the years and yearly profit is taxed', () {
    final s = GameState.newGame('T');
    final c0 = s.monthlyCosts;
    s.day = daysPerYear * 10;
    expect(s.monthlyCosts, greaterThan(c0));
    expect(costInflation(1970), 1 + 10 * costGrowthPerYear);
    // a year's profit is taxed at the year end
    final t = GameState.newGame('T')..day = daysPerYear - 1;
    t.yearProfit = 1000000;
    final m = t.money;
    final e = simulateDay(t, Random(1));
    final rep = e.month!;
    expect(rep.taxYear, 1960);
    expect(rep.tax, ((1000000 + rep.net) * profitTax / 1000).round() * 1000);
    expect(t.money, m + rep.net - rep.tax);
    expect(t.yearProfit, 0);
  });

  test('training costs 30 energy and sends an exhausted worker home', () {
    final s = GameState.newGame('T')..money = 10000000;
    final w = s.workers[0];
    w.energy = 80;
    expect(trainWorker(s, 0, Random(1)), isNull);
    expect((w.energy - 50).abs() < 0.001, isTrue);
    w.energy = 20;
    expect(trainWorker(s, 0, Random(1)), isNull);
    expect(w.present, isFalse);
    expect(trainWorker(s, 0, Random(1)), isNotNull); // can't train someone at home
  });

  test('film rolls are a 3-month, two-phase project scored on tone and character', () {
    expect(productTypeById('film').months, 3);
    final p = Project(typeId: 'film', theme: 'ท่องเที่ยว', brand: 'B', model: 'Color 200');
    expect(p.phaseCount, 2);
    expect(phasesFor('film').length, p.phaseCount);
    expect(phasesFor('film').map((ph) => ph.main).toList(), [Stat.optic, Stat.design]);
    for (final ph in phasesFor('film')) {
      expect(ph.stats.toSet(), {Stat.optic, Stat.design});
    }
    expect(productStats('film'), [Stat.optic, Stat.design]);
    lang = Lang.th;
    expect(statName('film', Stat.optic), 'โทนสี');
    expect(statName('film', Stat.design), 'เอกลักษณ์');
    lang = Lang.en;
    expect(statName('film', Stat.optic), 'Colour');
    final s = GameState.newGame('T')..project = p;
    p.phaseLeads[0] = 0;
    final r = Random(5);
    while (s.project != null && !s.project!.fixing) {
      s.workers.forEach((w) => w.energy = 100);
      if (simulateDay(s, r).projectDone) break;
    }
    expect(p.points[Stat.usability], 0);
    expect(p.points[Stat.durability], 0);
    expect(p.points[Stat.optic]! + p.points[Stat.design]!, greaterThan(0));
    expect(s.day, lessThanOrEqualTo(3 * daysPerMonth + 1));
  });

  test('each phase starts with a big push by staff or an outsider; everyday work adds 1 point', () {
    final s = GameState.newGame('T');
    expect(startProject(s, Project(typeId: 'slr', theme: 'กีฬา', brand: 'B', model: 'M')), isNull);
    final writers = proposalWriters(s);
    expect(writers.length, s.workers.length + 2);
    final staff = writers.first;
    final i = staff.worker!;
    final before = s.workers[i].energy;
    final p = s.project!;
    final res = writeProposal(s, staff, Random(2));
    expect(res.gains.keys.toSet(), phases[0].stats.toSet()); // only the phase's stats
    expect(res.gains.values.every((v) => v > 0), isTrue);
    expect(p.totalPoints, res.gains.values.reduce((a, b) => a + b));
    expect(p.hype, res.hype);
    expect(s.workers[i].energy, before - proposalEnergy);
    expect(p.lead, i); // staff who do the push lead the phase
    expect(p.phaseBy[0], staff.name);
    expect(p.phaseBy[0], staff.name);

    // Next phase: an outsider, for money, and no staff lead.
    p.progress = 30;
    expect(p.phasePicked, isFalse);
    expect(proposalWriters(s).where((w) => w.worker == i), isEmpty); // led an earlier phase
    final money = s.money;
    final outsider = proposalWriters(s).last;
    expect(outsider.cost, greaterThan(0));
    writeProposal(s, outsider, Random(2));
    expect(s.money, money - outsider.cost);
    expect(p.phasePicked, isTrue);
    expect(p.lead, isNull);
    expect(p.phaseBy[1], outsider.name);

    // Someone resting at home can do a phase from home: no energy, a longer rest.
    p.progress = 55;
    final home = proposalWriters(s).firstWhere((w) => w.worker != null);
    s.workers[home.worker!]
      ..energy = 0
      ..awayDays = 10;
    expect(proposalProblem(s, home), isNull);
    writeProposal(s, home, Random(4));
    expect(s.workers[home.worker!].awayDays, 10 + homePushDays);
    expect(s.workers[home.worker!].energy, 0);
    expect(p.lead, home.worker);

    // Everyday work only adds a point per worker a day (no boost).
    final pts = p.totalPoints;
    final e = simulateDay(s, Random(3));
    expect(e.gains.every((g) => g.amount == dailyPoints), isTrue);
    expect(p.totalPoints, pts + e.gains.length * dailyPoints);
  });

  test('hype raises first-month sales; ads and decorations cost money', () {
    expect(hypeDemand(0), 1.0);
    expect((hypeDemand(100) - (1 + hypeDemandPer100)).abs() < 1e-9, isTrue);
    final s = GameState.newGame('T')..money = 100000000;
    expect(buyAd(s, ads.first), isNotNull); // nothing in development
    s.project = Project(typeId: 'slr', theme: 'กีฬา', brand: 'B', model: 'M');
    final m = s.money;
    expect(buyAd(s, ads.first), isNull);
    expect(s.project!.hype, ads.first.hype);
    expect(s.money, m - shopPrice(ads.first.cost, s.year));
    expect(buyDecor(s, decorations.first), isNull);
    expect(buyDecor(s, decorations.first), isNotNull); // only once
    expect(s.decor, contains(decorations.first.id));
    final loaded = GameState.fromJson(s.toJson());
    expect(loaded.decor, s.decor);
    expect(loaded.project!.hype, s.project!.hype);
  });

  test('money items take money, idea items take idea points', () {
    final s = GameState.newGame('T')..money = 1000000;
    s.workers[0].energy = 10;
    final bento = moneyItems.firstWhere((i) => i.id == 'bento');
    expect(useItem(s, bento, 0), isNull);
    expect(s.workers[0].energy, 70);
    expect(s.money, 1000000 - itemCost(s, bento));
    expect(useItem(s, items.first, 0), isNotNull); // no idea points yet
  });

  test('our best seller gets a place in the top 20 chart', () {
    final s = GameState.newGame('T');
    expect(bestSeller(s), isNull);
    final big = Released(name: 'A', score: 38, profitPerUnit: 1000, onSale: true, history: [100000]);
    final small = Released(name: 'B', score: 10, profitPerUnit: 1000, onSale: true, history: [5]);
    s.released.addAll([small, big]);
    expect(bestSeller(s), big);
    expect(salesRank(s, big), 1);
    expect(salesRank(s, small), greaterThan(1));
  });

  test('pricier decorations add their bonus and need a big enough office', () {
    final s = GameState.newGame('Test Co.');
    expect(decorations.length, 25);
    expect(decorBonus(s, 'points'), 0.0);
    final robot = decorations.firstWhere((d) => d.id == 'robot');
    s.money = 1000000000;
    expect(buyDecor(s, robot) != null, true); // the small office has no room for it
    s.officeLevel = 2;
    expect(buyDecor(s, robot), isNull);
    expect(decorBonus(s, 'points'), 0.05);
    final arcade = decorations.firstWhere((d) => d.id == 'arcade');
    expect(buyDecor(s, arcade), isNull);
    expect(restDaysFor(s), (restDays * 0.9).round());
  });

  test('our own staff can do a phase even when money is below zero (they are free)', () {
    final s = GameState.newGame('T');
    expect(startProject(s, Project(typeId: 'flash', theme: 'กีฬา', brand: 'B', model: 'M')), isNull);
    s.money = -70000;
    final writers = proposalWriters(s);
    final staff = writers.firstWhere((w) => w.worker != null);
    expect(proposalProblem(s, staff), isNull);
    expect(proposalProblem(s, writers.firstWhere((w) => w.worker == null)) != null, true);
  });

  test('pricier job ad channels find clearly stronger people; famous below Andromeda', () {
    double avgMain(String channel) {
      final c = recruitChannels.firstWhere((c) => c.id == channel);
      var sum = 0.0, n = 0;
      for (var k = 0; k < 40; k++) {
        final s = GameState.newGame('T')..money = 100000000;
        final (people, err) = placeAd(s, c, Random(k));
        expect(err, isNull);
        for (final w in people) {
          sum += w.stats[w.job.main]!;
          n++;
        }
      }
      return sum / n;
    }
    final paper = avgMain('newspaper'), agency = avgMain('agency'), institute = avgMain('institute'), famous = avgMain(milkyWay);
    expect(agency > paper * 1.5, true);
    expect(institute > agency * 1.5, true);
    expect(famous > institute * 1.2, true);
    expect(famous < 75, true); // Andromeda characters have 75-95
  });

  test('a launched product keeps its points, reviews, bugs, hype and team (and saves them)', () {
    final s = GameState.newGame('T');
    expect(startProject(s, Project(typeId: 'flash', theme: 'กีฬา', brand: 'B', model: 'M')), isNull);
    final p = s.project!;
    p.points[Stat.optic] = 120;
    p.points[Stat.design] = 80;
    p.defects = 3;
    p.hype = 40;
    p.phaseLeads[0] = 0;
    p.phaseLeads[1] = -1;
    p.phaseBy[1] = 'นักเขียนฟรีแลนซ์';
    final review = reviewProject(s, Random(1));
    final r = launchProduct(s, review);
    expect(r.points[Stat.optic], 120);
    expect(r.reviews, review.scores);
    expect(r.bugs, 3);
    expect(r.hype, 40);
    expect(r.team[0], s.workers[0].rawName);
    expect(r.team[1], 'นักเขียนฟรีแลนซ์');
    final back = Released.fromJson(r.toJson());
    expect(back.points[Stat.design], 80);
    expect(back.reviews, review.scores);
    expect(back.team.length, 4);
    expect(back.bugs, 3);
    // an old save without them still loads
    final old = Released.fromJson({'name': 'X', 'score': 20});
    expect(old.points.isEmpty && old.reviews.isEmpty && old.bugs == -1, true);
  });

  test('9 photography themes; old saves move to the new theme names', () {
    expect(themes.length, 9);
    for (final t in productTypes) {
      expect(themes.any((th) => comboFit(t.id, th) == 3), true, reason: '${t.id} needs a great theme');
    }
    for (final th in themes) {
      expect(productTypes.any((t) => comboFit(t.id, th) == 3), true, reason: '$th needs a great product');
    }
    final s = GameState.newGame('T');
    s.released.add(Released(name: 'A', score: 30, typeId: 'slr', theme: 'ข่าว'));
    s.comboUses['slr|งานแต่ง'] = 2;
    s.comboUses['slr|อีเวนต์'] = 1;
    s.comboUses['rf|สตรีทโฟโต้'] = 3;
    final back = GameState.fromJson(s.toJson());
    expect(back.released.first.theme, 'กีฬา');
    expect(back.comboUses['slr|อีเวนต์'], 3);
    expect(back.comboUses['rf|สตรีท'], 3);
    expect(back.comboUses.containsKey('slr|งานแต่ง'), false);
  });

  test('a product with every stat at 999 is a Hall of Fame product', () {
    final s = GameState.newGame('T')..day = (1987 - startYear) * daysPerYear;
    expect(startProject(s, Project(typeId: 'zoom', theme: 'วิวทิวทัศน์', brand: 'B', model: 'M')), isNull);
    final p = s.project!;
    for (final st in Stat.values) {
      p.points[st] = maxStatPoints;
    }
    for (var k = 0; k < 20; k++) {
      expect(reviewProject(s, Random(k)).total >= hallOfFameScore, true);
    }
    // meeting expectations is still a middling product
    final per = expectedPerStat(s, p);
    final q = reviewQuality(per.round(), per);
    expect(q > 5.5 && q < 6.5, true);
  });

  test('film and accessories reach the same ceiling as cameras (999 late in the game)', () {
    final s = GameState.newGame('T')
      ..day = (2000 - startYear) * daysPerYear
      ..money = 100000000;
    s.unlocked.add('zoom');
    final ceilings = <int>[];
    for (final id in ['film', 'flash', 'slr', 'zoom']) {
      s.project = null;
      expect(startProject(s, Project(typeId: id, theme: 'ท่องเที่ยว', brand: 'B', model: id)), isNull);
      ceilings.add(statCeiling(s, s.project!));
    }
    expect(ceilings.toSet().length, 1);
    expect(ceilings.first, maxStatPoints);
  });

  test('specs make sense for the product: classic film bodies get no AF, IS or weather sealing', () {
    Set<String> features(String id) {
      final t = productTypeById(id);
      final g = specGroupsFor(t).where((g) => g.id == 'features');
      if (g.isEmpty) return {};
      return {for (final o in g.first.options) if (optionFits(t, o, {})) o.id};
    }
    for (final id in ['slr', 'rf', 'tlr', 'medium']) {
      expect(features(id).intersection({'af', 'ibis', 'weather', 'video4k', 'wifi'}), isEmpty, reason: id);
    }
    expect(features('slr').containsAll(['motor', 'prism', 'meter']), true, reason: 'slr');
    expect(features('dslr').containsAll(['af', 'ibis', 'weather']), true, reason: 'dslr');
    expect(features('dslr').contains('meter'), false);
    // the waterproof compact films no video; the action camera does
    expect(features('action').contains('video4k'), false);
    expect(features('actioncam').containsAll(['video4k', 'mounts']), true, reason: 'actioncam');
    // a macro lens doesn't offer "macro" again
    expect(features('macro').contains('macro'), false);
  });
}

