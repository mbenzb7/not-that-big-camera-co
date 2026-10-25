import 'dart:math';

import 'lang.dart';

import 'owner_look.dart';

// Pure Dart (no Flutter) so the rules can be tested and simulated outside the app.
// Saving and loading live in storage.dart.

/// Old theme names in saves → the new ones (the 9 photography themes replaced 7 broader ones).
const Map<String, String> themeRenames = {
  'งานแต่ง': 'อีเวนต์',
  'อีเวนต์ & งานแต่ง': 'อีเวนต์',
  'ข่าว': 'กีฬา',
  'ครอบครัว': 'พอร์ตเทรต',
  'สตรีทโฟโต้': 'สตรีท',
};

/// A theme read from a save, in today's names.
String migrateTheme(String theme) => themeRenames[theme] ?? theme;


/// The four things every product is scored on.
enum Stat { optic, usability, design, durability }

const Map<Stat, String> _statTh = {
  Stat.optic: 'ออปติก',
  Stat.usability: 'ใช้งาน',
  Stat.design: 'ดีไซน์',
  Stat.durability: 'ทนทาน',
};
const Map<Stat, String> _statEn = {
  Stat.optic: 'Optics',
  Stat.usability: 'Usability',
  Stat.design: 'Design',
  Stat.durability: 'Durability',
};

/// Stat names in the current language.
Map<Stat, String> get statLabel => isThai ? _statTh : _statEn;

/// The most points a product can have in one stat (optic, usability, design, durability).
const int maxStatPoints = 999;

/// Saves from before the 999 cap stored about 8 times more points per stat.
const int _oldPointScale = 8;

/// How many box colour pairs a film roll can get (`filmBoxColors` in product_icon.dart).
const int filmColorCount = 10;

/// Film rolls are judged on two things only: colour tone (stored as optic) and character (design).
Map<Stat, String> get filmStatLabel => isThai
    ? const {Stat.optic: 'โทนสี', Stat.design: 'เอกลักษณ์', Stat.usability: 'ใช้งาน', Stat.durability: 'ทนทาน'}
    : const {Stat.optic: 'Colour', Stat.design: 'Character', Stat.usability: 'Usability', Stat.durability: 'Durability'};

/// The stats a product type is scored on.
List<Stat> productStats(String typeId) => typeId == 'film' ? const [Stat.optic, Stat.design] : Stat.values;

/// Stat name as shown for a product type ("โทนสี" instead of "ออปติก" for film).
String statName(String? typeId, Stat s) => (typeId == 'film' ? filmStatLabel : statLabel)[s]!;

/// Icon for a stat on a product type (film has its own tone / character icons).
String statIcon(String? typeId, Stat s) {
  if (typeId == 'film' && s == Stat.optic) return 'stat_tone';
  if (typeId == 'film' && s == Stat.design) return 'stat_unique';
  return 'stat_${s.name}';
}

/// Company size ladder, shown next to the company name.
const List<String> ranks = [
  'Not That Big', 'A Bit Big', 'Kinda Big', 'Fairly Big', 'Pretty Big', 'Quite Big', 'Really Big', 'Very Big',
];
const List<int> rankFans = [0, 2000, 10000, 30000, 80000, 200000, 500000, 1000000]; // Very Big = 1 million fans

int rankIndexForFans(int fans) {
  for (var i = rankFans.length - 1; i > 0; i--) {
    if (fans >= rankFans[i]) return i;
  }
  return 0;
}

// ---------------------------------------------------------------------------
// Balance numbers: placeholders, tune freely.

const int startingMoney = 500000;
const int startYear = 1960;
const int daysPerMonth = 28; // 4 weeks
const int daysPerYear = daysPerMonth * 12;
/// Offices the company can move into: desks for staff, move cost, money needed before the move is offered.
class Office {
  const Office(this.nameTh, this.desks, this.moveCost, this.unlockMoney, this.rentMult);
  final String nameTh;
  String get name => L(nameTh);
  final int desks;
  final int moveCost;
  final int unlockMoney;
  final int rentMult; // rent is multiplied by this
}

const List<Office> offices = [
  Office('ออฟฟิศห้องแถว', 4, 0, 0, 1),
  Office('ออฟฟิศโมเดิร์น', 6, 10000000, 15000000, 4), // offered at ฿15M, moving costs ฿10M
  Office('ออฟฟิศหรู', 8, 30000000, 40000000, 8), // offered at ฿40M, moving costs ฿30M
];
const int bankruptAfterMonths = 12; // month-ends in a row below zero (a whole year)
const int hallOfFameScore = 35; // review total (out of 40) for the Hall of Fame

/// Office rent grows with the company's size: ฿15,000 for Not That Big up to ฿60,000 for Very Big.
int rentForRank(int rank) => 15000 + (45000 * rank / (ranks.length - 1) / 1000).round() * 1000;

/// Salaries, rent and product budgets grow with the years (linear, from 1960).
const double costGrowthPerYear = 0.05;
double costInflation(int year) => 1 + max(0, year - startYear) * costGrowthPerYear;

/// What each unit sold earns grows too, a bit slower than costs.
const double priceGrowthPerYear = 0.03;
double priceInflation(int year) => 1 + max(0, year - startYear) * priceGrowthPerYear;

/// Company tax at the end of every year: this share of the year's profit (nothing in a losing year).
const double profitTax = 0.30;

// ---------------------------------------------------------------------------
// Staff

class Job {
  const Job(this.nameTh, this.main, this.fromYear);
  final String nameTh;
  String get name => L(nameTh);
  final Stat main; // the stat this job is good at
  final int fromYear; // can be hired from this year
}

const Map<String, Job> jobs = {
  'optic': Job('วิศวกรออปติก', Stat.optic, 1960),
  'design': Job('ดีไซเนอร์', Stat.design, 1960),
  'mech': Job('ช่างกลไก', Stat.durability, 1960),
  'elec': Job('วิศวกรอิเล็กทรอนิกส์', Stat.usability, 1960), // light meters, flash and later chips
};

/// Playful made-up names that nod to camera founders and famous photographers.
const List<String> staffNames = [
  'ออสการ์ บาร์แน็ก', 'จอร์จ อีสต์มอน', 'เอ็ดวิน แลนด์ดี้', 'แอนเซล อดัมซ์', 'อองรี การ์ตีเย-เบรซซอง',
  'โรเบิร์ต คัปป้า', 'โดโรธี แลงจี้', 'วิเวียน ไมเยอร์', 'โกโร่ โยชิดด้า', 'ทาเคชิ มิตะไร่',
  'สตีฟ แม็คเคอรี่', 'ไดแอน อาร์บัซ', 'เฮลมุต นิวทูน', 'ริชาร์ด อาเวดอง', 'เอลเลียต เออร์วิทซ์',
  'แมน เรย์ย์', 'เซบาสเตียน ซัลกาโด้', 'ยูจีน สมิธธ์', 'แอนนี่ ไลโบ', 'นาดาร์ ปารีส',
  'หลุยส์ ดาแกร์ร์', 'นิเซฟอร์ เนียปซ์', 'ฟ็อกซ์ ทัลบ็อต', 'มาร์กาเร็ต เบิร์ก', 'กาย บูร์แด็ง',
  'ไซโต้ ฟูจิฟิลม์', 'ฮิโรชิ ซูกิโมโตะ', 'ไดโด้ โมริยาม่า', 'ฮาร์ลีย์ ฮาสเซิล', 'วิคเตอร์ ฮาสเซิลแบล้ด',
];

class Worker {
  Worker({
    required this.rawName,
    required this.jobId,
    required this.level,
    required this.stats,
    required this.look,
    this.energy = 100,
    this.awayDays = 0,
    this.stamina = 0,
    this.special,
  });

  /// One of the over-the-top characters from the Andromeda Galaxy (see [specialStaff]).
  factory Worker.special(SpecialStaff sp) => Worker(
        rawName: sp.nameTh,
        jobId: sp.jobId,
        level: sp.level,
        look: OwnerLook(),
        stats: Map.of(sp.stats),
        stamina: sp.stamina,
        special: sp.id,
      );

  /// A famous camera person from the Milky Way channel: strong in their job's stat.
  factory Worker.famous(FamousStaff f, int level, Random r) {
    final main = jobs[f.jobId]!.main;
    return Worker(
      rawName: f.th,
      jobId: f.jobId,
      level: level,
      look: OwnerLook.random(r),
      // Clearly above anyone a normal ad can find (main 40-68 at Lv10-14), still below Andromeda's 75-95.
      stats: {
        for (final s in Stat.values) s: s == main ? 40 + (level - 10) * 5 + r.nextInt(9) : 8 + level + r.nextInt(7),
      },
    );
  }

  /// A hire's main stat before luck: grows faster than the level, so pricier ad channels (higher
  /// levels) find clearly better people (Lv3 ≈ 9, Lv6 ≈ 18, Lv9 ≈ 30, Lv11 ≈ 40).
  static int applicantMainStat(int level) => (1 + level * 2.2 + level * level * 0.12).round();

  /// A new hire of [level] for [jobId], with stats that lean towards the job.
  factory Worker.random(Random r, String jobId, int level, {String? name}) {
    final main = jobs[jobId]!.main;
    return Worker(
      rawName: name ?? staffNames[r.nextInt(staffNames.length)],
      jobId: jobId,
      level: level,
      look: OwnerLook.random(r),
      stats: {
        for (final s in Stat.values) s: s == main ? applicantMainStat(level) + r.nextInt(4) : 1 + (level * 0.9).round() + r.nextInt(3),
      },
    );
  }

  factory Worker.fromJson(Map<String, dynamic> j) {
    final st = j['stats'] as Map<String, dynamic>;
    return Worker(
      rawName: j['name'] as String,
      jobId: j['jobId'] as String,
      level: (j['level'] as num).toInt(),
      look: OwnerLook.fromJson(j['look'] as Map<String, dynamic>),
      stats: {for (final s in Stat.values) s: (st[s.name] as num?)?.toInt() ?? 1},
      energy: (j['energy'] as num?)?.toDouble() ?? 100,
      awayDays: (j['awayDays'] as num?)?.toInt() ?? 0,
      stamina: (j['stamina'] as num?)?.toInt() ?? 0,
      special: j['special'] as String?,
    );
  }

  /// The name as saved (Thai for generated people); [name] shows it in the current language.
  final String rawName;
  String get name => L(rawName);
  final String jobId;
  int level;
  final Map<Stat, int> stats;
  final OwnerLook look;

  /// 0..100. Drains while working; at 0 the worker goes home to rest.
  double energy;

  /// Days until the worker is back in the office (0 = here). Resting at home or away at an event.
  int awayDays;

  /// 0..maxStamina, from items: each level makes energy last 15% longer.
  int stamina;

  /// Id of a special character (drawn from assets/images/sp_<id>.png instead of [look]); null for people.
  final String? special;

  bool get present => awayDays == 0;
  Job get job => jobs[jobId]!;
  /// Base monthly salary (before [costInflation]); experienced people cost a lot more.
  int get salary =>
      4000 + level * 2500 + level * level * 150 + (jobId == 'elec' ? 2000 : 0) + (special != null ? specialSalary : 0) +
      (famousOf(this) != null ? famousSalary : 0);
  int get trainCost => 15000 * level;
  int get hireFee => salary;

  /// Training: one level up, the job's main stat +2, one other stat +1.
  void train(Random r) {
    level += 1;
    stats[job.main] = stats[job.main]! + 2;
    final others = Stat.values.where((s) => s != job.main).toList();
    final o = others[r.nextInt(others.length)];
    stats[o] = stats[o]! + 1;
  }

  Map<String, dynamic> toJson() => {
        'name': rawName,
        'jobId': jobId,
        'level': level,
        'look': look.toJson(),
        'stats': {for (final e in stats.entries) e.key.name: e.value},
        'energy': energy,
        'awayDays': awayDays,
        'stamina': stamina,
        if (special != null) 'special': special,
      };
}

/// Extra monthly salary for a special character (intergalactic rates).
const int specialSalary = 150000;

/// Extra monthly salary for a famous name from the Milky Way (stars cost star money).
const int famousSalary = 80000;

/// Famous people of the camera world from the Milky Way Galaxy channel, with playful parody names
/// (Thai, English), their job and a line about them.
class FamousStaff {
  const FamousStaff(this.th, this.en, this.jobId, this.blurbTh, this.blurbEn);
  final String th;
  final String en;
  final String jobId;
  final String blurbTh;
  final String blurbEn;
  String get name => tr(th, en);
}

/// The famous camera person this worker is, if they came from the Milky Way.
FamousStaff? famousOf(Worker w) {
  for (final f in famousStaff) {
    if (f.th == w.rawName || f.en == w.rawName) return f;
  }
  return null;
}

const List<FamousStaff> famousStaff = [
  FamousStaff('โยเซฟ เพ็ทซ์วาลล์', 'Joseph Petzwall', 'optic', 'ปู่ทวดแห่งสูตรเลนส์ โบเก้หมุนวน', 'Grandfather of lens formulas, swirly bokeh'),
  FamousStaff('แม็กซ์ เบเร็คคิ', 'Max Berekky', 'optic', 'ออกแบบเลนส์ 50 มม. ในฝัน', 'Designs the dream 50mm'),
  FamousStaff('ลุดวิก เบอร์เทลลี่', 'Ludwig Bertelly', 'optic', 'เลนส์คมจนหั่นกระดาษได้', 'Lenses so sharp they cut paper'),
  FamousStaff('หลุยส์ ดาแกร์แกร่ง', 'Louis Daguerrgh', 'mech', 'บิดาแห่งการถ่ายภาพ (ภาคล้อเลียน)', 'Father of photography (parody edition)'),
  FamousStaff('นีเซฟอร์ นีปซ์ปิ๊ป', 'Nicephore Niepsy', 'mech', 'เปิดชัตเตอร์รอได้ 8 ชั่วโมง', 'Happily waits 8 hours for an exposure'),
  FamousStaff('สตีฟ แซสซั่นนี่', 'Steve Sassony', 'elec', 'สร้างกล้องดิจิทัลตัวแรกจากชิ้นส่วนเหลือ', 'Built the first digital camera from spare parts'),
  FamousStaff('ไบรซ์ เบเยอร์เบิร์ก', 'Bryce Bayerburger', 'elec', 'จัดสีเขียวสองช่องให้ทุกพิกเซล', 'Gives every pixel two greens'),
  FamousStaff('แอนนี่ ไลบ์โบแฟลช', 'Annie Lieboflash', 'design', 'ช่างภาพพอร์ตเทรตระดับตำนาน', 'Legendary portrait photographer'),
  FamousStaff('สตีฟ แม็คเคอร์รี่พัฟ', 'Steve McCurry-Puff', 'design', 'สีสดจนตาค้าง', 'Colours that stop you in your tracks'),
  FamousStaff('ฟาน โฮ่ฮิ้ว', 'Fan Hoo-Hoo', 'design', 'แสงเงาในตรอกฮ่องกง', 'Light and shadow in Hong Kong alleys'),
  FamousStaff('ไดโดะ โมริยามามะ', 'Daido Moriyamama', 'design', 'เบลอ แตก หยาบ แต่เท่', 'Blurry, grainy, rough — and cool'),
  FamousStaff('เซบาสเตียน ซัลกู๊ดโด้', 'Sebastian Salgoodo', 'optic', 'ขาวดำงดงามดั่งภาพวาด', 'Black and white as fine as a painting'),
];

/// Over-the-top staff from the Andromeda Galaxy recruiting channel. All original characters.
class SpecialStaff {
  const SpecialStaff(this.id, this.nameTh, this.jobId, this.level, this.stats, {this.stamina = 0, this.blurbTh = ''});
  final String id; // sprite assets/images/sp_<id>.png
  final String nameTh;
  String get name => L(nameTh);
  String get blurb => L(blurbTh);
  final String jobId;
  final int level;
  final Map<Stat, int> stats;
  final int stamina; // built-in pillows: energy lasts longer
  final String blurbTh;
}

const List<SpecialStaff> specialStaff = [
  SpecialStaff('monkey', 'ลิงจ๋อ จอมเซลฟี่', 'design', 12,
      {Stat.optic: 30, Stat.usability: 55, Stat.design: 75, Stat.durability: 30}, blurbTh: 'กดชัตเตอร์ไวที่สุดในจักรวาล'),
  SpecialStaff('robot', 'หุ่นยนต์ RB-35', 'mech', 15,
      {Stat.optic: 50, Stat.usability: 35, Stat.design: 20, Stat.durability: 90},
      stamina: 3, blurbTh: 'ไม่ต้องนอน แค่ชาร์จแบต'),
  SpecialStaff('wizard', 'พ่อมดแห่งแสงเงา', 'optic', 15,
      {Stat.optic: 90, Stat.usability: 35, Stat.design: 55, Stat.durability: 30}, blurbTh: 'เสกเลนส์คมกริบด้วยไม้กายสิทธิ์'),
  SpecialStaff('hero', 'กัปตันชัตเตอร์', 'optic', 18,
      {Stat.optic: 65, Stat.usability: 65, Stat.design: 65, Stat.durability: 65},
      stamina: 1, blurbTh: 'เก่งทุกด้าน บินมาทำงานทุกเช้า'),
  SpecialStaff('alien', 'เอเลี่ยนจากแอนโดรเมด้า', 'elec', 16,
      {Stat.optic: 55, Stat.usability: 90, Stat.design: 40, Stat.durability: 40}, blurbTh: 'ใช้เทคโนโลยีล้ำหน้าโลก 500 ปี'),
  SpecialStaff('ninja', 'นินจาชัตเตอร์เงียบ', 'mech', 14,
      {Stat.optic: 35, Stat.usability: 60, Stat.design: 45, Stat.durability: 75}, blurbTh: 'ทำงานเงียบจนไม่มีใครเห็น'),
  SpecialStaff('cat', 'แมวส้ม นักรีวิว', 'design', 13,
      {Stat.optic: 40, Stat.usability: 45, Stat.design: 85, Stat.durability: 35},
      stamina: 2, blurbTh: 'นอนวันละ 16 ชั่วโมง แต่ดีไซน์เทพ'),
  SpecialStaff('dino', 'ไดโนเสาร์ เร็กซ์ซี่', 'mech', 16,
      {Stat.optic: 30, Stat.usability: 25, Stat.design: 40, Stat.durability: 95}, blurbTh: 'ตกพื้นกี่ครั้งกล้องก็ไม่พัง (แขนสั้นไปหน่อย)'),
  SpecialStaff('ghost', 'ผีน้อย บูบู้', 'design', 14,
      {Stat.optic: 45, Stat.usability: 40, Stat.design: 80, Stat.durability: 25},
      stamina: 3, blurbTh: 'ไม่เคยกลับบ้าน เพราะไม่มีบ้านให้กลับ'),
  SpecialStaff('astronaut', 'นักบินอวกาศ ออร์บิท', 'optic', 17,
      {Stat.optic: 85, Stat.usability: 60, Stat.design: 35, Stat.durability: 60}, blurbTh: 'เคยถ่ายรูปโลกจากดวงจันทร์มาแล้ว'),
  SpecialStaff('panda', 'แพนด้า ป๋องแป๋ง', 'design', 13,
      {Stat.optic: 35, Stat.usability: 75, Stat.design: 70, Stat.durability: 40},
      stamina: 1, blurbTh: 'ขึ้นกล้องทุกมุม ลูกค้ารักมาก'),
  SpecialStaff('vampire', 'เคานต์แสงจันทร์', 'optic', 16,
      {Stat.optic: 90, Stat.usability: 30, Stat.design: 60, Stat.durability: 35}, blurbTh: 'ถ่ายกลางคืนเก่งที่สุดในโลก แต่เกลียดแฟลช'),
];

List<Worker> startingStaff() => [
      Worker(
          rawName: 'ออสการ์ บาร์แน็ก',
          jobId: 'optic',
          level: 3,
          look: OwnerLook(hair: 2, hairColor: 4, skin: 0, top: 2, topColor: 5, bottom: 0, bottomColor: 6),
          stats: {Stat.optic: 9, Stat.usability: 3, Stat.design: 2, Stat.durability: 4}),
      Worker(
          rawName: 'วิเวียน ไมเยอร์',
          jobId: 'design',
          level: 3,
          look: OwnerLook(gender: Gender.female, hair: 4, hairColor: 1, skin: 1, top: 3, topColor: 0, bottom: 3, bottomColor: 8),
          stats: {Stat.optic: 2, Stat.usability: 4, Stat.design: 8, Stat.durability: 2}),
      Worker(
          rawName: 'จอร์จ อีสต์มอน',
          jobId: 'mech',
          level: 2,
          look: OwnerLook(hair: 3, hairColor: 0, skin: 2, top: 1, topColor: 2, bottom: 0, bottomColor: 7, shoes: 1),
          stats: {Stat.optic: 3, Stat.usability: 3, Stat.design: 2, Stat.durability: 7}),
    ];

// ---------------------------------------------------------------------------
// Products

class Project {
  Project({
    required this.typeId,
    required this.theme,
    required this.brand,
    required this.model,
    this.sequelOf,
    this.progress = 0,
    Map<Stat, int>? points,
    this.defects = 0,
    this.fixed = 0,
    List<int?>? phaseLeads,
    List<String?>? phaseBy,
    this.boostUsed = false,
    this.boostWorker,
    this.challengeUsed = false,
    this.hype = 0,
    this.proposal = '',
    this.filmColor = -1,
    Map<String, List<String>>? specs,
  })  : specs = specs ?? {},
        points = points ?? {for (final s in Stat.values) s: 0},
        phaseLeads = phaseLeads ?? List<int?>.filled(4, null),
        phaseBy = phaseBy ?? List<String?>.filled(4, null);

  factory Project.fromJson(Map<String, dynamic> j) {
    final pts = j['points'] as Map<String, dynamic>;
    return Project(
      typeId: j['typeId'] as String,
      theme: migrateTheme(j['theme'] as String),
      brand: j['brand'] as String,
      model: j['model'] as String,
      sequelOf: j['sequelOf'] as String?,
      progress: (j['progress'] as num).toDouble(),
      points: {
        for (final s in Stat.values)
          s: () {
            final v = (pts[s.name] as num?)?.toInt() ?? 0;
            // older saves: points were on a bigger scale
            return min(maxStatPoints, j['pv'] == null ? (v / _oldPointScale).round() : v);
          }(),
      },
      defects: (j['defects'] as num).toInt(),
      fixed: (j['fixed'] as num?)?.toInt() ?? 0,
      phaseLeads: [for (final w in (j['phaseLeads'] as List<dynamic>)) (w as num?)?.toInt()],
      phaseBy: j['phaseBy'] is List ? [for (final n in j['phaseBy'] as List<dynamic>) n as String?] : null,
      boostUsed: j['boostUsed'] as bool? ?? false,
      boostWorker: (j['boostWorker'] as num?)?.toInt(),
      challengeUsed: j['challengeUsed'] as bool? ?? false,
      hype: (j['hype'] as num?)?.toInt() ?? 0,
      proposal: j['proposal'] as String? ?? '',
      filmColor: (j['filmColor'] as num?)?.toInt() ?? -1,
      specs: specsFromJson(j['specs']),
    );
  }

  final String typeId;
  final String theme;
  final String brand;
  final String model;
  final String? sequelOf; // name of the Hall of Fame product this follows

  /// Chosen spec: group id → option ids (see specs.dart).
  final Map<String, List<String>> specs;

  double progress; // 0..100
  final Map<Stat, int> points;
  int defects; // bugs still in the product
  int fixed; // bugs fixed so far (each one became an idea point)

  /// Staff index leading each of the four phases, chosen by the player during that phase.
  /// Who did each phase's big push (a staff member's or an outsider's name), shown on the card.
  final List<String?> phaseBy;
  final List<int?> phaseLeads;

  /// Once per project a phase lead may catch fire: double energy use, +50% points, until the phase ends.
  bool boostUsed;
  int? boostWorker; // set while the boost is running

  /// Once per project a worker's challenge to the CEO can be accepted.
  bool challengeUsed;

  /// Buzz before launch (proposal, ads, challenges, boosts): more first-month sales.
  int hype;

  /// Who wrote the proposal (name), empty if none.
  String proposal;

  /// Film rolls: which box colours (index into `filmBoxColors`), picked at random when started; -1 = none.
  int filmColor;

  /// How many phases this product goes through (4; film rolls 2), see `phasesFor` in catalog.dart.
  int get phaseCount => typeId == 'film' ? 2 : 4;

  /// Which phase is being worked on (the phases split the progress evenly).
  int get phase => min(phaseCount - 1, (progress * phaseCount / 100).floor());

  /// All phases are done and everyone is fixing the remaining bugs.
  bool get fixing => progress >= 100;
  /// The staff member leading the current phase (null: none, or it was done by an outsider).
  int? get lead {
    final l = phaseLeads[phase];
    return l != null && l >= 0 ? l : null;
  }

  /// Someone (staff or an outsider) has already been picked for the current phase.
  bool get phasePicked => phaseLeads[phase] != null;

  String get fullName => '$brand $model';
  int get totalPoints => points.values.fold(0, (a, b) => a + b);

  Map<String, dynamic> toJson() => {
        'typeId': typeId,
        'theme': theme,
        'brand': brand,
        'model': model,
        'sequelOf': sequelOf,
        'progress': progress,
        'points': {for (final e in points.entries) e.key.name: e.value},
        'defects': defects,
        'fixed': fixed,
        'phaseLeads': phaseLeads,
        'phaseBy': phaseBy,
        'pv': 2, // points on the 0-999 scale
        'boostUsed': boostUsed,
        'boostWorker': boostWorker,
        'challengeUsed': challengeUsed,
        'hype': hype,
        'proposal': proposal,
        'filmColor': filmColor,
        'specs': specs,
      };
}

/// A product brand the player created. Each brand keeps its own fans.
class Brand {
  Brand(this.name, this.fans);
  final String name;
  int fans;
}

/// A launched product. Stays on the market and sells every month until demand fades.
Map<String, List<String>> specsFromJson(Object? j) => {
      for (final e in (j as Map<String, dynamic>? ?? const {}).entries)
        e.key: [for (final v in e.value as List<dynamic>) v as String],
    };

class Released {
  Released({
    required this.name,
    required this.score,
    this.typeId = 'slr',
    this.theme = '',
    this.brand = '',
    this.model = '',
    this.year = startYear,
    this.profitPerUnit = 0,
    this.demand = 0,
    this.onSale = false,
    this.months = 0,
    this.unitsSold = 0,
    this.revenue = 0,
    this.sequelMade = false,
    List<int>? history,
    Map<String, List<String>>? specs,
    this.floor = 0,
    this.filmColor = -1,
    Map<Stat, double>? ratings,
    List<Medal>? medals,
    Map<Stat, int>? points,
    List<int>? reviews,
    this.bugs = -1,
    this.hype = -1,
    List<String?>? team,
    this.sequel = false,
  })  : history = history ?? [],
        specs = specs ?? {},
        ratings = ratings ?? {},
        medals = medals ?? [],
        points = points ?? {},
        reviews = reviews ?? [],
        team = team ?? [];

  factory Released.fromJson(Map<String, dynamic> j) => Released(
        name: j['name'] as String,
        score: (j['score'] as num).toInt(),
        typeId: j['typeId'] as String? ?? 'slr',
        theme: migrateTheme(j['theme'] as String? ?? ''),
        brand: j['brand'] as String? ?? '',
        model: j['model'] as String? ?? '',
        year: (j['year'] as num?)?.toInt() ?? startYear,
        profitPerUnit: (j['profitPerUnit'] as num?)?.toInt() ?? 0,
        demand: (j['demand'] as num?)?.toDouble() ?? 0,
        onSale: j['onSale'] as bool? ?? false,
        months: (j['months'] as num?)?.toInt() ?? 0,
        unitsSold: (j['unitsSold'] as num?)?.toInt() ?? 0,
        revenue: (j['revenue'] as num?)?.toInt() ?? 0,
        sequelMade: j['sequelMade'] as bool? ?? false,
        history: [for (final h in (j['history'] as List<dynamic>? ?? const [])) (h as num).toInt()],
        specs: specsFromJson(j['specs']),
        floor: (j['floor'] as num?)?.toDouble() ?? 0,
        filmColor: (j['filmColor'] as num?)?.toInt() ?? -1,
        ratings: {
          for (final e in (j['ratings'] as Map<String, dynamic>? ?? const {}).entries)
            if (Stat.values.any((st) => st.name == e.key))
              Stat.values.byName(e.key): (e.value as num).toDouble(),
        },
        medals: [for (final m in (j['medals'] as List<dynamic>? ?? const [])) Medal.fromJson(m as Map<String, dynamic>)],
        points: {
          for (final e in (j['points'] as Map<String, dynamic>? ?? const {}).entries)
            if (Stat.values.any((st) => st.name == e.key)) Stat.values.byName(e.key): (e.value as num).toInt(),
        },
        reviews: [for (final v in (j['reviews'] as List<dynamic>? ?? const [])) (v as num).toInt()],
        bugs: (j['bugs'] as num?)?.toInt() ?? -1,
        hype: (j['hype'] as num?)?.toInt() ?? -1,
        team: [for (final n in (j['team'] as List<dynamic>? ?? const [])) n as String?],
        sequel: j['sequel'] as bool? ?? false,
      );

  final String name;
  final int score; // review total, out of 40
  final String typeId;
  final String theme;
  final String brand;
  final String model;
  final int year; // launch year
  final int profitPerUnit;

  double demand; // expected units next month; shrinks every month
  bool onSale;
  int months; // months on the market so far
  int unitsSold;
  int revenue;
  bool sequelMade; // a Hall of Fame product can get one follow-up version
  final List<int> history; // units sold each month
  final Map<String, List<String>> specs;

  /// Demand never drops below this, and the product never leaves the market (film rolls). 0 = normal.
  final double floor;
  bool get evergreen => floor > 0;

  /// Film rolls: box colours (see `Project.filmColor`).
  final int filmColor;

  /// How good this product is at each stat, 0–10 like one reviewer's score (for the yearly awards).
  /// Older saves have none: then every stat counts as the average review.
  final Map<Stat, double> ratings;
  double rating(Stat st) => ratings[st] ?? score / 4;

  /// Places won at the yearly awards (1st, 2nd, 3rd).
  final List<Medal> medals;

  /// Best place won (1 = gold, 2 = silver, 3 = bronze), 0 = none. Shown as a cup on the product icon.
  int get bestMedal => medals.isEmpty ? 0 : medals.map((m) => m.place).reduce(min);

  /// The product's points per stat at launch (empty in saves from before they were kept).
  final Map<Stat, int> points;

  /// Each reviewer's score (empty in older saves).
  final List<int> reviews;

  /// Bugs left in at launch and hype at launch (-1 = not known, older saves).
  final int bugs;
  final int hype;

  /// Who did each phase's push (a staff member's stored name or an outsider's), null = nobody.
  final List<String?> team;

  /// Made as the follow-up to a Hall of Fame product.
  final bool sequel;

  int get bestMonthUnits => history.isEmpty ? 0 : history.reduce(max);

  int get lastMonthUnits => history.isEmpty ? 0 : history.last;
  bool get hallOfFame => score >= hallOfFameScore;
  bool get canMakeSequel => hallOfFame && !sequelMade;

  Map<String, dynamic> toJson() => {
        'name': name,
        'score': score,
        'typeId': typeId,
        'theme': theme,
        'brand': brand,
        'model': model,
        'year': year,
        'profitPerUnit': profitPerUnit,
        'demand': demand,
        'onSale': onSale,
        'months': months,
        'unitsSold': unitsSold,
        'revenue': revenue,
        'sequelMade': sequelMade,
        'history': history,
        'specs': specs,
        'floor': floor,
        'filmColor': filmColor,
        if (ratings.isNotEmpty) 'ratings': {for (final e in ratings.entries) e.key.name: (e.value * 100).round() / 100},
        if (medals.isNotEmpty) 'medals': [for (final m in medals) m.toJson()],
        if (points.isNotEmpty) 'points': {for (final e in points.entries) e.key.name: e.value},
        if (reviews.isNotEmpty) 'reviews': reviews,
        if (bugs >= 0) 'bugs': bugs,
        if (hype >= 0) 'hype': hype,
        if (team.isNotEmpty) 'team': team,
        if (sequel) 'sequel': true,
      };
}

/// A place won by a product at the yearly awards.
class Medal {
  const Medal(this.year, this.award, this.place);
  factory Medal.fromJson(Map<String, dynamic> j) =>
      Medal((j['year'] as num).toInt(), j['award'] as String, (j['place'] as num).toInt());
  final int year;
  final String award; // award id (see `awardDefs` in sim.dart)
  final int place; // 1..3
  Map<String, dynamic> toJson() => {'year': year, 'award': award, 'place': place};
}

/// A won award (a cup in the history): yearly awards (1st–3rd) and PhotoExpo wins.
class Trophy {
  const Trophy(this.year, this.title, this.detail, {this.kind = '', this.place = 1});

  factory Trophy.fromJson(Map<String, dynamic> j) => Trophy(
        (j['year'] as num).toInt(),
        j['title'] as String,
        j['detail'] as String? ?? '',
        kind: j['kind'] as String? ?? ((j['title'] as String).contains('Expo') ? 'expo' : 'award'),
        place: (j['place'] as num?)?.toInt() ?? 1,
      );

  final int year;
  final String title;
  final String detail;
  final String kind; // 'expo', or 'award:<award id>' ('award' in older saves)
  final int place; // 1 gold, 2 silver, 3 bronze

  Map<String, dynamic> toJson() => {'year': year, 'title': title, 'detail': detail, 'kind': kind, 'place': place};
}

// ---------------------------------------------------------------------------
// The whole saved game

/// Paid repair work taken on while no product is in development. Every present worker
/// adds their [stat] to [done] each day; it pays [pay] once [done] reaches [work].
class RepairJob {
  RepairJob({
    required this.title,
    required this.client,
    required this.stat,
    required this.work,
    required this.weeks,
    required this.pay,
    this.done = 0,
    int? daysLeft,
  }) : daysLeft = daysLeft ?? weeks * 7;

  factory RepairJob.fromJson(Map<String, dynamic> j) => RepairJob(
        title: j['title'] as String,
        client: j['client'] as String,
        stat: Stat.values.byName(j['stat'] as String),
        work: (j['work'] as num).toInt(),
        weeks: (j['weeks'] as num?)?.toInt() ?? (((j['days'] as num?)?.toInt() ?? 7) + 6) ~/ 7, // old saves: days
        pay: (j['pay'] as num).toInt(),
        done: (j['done'] as num?)?.toInt() ?? 0,
        daysLeft: (j['daysLeft'] as num?)?.toInt(),
      );

  final String title;
  final String client;
  final Stat stat; // the skill the job needs
  final int work; // points needed
  final int weeks; // deadline; the staff put in their skill once a week
  final int pay;
  int done;
  int daysLeft;

  int get weeksLeft => (daysLeft + 6) ~/ 7;

  double get progress => (done / work).clamp(0.0, 1.0).toDouble();

  Map<String, dynamic> toJson() => {
        'title': title,
        'client': client,
        'stat': stat.name,
        'work': work,
        'weeks': weeks,
        'pay': pay,
        'done': done,
        'daysLeft': daysLeft,
      };
}

class GameState {
  GameState({
    required this.companyName,
    this.ownerName = 'Owner',
    OwnerLook? owner,
    required this.money,
    required this.fans,
    required this.day,
    required this.project,
    this.job,
    this.jobsDone = 0,
    this.ideaPoints = 0,
    this.officeLevel = 0,
    this.officeOffered = 0,
    required this.released,
    required this.brands,
    required this.workers,
    this.research = 0,
    Set<String>? unlocked,
    this.researching,
    this.researchDaysLeft = 0,
    this.researchDaysTotal = 0,
    Map<String, int>? comboUses,
    List<Trophy>? trophies,
    this.debtMonths = 0,
    this.lastMonthIncome = 0,
    this.lastMonthCosts = 0,
    this.yearProfit = 0,
    Set<String>? decor,
    this.cloudSavedAt = 0,
    Map<String, int>? achievements,
  })  : decor = decor ?? <String>{},
        achievements = achievements ?? <String, int>{},
        owner = owner ?? OwnerLook(),
        unlocked = unlocked ?? <String>{},
        comboUses = comboUses ?? <String, int>{},
        trophies = trophies ?? <Trophy>[];

  factory GameState.newGame(String companyName, {String ownerName = 'Owner', OwnerLook? owner}) => GameState(
        companyName: companyName,
        ownerName: ownerName,
        owner: owner,
        money: startingMoney,
        fans: 0,
        day: 0,
        project: null,
        released: [],
        brands: [],
        workers: startingStaff(),
      );

  factory GameState.fromJson(Map<String, dynamic> j) => GameState(
        companyName: j['companyName'] as String,
        ownerName: j['ownerName'] as String? ?? 'เจ้าของ',
        owner: j['owner'] == null ? null : OwnerLook.fromJson(j['owner'] as Map<String, dynamic>),
        money: (j['money'] as num).toInt(),
        fans: (j['fans'] as num).toInt(),
        day: (j['day'] as num).toInt(),
        project: j['project'] == null ? null : Project.fromJson(j['project'] as Map<String, dynamic>),
        job: j['job'] == null ? null : RepairJob.fromJson(j['job'] as Map<String, dynamic>),
        jobsDone: (j['jobsDone'] as num?)?.toInt() ?? 0,
        ideaPoints: (j['ideaPoints'] as num?)?.toInt() ?? 0,
        officeLevel: (j['officeLevel'] as num?)?.toInt() ?? 0,
        officeOffered: (j['officeOffered'] as num?)?.toInt() ?? 0,
        released: [
          for (final r in (j['released'] as List<dynamic>)) Released.fromJson(r as Map<String, dynamic>),
        ],
        brands: [
          for (final b in (j['brands'] as List<dynamic>? ?? const []))
            Brand((b as Map<String, dynamic>)['name'] as String, (b['fans'] as num).toInt()),
        ],
        workers: [
          for (final w in (j['workers'] as List<dynamic>)) Worker.fromJson(w as Map<String, dynamic>),
        ],
        // saves from before the smaller research gains (no 'rv') had about 5 times more points
        research: (((j['research'] as num?)?.toInt() ?? 0) / (j['rv'] == null ? 5 : 1)).round(),
        unlocked: {for (final u in (j['unlocked'] as List<dynamic>? ?? const [])) u as String},
        researching: j['researching'] as String?,
        researchDaysLeft: (j['researchDaysLeft'] as num?)?.toInt() ?? 0,
        researchDaysTotal: (j['researchDaysTotal'] as num?)?.toInt() ?? 0,
        comboUses: _migrateCombos(j['comboUses'] as Map<String, dynamic>? ?? const {}),
        trophies: [
          for (final t in (j['trophies'] as List<dynamic>? ?? const [])) Trophy.fromJson(t as Map<String, dynamic>),
        ],
        debtMonths: (j['debtMonths'] as num?)?.toInt() ?? 0,
        lastMonthIncome: (j['lastMonthIncome'] as num?)?.toInt() ?? 0,
        lastMonthCosts: (j['lastMonthCosts'] as num?)?.toInt() ?? 0,
        yearProfit: (j['yearProfit'] as num?)?.toInt() ?? 0,
        decor: {for (final d in (j['decor'] as List<dynamic>? ?? const [])) d as String},
        cloudSavedAt: (j['cloudSavedAt'] as num?)?.toInt() ?? 0,
        achievements: {
          for (final e in (j['achievements'] as Map<String, dynamic>? ?? const {}).entries) e.key: (e.value as num).toInt(),
        },
      );

  String companyName;
  String ownerName;
  OwnerLook owner;
  int money;
  int fans;
  int day; // days since the company opened
  Project? project;
  RepairJob? job; // repair work in progress (never at the same time as a project)
  int jobsDone; // repair jobs finished on time
  int ideaPoints; // earned by fixing bugs, spent on items for staff
  int officeLevel; // index into [offices]
  int officeOffered; // highest office level already offered by popup

  /// Not saved: staff who are in the office but not sitting at their own desk right now
  /// (walking in, walking to the CEO). The office screen fills this; only seated staff work.
  Set<int> notAtDesk = {};
  List<Released> released;
  List<Brand> brands;
  List<Worker> workers;

  int research; // research points, earned from launches
  Set<String> unlocked; // research items done
  String? researching; // research item in progress
  int researchDaysLeft;
  int researchDaysTotal;
  Map<String, int> comboUses; // "typeId|theme" → products made with that combo
  List<Trophy> trophies;
  int debtMonths; // months in a row that ended below zero
  int lastMonthIncome;
  int lastMonthCosts;

  /// Profit so far this year (sales − monthly costs), taxed at the end of the year.
  int yearProfit;

  /// Office decorations bought in the shop (ids from `decorations` in catalog.dart); each has a lasting effect.
  Set<String> decor;

  /// Milliseconds since epoch of the last save (local or cloud); used to pick the newer save.
  int cloudSavedAt;

  /// Unlocked trophy badges: achievement id (see `achievements` in achievements.dart) → year.
  Map<String, int> achievements;

  int get rankIndex => rankIndexForFans(fans);
  int get year => yearOf(day);
  int get month => monthOf(day);
  int get salaries => workers.fold(0, (sum, w) => sum + w.salary);
  int get rent => rentForRank(rankIndex) * office.rentMult;
  Office get office => offices[officeLevel];
  int get maxStaff => office.desks;
  int get monthlyCosts => ((salaries + rent) * costInflation(year)).round();

  /// A base amount (salary, hire fee, training) in this year's money.
  int pay(int base) => (base * costInflation(year) / 100).round() * 100;

  int comboLevel(String typeId, String theme) => min(5, 1 + (comboUses['$typeId|$theme'] ?? 0));

  Map<String, dynamic> toJson() => {
        'companyName': companyName,
        'ownerName': ownerName,
        'owner': owner.toJson(),
        'money': money,
        'fans': fans,
        'day': day,
        'project': project?.toJson(),
        'job': job?.toJson(),
        'jobsDone': jobsDone,
        'ideaPoints': ideaPoints,
        'officeLevel': officeLevel,
        'officeOffered': officeOffered,
        'released': [for (final r in released) r.toJson()],
        'brands': [for (final b in brands) {'name': b.name, 'fans': b.fans}],
        'workers': [for (final w in workers) w.toJson()],
        'research': research,
        'rv': 2,
        'unlocked': unlocked.toList(),
        'researching': researching,
        'researchDaysLeft': researchDaysLeft,
        'researchDaysTotal': researchDaysTotal,
        'comboUses': comboUses,
        'trophies': [for (final t in trophies) t.toJson()],
        'debtMonths': debtMonths,
        'lastMonthIncome': lastMonthIncome,
        'lastMonthCosts': lastMonthCosts,
        'yearProfit': yearProfit,
        'decor': decor.toList(),
        'cloudSavedAt': cloudSavedAt,
        'achievements': achievements,
      };
}

// ---------------------------------------------------------------------------
// Calendar and formatting

/// Calendar year for a day count (12 months of 4 weeks per year, starting in 1960).
int yearOf(int day) => startYear + day ~/ daysPerYear;

/// 1..12
int monthOf(int day) => (day % daysPerYear) ~/ daysPerMonth + 1;

/// Day counter → "ค.ศ. 1960 · เดือน 1 · สัปดาห์ 1".
String dateLabel(int day) {
  final w = (day % daysPerMonth) ~/ 7 + 1;
  return tr('ค.ศ. ${yearOf(day)} · เดือน ${monthOf(day)} · สัปดาห์ $w', 'Year ${yearOf(day)} · Month ${monthOf(day)} · Week $w');
}

/// How long the company has been going: "เล่นมา 5 ปี 3 เดือน" / "Played 5 yr 3 mo".
String playedLabel(int day) {
  final y = day ~/ daysPerYear, m = (day % daysPerYear) ~/ daysPerMonth;
  return tr('เล่นมา $y ปี $m เดือน', 'Played $y yr $m mo');
}

/// 1234567 → "1,234,567"
String commas(int n) {
  final s = n.abs().toString();
  final out = StringBuffer(n < 0 ? '-' : '');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) out.write(',');
    out.write(s[i]);
  }
  return out.toString();
}

/// Money with sign and baht: 1500 → "฿1,500", -1500 → "-฿1,500".
String baht(int n) => n < 0 ? '-฿${commas(-n)}' : '฿${commas(n)}';

/// Months as Thai text: 6 → "6 เดือน", 18 → "1 ปี 6 เดือน", 24 → "2 ปี".
String monthsLabel(int months) {
  final y = months ~/ 12, m = months % 12;
  if (y == 0) return tr('$m เดือน', '$m mo');
  if (m == 0) return tr('$y ปี', '$y yr');
  return tr('$y ปี $m เดือน', '$y yr $m mo');
}

/// Combo counts from a save ("typeId|theme" → products made), with old theme names moved to the
/// new ones (two old themes landing on the same new one add up).
Map<String, int> _migrateCombos(Map<String, dynamic> j) {
  final out = <String, int>{};
  for (final e in j.entries) {
    final bar = e.key.indexOf('|');
    final key = bar < 0 ? e.key : '${e.key.substring(0, bar)}|${migrateTheme(e.key.substring(bar + 1))}';
    out[key] = (out[key] ?? 0) + (e.value as num).toInt();
  }
  return out;
}
