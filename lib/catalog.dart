import 'game_state.dart';

// Pure Dart: everything the company can make, research, hire from and compete in.

/// Something the company can develop.
class ProductType {
  const ProductType({
    required this.id,
    required this.name,
    required this.category,
    required this.icon,
    required this.cost,
    required this.months,
    required this.profitPerUnit,
    required this.modelHint,
    this.research,
    this.volume = 1.0,
  });

  final String id;
  final String name;
  final String category; // กล้อง / เลนส์ / อุปกรณ์เสริม
  final String icon; // file name in assets/images
  final int cost; // development budget, paid at the start
  final int months; // development time
  final int profitPerUnit;
  final String modelHint; // suggested model name
  final String? research; // research item that unlocks it (null = available from the start)
  final double volume; // units sold compared to a camera (film rolls sell in huge numbers)

  int get days => months * daysPerMonth;
  double get progressPerDay => 100 / days;
  bool get isCamera => category == catCamera;
}

const String catCamera = 'กล้อง';
const String catLens = 'เลนส์';
const String catAccessory = 'อุปกรณ์เสริม';
const String catFilm = 'ฟิล์ม';
const List<String> categories = [catCamera, catLens, catAccessory, catFilm];

const List<ProductType> productTypes = [
  ProductType(id: 'slr', name: 'SLR', category: catCamera, icon: 'ic_slr', cost: 80000,
      months: 18, profitPerUnit: 1800, modelHint: 'SR-1'),
  ProductType(id: 'rf', name: 'Rangefinder', category: catCamera, icon: 'ic_rf', cost: 60000,
      months: 18, profitPerUnit: 1600, modelHint: 'RF-1'),
  ProductType(id: 'tlr', name: 'TLR', category: catCamera, icon: 'ic_tlr', cost: 55000,
      months: 18, profitPerUnit: 1500, modelHint: 'TL-1'),
  ProductType(id: 'lens50', name: 'เลนส์ 50mm', category: catLens, icon: 'ic_lens50', cost: 40000,
      months: 24, profitPerUnit: 1700, modelHint: '50mm f/1.8'),
  ProductType(id: 'tele', name: 'เลนส์เทเล', category: catLens, icon: 'ic_tele', cost: 55000,
      months: 24, profitPerUnit: 2000, modelHint: '135mm f/2.8'),
  ProductType(id: 'flash', name: 'แฟลช', category: catAccessory, icon: 'ic_flash', cost: 15000,
      months: 6, profitPerUnit: 450, modelHint: 'F-1'),
  ProductType(id: 'film', name: 'ฟิล์มม้วน', category: catFilm, icon: 'ic_film', cost: 30000,
      months: 3, profitPerUnit: 40, modelHint: 'Color 200', volume: 10),
  ProductType(id: 'tripod', name: 'ขาตั้งกล้อง', category: catAccessory, icon: 'ic_tripod', cost: 12000,
      months: 6, profitPerUnit: 400, modelHint: 'T-1', research: 'tripod'),
  ProductType(id: 'zoom', name: 'เลนส์ซูม', category: catLens, icon: 'ic_zoom', cost: 70000,
      months: 24, profitPerUnit: 2300, modelHint: '35-70mm', research: 'zoom'),
  ProductType(id: 'compact', name: 'คอมแพ็ค', category: catCamera, icon: 'ic_compact', cost: 50000,
      months: 12, profitPerUnit: 900, modelHint: 'C-1', research: 'compact'),
  ProductType(id: 'digicompact', name: 'ดิจิทัลคอมแพ็ค', category: catCamera, icon: 'ic_digicompact', cost: 150000,
      months: 15, profitPerUnit: 2000, modelHint: 'D-1', research: 'digital'),
  ProductType(id: 'dslr', name: 'DSLR', category: catCamera, icon: 'ic_dslr', cost: 250000,
      months: 18, profitPerUnit: 4000, modelHint: 'D10', research: 'dslr'),
  ProductType(id: 'mirrorless', name: 'Mirrorless', category: catCamera, icon: 'ic_mirrorless', cost: 320000,
      months: 18, profitPerUnit: 5000, modelHint: 'M1', research: 'mirrorless'),
];

ProductType productTypeById(String id) => productTypes.firstWhere((t) => t.id == id);

bool isAvailable(GameState s, ProductType t) => t.research == null || s.unlocked.contains(t.research);

const List<String> themes = ['ท่องเที่ยว', 'ครอบครัว', 'ข่าว', 'กีฬา', 'งานแต่ง', 'สตรีทโฟโต้', 'Vlog'];

/// How well a product type suits a theme: 1 = poor, 2 = okay, 3 = great. Missing pairs count as 2.
const Map<String, Map<String, int>> _comboFit = {
  'slr': {'ท่องเที่ยว': 2, 'ครอบครัว': 1, 'ข่าว': 3, 'กีฬา': 3, 'งานแต่ง': 3, 'สตรีทโฟโต้': 2, 'Vlog': 1},
  'rf': {'ท่องเที่ยว': 3, 'ครอบครัว': 2, 'ข่าว': 2, 'กีฬา': 1, 'งานแต่ง': 2, 'สตรีทโฟโต้': 3, 'Vlog': 1},
  'tlr': {'ท่องเที่ยว': 2, 'ครอบครัว': 3, 'ข่าว': 1, 'กีฬา': 1, 'งานแต่ง': 3, 'สตรีทโฟโต้': 2, 'Vlog': 1},
  'lens50': {'ท่องเที่ยว': 2, 'ครอบครัว': 2, 'ข่าว': 2, 'กีฬา': 1, 'งานแต่ง': 3, 'สตรีทโฟโต้': 3},
  'tele': {'ท่องเที่ยว': 2, 'ครอบครัว': 1, 'ข่าว': 3, 'กีฬา': 3, 'งานแต่ง': 1, 'สตรีทโฟโต้': 1},
  'zoom': {'ท่องเที่ยว': 3, 'ครอบครัว': 3, 'ข่าว': 3, 'กีฬา': 2, 'งานแต่ง': 2, 'สตรีทโฟโต้': 1, 'Vlog': 2},
  'flash': {'ท่องเที่ยว': 1, 'ครอบครัว': 3, 'ข่าว': 3, 'กีฬา': 1, 'งานแต่ง': 3, 'สตรีทโฟโต้': 1},
  'film': {'ท่องเที่ยว': 3, 'ครอบครัว': 3, 'ข่าว': 2, 'กีฬา': 1, 'งานแต่ง': 2, 'สตรีทโฟโต้': 3, 'Vlog': 1},
  'tripod': {'ท่องเที่ยว': 3, 'ครอบครัว': 2, 'ข่าว': 1, 'กีฬา': 2, 'งานแต่ง': 2, 'สตรีทโฟโต้': 1, 'Vlog': 3},
  'compact': {'ท่องเที่ยว': 3, 'ครอบครัว': 3, 'ข่าว': 1, 'กีฬา': 1, 'งานแต่ง': 1, 'สตรีทโฟโต้': 2, 'Vlog': 2},
  'digicompact': {'ท่องเที่ยว': 3, 'ครอบครัว': 3, 'ข่าว': 1, 'กีฬา': 1, 'งานแต่ง': 1, 'สตรีทโฟโต้': 2, 'Vlog': 3},
  'dslr': {'ท่องเที่ยว': 2, 'ครอบครัว': 1, 'ข่าว': 3, 'กีฬา': 3, 'งานแต่ง': 3, 'สตรีทโฟโต้': 2, 'Vlog': 2},
  'mirrorless': {'ท่องเที่ยว': 3, 'ครอบครัว': 2, 'ข่าว': 2, 'กีฬา': 2, 'งานแต่ง': 3, 'สตรีทโฟโต้': 3, 'Vlog': 3},
};

int comboFit(String typeId, String theme) => _comboFit[typeId]?[theme] ?? 2;

const List<String> comboFitLabel = ['', 'ไม่ค่อยเข้ากัน', 'พอไปได้', 'เข้ากันดีมาก'];

/// Score bonus from experience with a combo (level 1 = none, up to +1.2 at level 5).
double comboLevelBonus(int level) => (level - 1) * 0.3;

// ---------------------------------------------------------------------------
// Development phases

/// Development happens in four phases, one after another. Each phase builds two stats: its main
/// stat first (the job whose main stat it is owns the phase: ★), then a secondary one.
class Phase {
  const Phase(this.name, this.stats, this.short);
  final String name;
  final List<Stat> stats; // [main, secondary]
  final String short; // for the step bar on the project card
  Stat get main => stats.first;
}

const List<Phase> phases = [
  Phase('วางคอนเซ็ปต์ & ดีไซน์', [Stat.design, Stat.usability], 'คอนเซ็ปต์'), // ดีไซเนอร์
  Phase('ออกแบบชุดเลนส์', [Stat.optic, Stat.design], 'ชุดเลนส์'), // วิศวกรออปติก
  Phase('ประกอบกลไก & บอดี้', [Stat.durability, Stat.optic], 'กลไก'), // ช่างกลไก
  Phase('ระบบควบคุม & ทดสอบใช้งาน', [Stat.usability, Stat.durability], 'ระบบ & ทดสอบ'), // วิศวกรอิเล็กทรอนิกส์ (from 1980)
];

/// Film rolls are a small project with two phases that build colour tone and character.
const List<Phase> filmPhases = [
  Phase('ผสมสูตรอิมัลชัน', [Stat.optic, Stat.design], 'สูตรอิมัลชัน'), // โทนสี: วิศวกรออปติก
  Phase('ทดลองถ่าย & จูนลุคสี', [Stat.design, Stat.optic], 'ลุคสี'), // เอกลักษณ์: ดีไซเนอร์
];

/// The phases a product type goes through (must match `Project.phaseCount`).
List<Phase> phasesFor(String typeId) => typeId == 'film' ? filmPhases : phases;

/// How good a worker is at a phase (sum of the phase's two stats).
int phasePower(Worker w, Phase p) => p.stats.fold(0, (sum, s) => sum + (w.stats[s] ?? 0));

/// True when the phase belongs to the worker's job (its main stat is their job's main stat): ★, they
/// earn extra doing it.
bool hasAptitude(Worker w, Phase p) => p.main == w.job.main;

// ---------------------------------------------------------------------------
// Research

class ResearchItem {
  const ResearchItem({
    required this.id,
    required this.name,
    required this.description,
    required this.points,
    required this.cost,
    required this.fromYear,
    required this.months,
  });

  final String id;
  final String name;
  final String description;
  final int points; // research points needed
  final int cost; // money needed
  final int fromYear; // cannot be researched before this year
  final int months; // time it takes once started
}

const List<ResearchItem> researchItems = [
  ResearchItem(id: 'tripod', name: 'ขาตั้งกล้อง', description: 'ปลดล็อกสินค้า: ขาตั้งกล้อง (อุปกรณ์เสริม ทำเร็ว)',
      points: 10, cost: 20000, fromYear: 1960, months: 6),
  ResearchItem(id: 'zoom', name: 'เลนส์ซูม', description: 'ปลดล็อกสินค้า: เลนส์ซูม',
      points: 20, cost: 60000, fromYear: 1965, months: 9),
  ResearchItem(id: 'compact', name: 'กล้องคอมแพ็ค', description: 'ปลดล็อกสินค้า: กล้องคอมแพ็คสำหรับทุกบ้าน',
      points: 35, cost: 100000, fromYear: 1975, months: 12),
  ResearchItem(id: 'af', name: 'ออโต้โฟกัส', description: 'กล้องทุกรุ่นได้แต้มพัฒนามากขึ้น',
      points: 50, cost: 150000, fromYear: 1985, months: 15),
  ResearchItem(id: 'digital', name: 'เซนเซอร์ดิจิทัล', description: 'ปลดล็อกสินค้า: กล้องดิจิทัลคอมแพ็ค',
      points: 70, cost: 250000, fromYear: 1995, months: 18),
  ResearchItem(id: 'dslr', name: 'DSLR', description: 'ปลดล็อกสินค้า: กล้อง DSLR',
      points: 90, cost: 400000, fromYear: 2000, months: 18),
  ResearchItem(id: 'mirrorless', name: 'Mirrorless', description: 'ปลดล็อกสินค้า: กล้อง Mirrorless',
      points: 110, cost: 600000, fromYear: 2008, months: 18),
];

ResearchItem researchById(String id) => researchItems.firstWhere((r) => r.id == id);

/// Autofocus makes camera work go faster.
bool hasAutofocusBonus(GameState s, ProductType t) => s.unlocked.contains('af') && t.isCamera;

// ---------------------------------------------------------------------------
// Recruiting: pay for an ad, then pick from the people who apply

class RecruitChannel {
  const RecruitChannel(this.id, this.name, this.cost, this.minLevel, this.maxLevel, this.fromYear);
  final String id;
  final String name;
  final int cost;
  final int minLevel;
  final int maxLevel;
  final int fromYear;
}

const String andromeda = 'andromeda';

const List<RecruitChannel> recruitChannels = [
  RecruitChannel('newspaper', 'หนังสือพิมพ์', 5000, 1, 2, 1960),
  RecruitChannel('jobweb', 'เว็บสมัครงาน', 10000, 1, 3, 1995),
  RecruitChannel('magazine', 'นิตยสารกล้อง', 20000, 2, 3, 1960),
  RecruitChannel('agency', 'บริษัทจัดหางาน', 60000, 3, 4, 1960),
  RecruitChannel('poach', 'ซื้อตัวจากคู่แข่ง', 200000, 4, 6, 1960),
  RecruitChannel('abroad', 'มหาวิทยาลัยต่างประเทศ', 400000, 5, 7, 1960),
  RecruitChannel('silicon', 'ซิลิคอนวัลเลย์', 1000000, 7, 10, 1975),
  RecruitChannel(andromeda, 'กาแล็กซี่แอนโดรเมด้า', 10000000, 12, 18, 1960), // special characters only
];

// ---------------------------------------------------------------------------
// Rivals, the yearly PhotoExpo and Camera of the Year

const List<String> rivalBrands = ['Orbis', 'Zenko', 'Hanami', 'Lumio', 'Ferro', 'Polar', 'Vanta', 'Kestrel'];

class Booth {
  const Booth(this.name, this.cost, this.base);
  final String name;
  final int cost;
  final int base; // starting popularity
}

const List<Booth> booths = [
  Booth('บูธเล็ก', 50000, 20),
  Booth('บูธกลาง', 150000, 45),
  Booth('บูธใหญ่', 400000, 80),
];

const int expoMonth = 9; // PhotoExpo happens at the start of September
const int expoAwayDays = 14; // staff sent to the booth are away this long
const int maxExpoStaff = 3;
const int expoJudges = 5;
// Rewards by finishing place (1st … 5th). They grow with the booth, the votes and the years, with luck.
const List<int> expoFans = [1800, 1000, 550, 250, 100]; // new fans in 1960 for a medium booth
const List<double> boothFansMult = [0.5, 1.0, 1.8]; // small / medium / large booth
const int expoFansPerVote = 120;
const double expoFansShare = 0.04; // plus this share of our fans per vote (word of mouth)
const List<double> expoOrders = [1.8, 1.25, 0.9, 0.55, 0.3]; // shop orders, × the booth's price
const List<int> expoHype = [60, 40, 25, 15, 8]; // for the product in development
const double expoWinDemand = 1.25; // first place: products on sale sell this much more
const double expoGrowthPerYear = 0.05; // fans and orders grow with the market

// ---------------------------------------------------------------------------
// Eras: the market changes over the years

const Set<String> filmCameras = {'slr', 'rf', 'tlr', 'compact', 'film'}; // film rolls follow film cameras
const Set<String> pocketCameras = {'compact', 'digicompact'};

/// How strongly a product type sells in a given year (1.0 = normal).
double marketFactor(String typeId, int year) {
  var f = 1.0;
  if (filmCameras.contains(typeId) && year >= 2002) {
    f *= year >= 2016 && typeId != 'compact' ? 0.9 : 0.4; // digital takes over; film comes back later
  }
  if (pocketCameras.contains(typeId) && year >= 2010) f *= 0.35; // phone cameras
  if (typeId == 'digicompact' && year < 2000) f *= 0.7; // early digital is pricey
  return f;
}

/// News shown at the start of a year.
const Map<int, String> eraNews = {
  1965: 'เลนส์ซูมเริ่มเป็นที่สนใจ ลองวิจัยดูได้แล้ว',
  1975: 'ยุคกล้องคอมแพ็คมาแล้ว! ครอบครัวทั่วไปอยากได้กล้องใช้ง่าย\nประกาศหาคนที่ซิลิคอนวัลเลย์ได้แล้วด้วย',
  1980: 'ยุคอิเล็กทรอนิกส์: จ้างวิศวกรอิเล็กทรอนิกส์ได้แล้ว',
  1985: 'ออโต้โฟกัสกำลังเปลี่ยนวงการ ลองวิจัยดูได้แล้ว',
  1995: 'กล้องดิจิทัลรุ่นแรกๆ เริ่มออกสู่ตลาด\nประกาศหาคนผ่านเว็บสมัครงานได้แล้ว',
  2002: 'ดิจิทัลแทนที่ฟิล์ม! กล้องฟิล์มขายยากขึ้นมาก',
  2010: 'มือถือถ่ายรูปได้ดีแล้ว ตลาดกล้องคอมแพ็คหดตัวหนัก',
  2016: 'ฟิล์มกลับมาฮิต! กล้องฟิล์มกลับมาขายได้อีกครั้ง',
};

// ---------------------------------------------------------------------------
// Repair jobs: steady cash while no product is in development

class RepairTemplate {
  const RepairTemplate(this.title, this.client, this.stat, this.weeks, this.work, this.pay, {this.fromYear = 1960});
  final String title;
  final String client;
  final Stat stat;
  final int weeks; // deadline (the staff put in their skill once a week)
  final int work; // points needed in 1960 (grows with the years like staff do)
  final int pay; // baht in 1960 (grows a little with the years)
  final int fromYear;
}

const List<RepairTemplate> repairTemplates = [
  RepairTemplate('ซ่อมชัตเตอร์ค้าง', 'ร้านถ่ายรูปหน้าปากซอย', Stat.durability, 6, 69, 77000),
  RepairTemplate('ซ่อมวงจรแฟลช', 'ช่างภาพข่าว', Stat.usability, 6, 62, 84000),
  RepairTemplate('ล้างราในเลนส์', 'ช่างภาพงานแต่ง', Stat.optic, 9, 105, 126000),
  RepairTemplate('เปลี่ยนหนังหุ้มบอดี้ทั้งล็อต', 'สตูดิโอถ่ายภาพ', Stat.design, 9, 99, 119000),
  RepairTemplate('ตั้งระยะโฟกัสกล้องเรนจ์ไฟน์เดอร์', 'หนังสือพิมพ์รายวัน', Stat.optic, 12, 150, 182000),
  RepairTemplate('ปรับสภาพกล้องเก่าให้ขายต่อได้', 'ร้านกล้องมือสอง', Stat.usability, 12, 137, 168000),
  RepairTemplate('ซ่อมกล้องทั้งร้าน (ล็อตใหญ่)', 'ร้านกล้องในห้าง', Stat.durability, 18, 236, 315000),
  RepairTemplate('ทำสีบอดี้กล้องรุ่นพิเศษ', 'นักสะสมกล้อง', Stat.design, 12, 144, 193000),
  RepairTemplate('ทำความสะอาดเซนเซอร์', 'ช่างภาพสายวิดีโอ', Stat.optic, 6, 75, 91000, fromYear: 1995),
  RepairTemplate('กู้ไฟล์จากการ์ดเสีย', 'ช่างภาพอีเวนต์', Stat.usability, 9, 111, 140000, fromYear: 1995),
];

// ---------------------------------------------------------------------------
// Shop: items for one worker (paid with idea points or money), ads for the product in
// development (money, adds hype) and office decorations (money, lasting effects).

enum ItemKind { stats, energy, wakeUp, stamina }

class Item {
  const Item(this.id, this.name, this.cost, this.kind, this.note,
      {this.stats = const {}, this.amount = 0, this.money = false, this.icon = 'idea'});
  final String id;
  final String name;
  final int cost; // idea points, or baht when [money]
  final ItemKind kind;
  final String note; // what it does, shown in the shop
  final Map<Stat, int> stats; // for ItemKind.stats
  final int amount; // energy for ItemKind.energy
  final bool money; // paid with money instead of idea points
  final String icon; // shop icon (assets/images/shop_<icon>.png)
}

const int maxStamina = 3;

const List<Item> items = [
  Item('coffee', 'กาแฟเย็น', 3, ItemKind.energy, 'พลังงาน +40 (คนที่อยู่ออฟฟิศ)', amount: 40, icon: 'coffee'),
  Item('energy', 'เครื่องดื่มชูกำลัง', 8, ItemKind.wakeUp, 'พลังงานเต็ม 100 ถ้าอยู่บ้านก็กลับมาทำงานทันที', icon: 'can'),
  Item('pillow', 'หมอนรองคอ', 20, ItemKind.stamina, 'พลังงานหมดช้าลง 15% ถาวร (สูงสุด 3 ใบ)', icon: 'pillow'),
  Item('bread', 'ขนมปังสังขยา', 10, ItemKind.stats, 'ด้านแนวคิด: ใช้งาน +1', stats: {Stat.usability: 1}, icon: 'bread'),
  Item('chicken', 'ข้าวมันไก่', 10, ItemKind.stats, 'ด้านออกแบบ: ดีไซน์ +1', stats: {Stat.design: 1}, icon: 'rice'),
  Item('somtam', 'ส้มตำ', 10, ItemKind.stats, 'ด้านวิศวกรรม: ออปติก +1', stats: {Stat.optic: 1}, icon: 'somtam'),
  Item('thaitea', 'ชาไทย', 10, ItemKind.stats, 'ด้านทดสอบผลิต: ทนทาน +1', stats: {Stat.durability: 1}, icon: 'tea'),
  Item('lensbook', 'ตำราออกแบบเลนส์', 25, ItemKind.stats, 'ออปติก +3', stats: {Stat.optic: 3}, icon: 'book'),
  Item('uxbook', 'คู่มือออกแบบปุ่มกด', 25, ItemKind.stats, 'ใช้งาน +3', stats: {Stat.usability: 3}, icon: 'book'),
  Item('sketch', 'สมุดสเก็ตช์', 25, ItemKind.stats, 'ดีไซน์ +3', stats: {Stat.design: 3}, icon: 'book'),
  Item('tools', 'ชุดไขควงช่าง', 25, ItemKind.stats, 'ทนทาน +3', stats: {Stat.durability: 3}, icon: 'tools'),
];

/// Items paid with money (prices grow a little every year, see [shopPrice]).
const List<Item> moneyItems = [
  Item('bento', 'ข้าวกล่องพรีเมียม', 20000, ItemKind.energy, 'พลังงาน +60 (คนที่อยู่ออฟฟิศ)', amount: 60, money: true, icon: 'bento'),
  Item('spa', 'ตั๋วสปาวันหยุด', 80000, ItemKind.wakeUp, 'พลังงานเต็ม 100 ถ้าอยู่บ้านก็กลับมาทันที', money: true, icon: 'spa'),
  Item('chair', 'เก้าอี้เพื่อสุขภาพ', 150000, ItemKind.stamina, 'พลังงานหมดช้าลง 15% ถาวร (นับรวมกับหมอน สูงสุด 3)',
      money: true, icon: 'chair'),
  Item('seminar', 'สัมมนาต่างประเทศ', 250000, ItemKind.stats, 'ทุกด้าน +2',
      stats: {Stat.optic: 2, Stat.usability: 2, Stat.design: 2, Stat.durability: 2}, money: true, icon: 'plane'),
  Item('masterclass', 'คลาสกับช่างภาพระดับโลก', 600000, ItemKind.stats, 'ดีไซน์ +4 ออปติก +4',
      stats: {Stat.design: 4, Stat.optic: 4}, money: true, icon: 'medal'),
];

/// Advertising for the product in development: adds hype (more first-month sales).
class Ad {
  const Ad(this.id, this.name, this.cost, this.hype, this.fromYear, this.icon);
  final String id;
  final String name;
  final int cost; // baht in 1960 (see [shopPrice])
  final int hype;
  final int fromYear;
  final String icon;
}

const List<Ad> ads = [
  Ad('flyer', 'แจกใบปลิวหน้าร้านกล้อง', 15000, 5, 1960, 'flyer'),
  Ad('radio', 'โฆษณาวิทยุ', 40000, 12, 1960, 'radio'),
  Ad('mag', 'ลงนิตยสารกล้อง', 80000, 22, 1960, 'mag'),
  Ad('billboard', 'ป้ายบิลบอร์ดกลางเมือง', 180000, 40, 1965, 'billboard'),
  Ad('tv', 'โฆษณาทีวี', 400000, 75, 1970, 'tv'),
  Ad('web', 'แคมเปญออนไลน์ + อินฟลูเอนเซอร์', 300000, 70, 2000, 'phone'),
];

const int maxHype = 300;

/// Office decorations: bought once, shown in the office, with a lasting effect.
class Decor {
  const Decor(this.id, this.name, this.cost, this.note);
  final String id; // sprite assets/images/deco_<id>.png, spot in office_layouts.dart
  final String name;
  final int cost;
  final String note;
}

const List<Decor> decorations = [
  Decor('plant', 'ต้นไม้ใหญ่ฟอกอากาศ', 150000, 'บั๊กเกิดน้อยลง 10%'),
  Decor('vending', 'ตู้กดเครื่องดื่ม', 300000, 'พลังงานหมดช้าลง 10% ทุกคน'),
  Decor('sofa', 'มุมโซฟาพักผ่อน', 500000, 'พักที่บ้านสั้นลง 20%'),
  Decor('studio', 'มุมสตูดิโอถ่ายภาพ', 1200000, 'แต้มพัฒนา +5% ทุกคน'),
  Decor('showcase', 'ตู้โชว์กล้องสะสม', 2000000, 'สินค้าใหม่ทุกชิ้นเริ่มด้วยกระแส +15'),
];

Decor decorById(String id) => decorations.firstWhere((d) => d.id == id);

/// Money prices in the shop grow 3% a year (idea point prices don't).
int shopPrice(int baseBaht, int year) => ((baseBaht * (1 + (year - startYear) * 0.03)) / 1000).round() * 1000;

// ---------------------------------------------------------------------------
// Phase work: at the start of every phase the player picks who does it (the first phase is
// writing the proposal). That person's big push gives most of the phase's points in its two stats
// and some hype. Staff do it for free (it tires them, and they lead the phase); outsiders cost money.

class ProposalWriter {
  const ProposalWriter(this.name, this.title, this.cost, this.stats, this.level, {this.worker});
  final String name;
  final String title; // job shown on the card
  final int cost; // 0 for staff
  final Map<Stat, int> stats;
  final int level;
  final int? worker; // staff index, null for an outsider
}

const double proposalEnergy = 20; // energy a staff member spends on a phase's big push
const int homePushDays = 7; // someone resting at home can do it from home: their rest is this much longer
const double phasePushShare = 0.05; // push points per stat = stat × days in the phase × this (× aptitude)
const double outsiderPushMult = 0.9; // outsiders don't know our product as well
const int freelancerCost = 20000, consultantCost = 150000; // per 3 months of phase (prices +3%/year)
