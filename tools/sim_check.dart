// Headless balance check: an auto-player runs the real game rules for many years and prints
// a yearly summary. Run from the project folder:  dart run tools/sim_check.dart [years] [seed]
// (works with plain Dart because lib/game_state.dart, catalog.dart and sim.dart don't use Flutter)
import 'dart:math';

import 'package:notthatbigcamera/catalog.dart';
import 'package:notthatbigcamera/game_state.dart';
import 'package:notthatbigcamera/sim.dart';
import 'package:notthatbigcamera/specs.dart';

void main(List<String> args) {
  final years = args.isNotEmpty ? int.parse(args[0]) : 30;
  final seed = args.length > 1 ? int.parse(args[1]) : 1;
  final r = Random(seed);
  final s = GameState.newGame('Bot Co.');
  var model = 1;
  var lastYear = s.year;
  final yearScores = <int>[];
  var challenges = 0, wins = 0, bugsFixed = 0, itemsBought = 0;

  print('year  money        staff fans    made  avgScore  HoF  trophies  office research');
  while (s.year < startYear + years) {
    // Start something when idle: cheap accessories until there's money for a big project.
    // Short of money: take the easiest repair job instead of risking a product (like a careful player).
    if (s.project == null && s.job == null && s.money < s.monthlyCosts * 6) {
      final offers = repairOffersFor(s);
      startJob(s, offers.firstWhere((o) => repairDifficulty(s, o) == 1, orElse: () => offers.first));
    }
    if (s.project == null && s.job == null) {
      final open = productTypes.where((t) => isAvailable(s, t)).toList();
      final big = open.where((t) => t.category != catAccessory).toList();
      final runway = s.monthlyCosts * 20;
      ProductType pick;
      final sequel = s.released.where((p) => p.canMakeSequel).toList();
      if (sequel.isNotEmpty && s.money > productTypeById(sequel.first.typeId).cost + runway) {
        pick = productTypeById(sequel.first.typeId);
      } else if (s.money > runway + 300000 && big.isNotEmpty) {
        pick = big[r.nextInt(big.length)];
      } else {
        pick = model.isEven ? productTypeById('film') : open.firstWhere((t) => t.category == catAccessory);
      }
      final theme = themes.firstWhere((th) => comboFit(pick.id, th) == 3, orElse: () => themes.first);
      final seq = sequel.isNotEmpty && sequel.first.typeId == pick.id ? sequel.first : null;
      startProject(
          s,
          Project(
              typeId: pick.id,
              theme: seq?.theme ?? theme,
              brand: 'Bot',
              model: seq == null ? 'M${model++}' : nextModelName(seq.model),
              sequelOf: seq?.name,
              specs: defaultSpecs(s, pick)));
    }
    final p = s.project;
    if (p != null && !p.fixing && !p.phasePicked) {
      // The phase push: the best staff member who is in (they come first), or the cheapest outsider.
      final ok = proposalWriters(s).where((w) => proposalProblem(s, w) == null).toList();
      if (ok.isNotEmpty) writeProposal(s, ok.first, r);
    }

    final e = simulateDay(s, r);

    final ch = e.challenger;
    if (ch != null && s.project != null) {
      final offer = challengeFor(s, ch);
      if (offer.chance >= 50) {
        challenges++;
        if (resolveChallenge(s, offer, r).success) wins++;
      }
    }
    if (e.projectDone) {
      bugsFixed += s.project!.fixed;
      final review = reviewProject(s, r);
      yearScores.add(review.total);
      launchProduct(s, review);
    }
    if (s.researching == null) {
      for (final item in researchItems) {
        if (startResearch(s, item) == null) break;
      }
    }
    if (e.expo && s.money > 1500000) {
      final staff = leadCandidates(s).take(2).toList();
      runExpo(s, 0, staff, r);
    }
    // Spend idea points: food for whoever is weakest in the next phase's stats.
    while (s.ideaPoints >= 10) {
      final w = r.nextInt(s.workers.length);
      final food = items.where((i) => i.kind == ItemKind.stats && i.cost == 10).toList()[r.nextInt(4)];
      if (useItem(s, food, w) != null) break;
      itemsBought++;
    }
    if (e.officeOffer != null) moveOffice(s);
    final ay = e.awardsYear;
    if (ay != null) cameraOfTheYear(s, ay, r);
    if (s.workers.length < s.maxStaff && s.money > 3000000 && s.month == 1 && s.day % daysPerMonth == 1) {
      final channel = openChannels(s).lastWhere((c) => c.cost < s.money / 10, orElse: () => recruitChannels.first);
      final (applicants, err) = placeAd(s, channel, r);
      if (err == null) {
        applicants.sort((a, b) => b.level.compareTo(a.level));
        hire(s, applicants.first);
      }
    }
    if (s.debtMonths >= bankruptAfterMonths) {
      print('BANKRUPT in ${s.year} month ${s.month}');
      break;
    }

    if (s.year != lastYear) {
      final avg = yearScores.isEmpty ? '-' : (yearScores.reduce((a, b) => a + b) / yearScores.length).toStringAsFixed(1);
      print('${lastYear}  ${baht(s.money).padRight(12)} ${s.workers.length}     ${s.fans.toString().padRight(7)} '
          '${yearScores.length.toString().padRight(5)} ${avg.padRight(9)} ${s.released.where((r) => r.hallOfFame).length.toString().padRight(4)} '
          '${s.trophies.length.toString().padRight(9)} ${s.officeLevel}      ${s.unlocked.join(",")}');
      yearScores.clear();
      lastYear = s.year;
    }
  }
  print('challenges accepted $challenges, won $wins · bugs fixed $bugsFixed · items bought $itemsBought');
}
