// Trophy badges: fixed goals that unlock once (shown as a badge grid on the company screen).

import 'dart:math';

import 'catalog.dart';
import 'game_state.dart';
import 'lang.dart';

/// Badge rim colour, from easy to hard.
enum BadgeTier { bronze, silver, gold, platinum }

class Achievement {
  const Achievement(this.id, this.th, this.en, this.descTh, this.descEn, this.glyph, this.tier, this.done);
  final String id;
  final String th;
  final String en;
  final String descTh;
  final String descEn;
  final String glyph; // picture in the middle of the badge (see `badgeGlyphs` in trophy_widgets.dart)
  final BadgeTier tier;
  final bool Function(GameState s) done;

  String get title => tr(th, en);
  String get description => tr(descTh, descEn);
}

int _launched(GameState s, String category) =>
    s.released.where((r) => productTypeById(r.typeId).category == category).length;

Iterable<Medal> _medals(GameState s) => s.released.expand((r) => r.medals);

bool _wonAward(GameState s, String award) => _medals(s).any((m) => m.award == award && m.place == 1);

bool _famousOnStaff(GameState s) => s.workers.any((w) => famousOf(w) != null);

final List<Achievement> achievements = [
  // Products
  Achievement('first_product', 'ก้าวแรก', 'First Steps', 'วางขายสินค้าชิ้นแรก', 'Launch your first product', 'camera',
      BadgeTier.bronze, (s) => s.released.isNotEmpty),
  Achievement('first_lens', 'เลนส์ตัวแรก', 'First Lens', 'วางขายเลนส์ตัวแรก', 'Launch your first lens', 'lens',
      BadgeTier.bronze, (s) => _launched(s, catLens) > 0),
  Achievement('first_film', 'ฟิล์มม้วนแรก', 'First Roll', 'วางขายฟิล์มม้วนแรก', 'Launch your first film', 'film',
      BadgeTier.bronze, (s) => _launched(s, catFilm) > 0),
  Achievement('first_accessory', 'ของแต่งชิ้นแรก', 'First Gadget', 'วางขายอุปกรณ์เสริมชิ้นแรก',
      'Launch your first accessory', 'flash', BadgeTier.bronze, (s) => _launched(s, catAccessory) > 0),
  Achievement('products_10', 'นักผลิตตัวยง', 'Busy Maker', 'วางขายสินค้าครบ 10 ชิ้น', 'Launch 10 products', 'box',
      BadgeTier.silver, (s) => s.released.length >= 10),
  Achievement('products_50', 'โรงงานเต็มสูบ', 'Full Steam Factory', 'วางขายสินค้าครบ 50 ชิ้น', 'Launch 50 products',
      'factory', BadgeTier.gold, (s) => s.released.length >= 50),
  Achievement('sequel', 'ภาคต่อสุดปัง', 'The Sequel', 'สร้างภาคต่อของสินค้า Hall of Fame', 'Make a follow-up to a Hall of Fame product',
      'two', BadgeTier.silver, (s) => s.released.any((r) => r.sequelMade)),
  Achievement('hof_1', 'หอเกียรติยศ', 'Hall of Fame', 'สินค้าได้คะแนนรีวิว $hallOfFameScore ขึ้นไป',
      'A product scores $hallOfFameScore or more', 'star', BadgeTier.gold, (s) => s.released.any((r) => r.hallOfFame)),
  Achievement('hof_5', 'ตำนานมีชีวิต', 'Living Legend', 'มีสินค้า Hall of Fame 5 ชิ้น', 'Have 5 Hall of Fame products', 'stars',
      BadgeTier.platinum, (s) => s.released.where((r) => r.hallOfFame).length >= 5),
  Achievement('perfect', 'คะแนนเต็ม!', 'Perfect Score', 'สินค้าได้คะแนนรีวิวเต็ม 40', 'A product scores a perfect 40', 'ten',
      BadgeTier.platinum, (s) => s.released.any((r) => r.score >= 40)),
  Achievement('seller_100k', 'ขายดีเป็นแสน', 'Best Seller', 'สินค้าชิ้นเดียวขายได้ 100,000 ชิ้น',
      'Sell 100,000 of one product', 'chart', BadgeTier.silver, (s) => s.released.any((r) => r.unitsSold >= 100000)),
  Achievement('seller_1m', 'ล้านชิ้นทั่วโลก', 'Million Seller', 'สินค้าชิ้นเดียวขายได้ 1,000,000 ชิ้น',
      'Sell a million of one product', 'globe', BadgeTier.gold, (s) => s.released.any((r) => r.unitsSold >= 1000000)),

  // Fans and company size
  Achievement('rank_up', 'ใหญ่ขึ้นนิดนึง', 'A Bit Bigger', 'บริษัทเลื่อนระดับครั้งแรก', 'Your company moves up a level', 'up',
      BadgeTier.bronze, (s) => s.rankIndex >= 1),
  Achievement('fans_10k', 'แฟนหมื่นคน', '10K Fans', 'มีแฟน 10,000 คน', 'Reach 10,000 fans', 'heart', BadgeTier.bronze,
      (s) => s.fans >= 10000),
  Achievement('fans_100k', 'แฟนแสนคน', '100K Fans', 'มีแฟน 100,000 คน', 'Reach 100,000 fans', 'hearts', BadgeTier.silver,
      (s) => s.fans >= 100000),
  Achievement('very_big', 'Very Big!', 'Very Big!', 'มีแฟน 1,000,000 คน บริษัทไม่เล็กอีกต่อไป',
      'Reach a million fans: not so small any more', 'crown', BadgeTier.platinum, (s) => s.fans >= rankFans.last),

  // Money
  Achievement('money_1m', 'เงินล้านแรก', 'First Million', 'มีเงินทุน ฿1,000,000', 'Have ฿1,000,000', 'coin', BadgeTier.bronze,
      (s) => s.money >= 1000000),
  Achievement('money_10m', 'สิบล้าน', 'Ten Million', 'มีเงินทุน ฿10,000,000', 'Have ฿10,000,000', 'coins', BadgeTier.silver,
      (s) => s.money >= 10000000),
  Achievement('money_100m', 'ร้อยล้าน', 'Hundred Million', 'มีเงินทุน ฿100,000,000', 'Have ฿100,000,000', 'bag',
      BadgeTier.gold, (s) => s.money >= 100000000),
  Achievement('money_1b', 'พันล้าน', 'Billionaire', 'มีเงินทุน ฿1,000,000,000', 'Have ฿1,000,000,000', 'diamond',
      BadgeTier.platinum, (s) => s.money >= 1000000000),

  // Office and staff
  Achievement('office_2', 'ย้ายออฟฟิศ', 'Moving Up', 'ย้ายไปออฟฟิศที่ใหญ่ขึ้น', 'Move to a bigger office', 'building',
      BadgeTier.silver, (s) => s.officeLevel >= 1),
  Achievement('office_3', 'ตึกหรูกลางเมือง', 'Tower Office', 'ย้ายไปออฟฟิศหรูที่สุด', 'Move to the best office', 'tower',
      BadgeTier.gold, (s) => s.officeLevel >= offices.length - 1),
  Achievement('team_6', 'ทีมใหญ่', 'Big Team', 'มีพนักงาน 6 คน', 'Have 6 staff', 'team', BadgeTier.silver,
      (s) => s.workers.length >= 6),
  Achievement('level_10', 'ยอดฝีมือ', 'Master', 'พนักงานถึงเลเวล 10', 'A staff member reaches level 10', 'medal',
      BadgeTier.silver, (s) => s.workers.any((w) => w.level >= 10)),
  const Achievement('famous', 'คนดังมาร่วมทีม', 'Star Hire', 'จ้างคนดังจากกาแล็กซี่ทางช้างเผือก',
      'Hire a famous name from the Milky Way', 'sparkle', BadgeTier.gold, _famousOnStaff),
  Achievement('alien', 'มนุษย์ต่างดาว', 'Close Encounter', 'จ้างตัวละครพิเศษจากกาแล็กซี่แอนโดรเมด้า',
      'Hire someone from the Andromeda Galaxy', 'alien', BadgeTier.platinum, (s) => s.workers.any((w) => w.special != null)),

  // Research and repairs
  Achievement('research_5', 'นักวิจัย', 'Researcher', 'วิจัยสำเร็จ 5 อย่าง', 'Finish 5 research items', 'flask',
      BadgeTier.silver, (s) => s.unlocked.length >= 5),
  Achievement('research_15', 'ห้องแล็บล้ำยุค', 'Future Lab', 'วิจัยสำเร็จ 15 อย่าง', 'Finish 15 research items', 'atom',
      BadgeTier.gold, (s) => s.unlocked.length >= 15),
  Achievement('repair_10', 'ช่างมือทอง', 'Golden Hands', 'รับงานซ่อมเสร็จทันกำหนด 10 งาน', 'Finish 10 repair jobs on time',
      'wrench', BadgeTier.bronze, (s) => s.jobsDone >= 10),

  // Awards and shows
  Achievement('award_any', 'ขึ้นเวทีครั้งแรก', 'On Stage', 'ติด 1 ใน 3 ของงานประกาศรางวัล', 'Finish top 3 at the yearly awards',
      'cup3', BadgeTier.bronze, (s) => _medals(s).isNotEmpty),
  Achievement('award_gold', 'ถ้วยทองใบแรก', 'First Gold', 'ชนะที่ 1 ในงานประกาศรางวัล', 'Win 1st place at the yearly awards',
      'cup', BadgeTier.silver, (s) => _medals(s).any((m) => m.place == 1)),
  Achievement('camera_year', 'กล้องเทพแห่งปี', 'Camera of the Year', 'ชนะรางวัลกล้องเทพแห่งปี', 'Win Camera of the Year',
      'camera', BadgeTier.gold, (s) => _wonAward(s, 'camera')),
  Achievement('lens_year', 'เลนส์เทพแห่งปี', 'Lens of the Year', 'ชนะรางวัลเลนส์เทพแห่งปี', 'Win Lens of the Year', 'lens',
      BadgeTier.gold, (s) => _wonAward(s, 'lens')),
  Achievement('sweep', 'กวาดเรียบ', 'Clean Sweep', 'ได้ถ้วยทอง 3 รางวัลขึ้นไปในปีเดียว', 'Win 3 or more golds in one year',
      'crown', BadgeTier.platinum, (s) {
    final golds = <int, int>{};
    for (final m in _medals(s)) {
      if (m.place == 1) golds[m.year] = (golds[m.year] ?? 0) + 1;
    }
    return golds.values.any((n) => n >= 3);
  }),
  Achievement('expo_win', 'บูธยอดนิยม', 'Crowd Favourite', 'บูธของเรามีคนมาเยอะที่สุดในงานโชว์',
      'Draw the biggest crowd at a camera show', 'flag', BadgeTier.silver, (s) => s.trophies.any((t) => t.kind == 'expo')),
  Achievement('expo_3', 'ขาประจำงานโชว์', 'Show Regular', 'ชนะงานโชว์กล้อง 3 ครั้ง', 'Win a camera show 3 times', 'flags',
      BadgeTier.gold, (s) => s.trophies.where((t) => t.kind == 'expo').length >= 3),

  // Time
  Achievement('years_10', 'สิบปีแห่งความฝัน', 'Ten Years', 'บริหารบริษัทครบ 10 ปี', 'Run the company for 10 years', 'clock',
      BadgeTier.bronze, (s) => s.day >= 10 * daysPerYear),
  Achievement('years_30', 'สามสิบปีไม่มีถอย', 'Thirty Years', 'บริหารบริษัทครบ 30 ปี', 'Run the company for 30 years',
      'hourglass', BadgeTier.silver, (s) => s.day >= 30 * daysPerYear),
  Achievement('digital', 'ยุคดิจิทัล', 'Digital Age', 'อยู่รอดจนถึงปี 2000', 'Make it to the year 2000', 'chip',
      BadgeTier.gold, (s) => s.year >= 2000),
];

Achievement achievementById(String id) => achievements.firstWhere((a) => a.id == id);

/// Unlocks every badge whose goal is met now; returns the new ones (for a toast).
List<Achievement> checkAchievements(GameState s) {
  final fresh = <Achievement>[];
  for (final a in achievements) {
    if (s.achievements.containsKey(a.id)) continue;
    if (a.done(s)) {
      s.achievements[a.id] = s.year;
      fresh.add(a);
    }
  }
  return fresh;
}

/// Badges in display order: unlocked first (oldest first), then the locked ones.
List<Achievement> badgeOrder(GameState s) {
  final got = achievements.where((a) => s.achievements.containsKey(a.id)).toList()
    ..sort((a, b) => s.achievements[a.id]!.compareTo(s.achievements[b.id]!));
  return [...got, ...achievements.where((a) => !s.achievements.containsKey(a.id))];
}

/// How many badges are unlocked.
int badgeCount(GameState s) => achievements.where((a) => s.achievements.containsKey(a.id)).length;

/// The cups from the yearly history that belong to a badge (for its detail popup).
List<Trophy> trophiesFor(GameState s, Achievement a) {
  bool match(Trophy t) => switch (a.id) {
        'expo_win' || 'expo_3' => t.kind == 'expo',
        'camera_year' => t.kind == 'award:camera' && t.place == 1,
        'lens_year' => t.kind == 'award:lens' && t.place == 1,
        'award_gold' || 'sweep' => t.kind.startsWith('award') && t.place == 1,
        'award_any' => t.kind.startsWith('award'),
        _ => false,
      };
  return s.trophies.where(match).toList().reversed.take(max(0, 30)).toList();
}
