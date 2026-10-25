import 'dart:math';

import 'game_state.dart';
import 'lang.dart';

// Pure Dart: everything the company can make, research, hire from and compete in.

/// Something the company can develop.
class ProductType {
  const ProductType({
    required this.id,
    required this.nameTh,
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
  final String nameTh;
  String get name => L(nameTh);
  final String category; // กล้อง / เลนส์ / อุปกรณ์เสริม (show with L())
  final String icon; // file name in assets/images
  final int cost; // development budget, paid at the start
  final int months; // development time
  final int profitPerUnit;
  final String modelHint; // suggested model name
  final String? research; // research item that unlocks it (null = available from the start)
  final double volume; // units sold compared to a camera (film rolls sell in huge numbers)

  /// Real development time in months: [months] × [devTimeScale] (rounded, at least 1).
  int get devMonths => max(1, (months * devTimeScale).round());
  /// Development time in days (drives the progress bar).
  int get days => devMonths * daysPerMonth;
  /// The work size in days that points, expectations and outsider prices are measured
  /// against: the unscaled [months], so a shorter development earns the same points.
  int get workDays => months * daysPerMonth;

  /// Days the points scale is measured in: every product counts as a [pointProjectMonths] project
  /// (per phase), so cameras, lenses, accessories and film all show numbers on the same scale and
  /// can all reach 999 late in the game. Time and outsider prices still use [days] / [workDays].
  int get pointDays => pointProjectMonths * daysPerMonth * phasesFor(id).length ~/ 4;

  /// How much bigger the points scale is than this product's own work size (film and accessories
  /// ×3, lenses ×0.75): boosts and challenges are scaled by it so they keep their weight.
  double get pointFactor => pointDays / workDays;
  double get progressPerDay => 100 / days;
  bool get isCamera => category == catCamera;
}

const String catCamera = 'กล้อง';
const String catLens = 'เลนส์';
const String catAccessory = 'อุปกรณ์เสริม';
const String catFilm = 'ฟิล์ม';
const List<String> categories = [catCamera, catLens, catAccessory, catFilm];

const List<ProductType> productTypes = [
  ProductType(id: 'slr', nameTh: 'SLR', category: catCamera, icon: 'ic_slr', cost: 80000,
      months: 18, profitPerUnit: 1800, modelHint: 'SR-1'),
  ProductType(id: 'rf', nameTh: 'Rangefinder', category: catCamera, icon: 'ic_rf', cost: 60000,
      months: 18, profitPerUnit: 1600, modelHint: 'RF-1'),
  ProductType(id: 'tlr', nameTh: 'TLR', category: catCamera, icon: 'ic_tlr', cost: 55000,
      months: 18, profitPerUnit: 1500, modelHint: 'TL-1'),
  ProductType(id: 'lens50', nameTh: 'เลนส์ 50mm', category: catLens, icon: 'ic_lens50', cost: 40000,
      months: 24, profitPerUnit: 1700, modelHint: '50mm f/1.8'),
  ProductType(id: 'tele', nameTh: 'เลนส์เทเล', category: catLens, icon: 'ic_tele', cost: 55000,
      months: 24, profitPerUnit: 2000, modelHint: '135mm f/2.8'),
  ProductType(id: 'flash', nameTh: 'แฟลช', category: catAccessory, icon: 'ic_flash', cost: 15000,
      months: 6, profitPerUnit: 450, modelHint: 'F-1'),
  ProductType(id: 'film', nameTh: 'ฟิล์มม้วน', category: catFilm, icon: 'ic_film', cost: 30000,
      months: 3, profitPerUnit: 40, modelHint: 'Color 200', volume: 10),
  ProductType(id: 'tripod', nameTh: 'ขาตั้งกล้อง', category: catAccessory, icon: 'ic_tripod', cost: 12000,
      months: 6, profitPerUnit: 400, modelHint: 'T-1', research: 'tripod'),
  ProductType(id: 'zoom', nameTh: 'เลนส์ซูม', category: catLens, icon: 'ic_zoom', cost: 70000,
      months: 24, profitPerUnit: 2300, modelHint: '35-70mm', research: 'zoom'),
  ProductType(id: 'compact', nameTh: 'คอมแพ็ค', category: catCamera, icon: 'ic_compact', cost: 50000,
      months: 12, profitPerUnit: 900, modelHint: 'C-1', research: 'compact'),
  ProductType(id: 'digicompact', nameTh: 'ดิจิทัลคอมแพ็ค', category: catCamera, icon: 'ic_digicompact', cost: 150000,
      months: 15, profitPerUnit: 2000, modelHint: 'D-1', research: 'digital'),
  ProductType(id: 'dslr', nameTh: 'DSLR', category: catCamera, icon: 'ic_dslr', cost: 250000,
      months: 18, profitPerUnit: 4000, modelHint: 'D10', research: 'dslr'),
  ProductType(id: 'mirrorless', nameTh: 'Mirrorless', category: catCamera, icon: 'ic_mirrorless', cost: 320000,
      months: 18, profitPerUnit: 5000, modelHint: 'M1', research: 'mirrorless'),
  // Unlocked by later research
  ProductType(id: 'instant', nameTh: 'กล้องอินสแตนท์', category: catCamera, icon: 'ic_instant', cost: 60000,
      months: 12, profitPerUnit: 1000, modelHint: 'IN-1', research: 'instant', volume: 1.2),
  ProductType(id: 'medium', nameTh: 'กล้องมีเดียมฟอร์แมต', category: catCamera, icon: 'ic_medium', cost: 140000,
      months: 18, profitPerUnit: 4500, modelHint: 'MF-1', research: 'medium', volume: 0.35),
  ProductType(id: 'fisheye', nameTh: 'เลนส์ฟิชอาย', category: catLens, icon: 'ic_fisheye', cost: 50000,
      months: 18, profitPerUnit: 1900, modelHint: '8mm Fisheye', research: 'speciallens', volume: 0.6),
  ProductType(id: 'macro', nameTh: 'เลนส์มาโคร', category: catLens, icon: 'ic_macro', cost: 55000,
      months: 18, profitPerUnit: 2100, modelHint: '100mm Macro', research: 'speciallens', volume: 0.7),
  ProductType(id: 'action', nameTh: 'กล้องกันน้ำ', category: catCamera, icon: 'ic_action', cost: 90000,
      months: 12, profitPerUnit: 1400, modelHint: 'WP-1', research: 'action'),
  ProductType(id: 'actioncam', nameTh: 'กล้องแอคชัน', category: catCamera, icon: 'ic_actioncam', cost: 120000,
      months: 12, profitPerUnit: 2600, modelHint: 'AC-1', research: 'actioncam'),
  ProductType(id: 'gimbal', nameTh: 'กิมบอล', category: catAccessory, icon: 'ic_gimbal', cost: 40000,
      months: 6, profitPerUnit: 900, modelHint: 'G-1', research: 'gimbal'),
  ProductType(id: 'drone', nameTh: 'โดรนติดกล้อง', category: catCamera, icon: 'ic_drone', cost: 280000,
      months: 15, profitPerUnit: 4500, modelHint: 'SKY-1', research: 'drone'),
];

ProductType productTypeById(String id) => productTypes.firstWhere((t) => t.id == id);

bool isAvailable(GameState s, ProductType t) => t.research == null || s.unlocked.contains(t.research);

const List<String> themes = ['ท่องเที่ยว', 'สตรีท', 'พอร์ตเทรต', 'วิวทิวทัศน์', 'สัตว์ป่า', 'กีฬา', 'อาหาร & สินค้า', 'อีเวนต์', 'Vlog'];

/// How well a product type suits a theme: 1 = poor, 2 = okay, 3 = great. Missing pairs count as 2.
const Map<String, Map<String, int>> _comboFit = {
  'slr': {'ท่องเที่ยว': 2, 'สตรีท': 2, 'พอร์ตเทรต': 3, 'วิวทิวทัศน์': 2, 'สัตว์ป่า': 2, 'กีฬา': 3, 'อาหาร & สินค้า': 2, 'อีเวนต์': 3, 'Vlog': 1},
  'rf': {'ท่องเที่ยว': 3, 'สตรีท': 3, 'พอร์ตเทรต': 2, 'วิวทิวทัศน์': 2, 'สัตว์ป่า': 1, 'กีฬา': 1, 'อาหาร & สินค้า': 2, 'อีเวนต์': 2, 'Vlog': 1},
  'tlr': {'ท่องเที่ยว': 2, 'สตรีท': 3, 'พอร์ตเทรต': 3, 'วิวทิวทัศน์': 2, 'สัตว์ป่า': 1, 'กีฬา': 1, 'อาหาร & สินค้า': 2, 'อีเวนต์': 2, 'Vlog': 1},
  'lens50': {'ท่องเที่ยว': 2, 'สตรีท': 3, 'พอร์ตเทรต': 3, 'วิวทิวทัศน์': 1, 'สัตว์ป่า': 1, 'กีฬา': 1, 'อาหาร & สินค้า': 3, 'อีเวนต์': 2, 'Vlog': 2},
  'tele': {'ท่องเที่ยว': 2, 'สตรีท': 1, 'พอร์ตเทรต': 2, 'วิวทิวทัศน์': 2, 'สัตว์ป่า': 3, 'กีฬา': 3, 'อาหาร & สินค้า': 1, 'อีเวนต์': 2, 'Vlog': 1},
  'zoom': {'ท่องเที่ยว': 3, 'สตรีท': 2, 'พอร์ตเทรต': 2, 'วิวทิวทัศน์': 3, 'สัตว์ป่า': 2, 'กีฬา': 2, 'อาหาร & สินค้า': 2, 'อีเวนต์': 3, 'Vlog': 2},
  'flash': {'ท่องเที่ยว': 1, 'สตรีท': 2, 'พอร์ตเทรต': 3, 'วิวทิวทัศน์': 1, 'สัตว์ป่า': 1, 'กีฬา': 1, 'อาหาร & สินค้า': 3, 'อีเวนต์': 3, 'Vlog': 2},
  'film': {'ท่องเที่ยว': 3, 'สตรีท': 3, 'พอร์ตเทรต': 3, 'วิวทิวทัศน์': 2, 'สัตว์ป่า': 1, 'กีฬา': 1, 'อาหาร & สินค้า': 2, 'อีเวนต์': 2, 'Vlog': 1},
  'tripod': {'ท่องเที่ยว': 2, 'สตรีท': 1, 'พอร์ตเทรต': 2, 'วิวทิวทัศน์': 3, 'สัตว์ป่า': 2, 'กีฬา': 1, 'อาหาร & สินค้า': 3, 'อีเวนต์': 2, 'Vlog': 3},
  'compact': {'ท่องเที่ยว': 3, 'สตรีท': 3, 'พอร์ตเทรต': 2, 'วิวทิวทัศน์': 2, 'สัตว์ป่า': 1, 'กีฬา': 1, 'อาหาร & สินค้า': 2, 'อีเวนต์': 2, 'Vlog': 2},
  'digicompact': {'ท่องเที่ยว': 3, 'สตรีท': 2, 'พอร์ตเทรต': 2, 'วิวทิวทัศน์': 2, 'สัตว์ป่า': 1, 'กีฬา': 1, 'อาหาร & สินค้า': 2, 'อีเวนต์': 3, 'Vlog': 3},
  'dslr': {'ท่องเที่ยว': 2, 'สตรีท': 2, 'พอร์ตเทรต': 3, 'วิวทิวทัศน์': 2, 'สัตว์ป่า': 3, 'กีฬา': 3, 'อาหาร & สินค้า': 2, 'อีเวนต์': 3, 'Vlog': 2},
  'mirrorless': {'ท่องเที่ยว': 3, 'สตรีท': 3, 'พอร์ตเทรต': 3, 'วิวทิวทัศน์': 2, 'สัตว์ป่า': 2, 'กีฬา': 2, 'อาหาร & สินค้า': 2, 'อีเวนต์': 3, 'Vlog': 3},
  'instant': {'ท่องเที่ยว': 3, 'สตรีท': 2, 'พอร์ตเทรต': 3, 'วิวทิวทัศน์': 1, 'สัตว์ป่า': 1, 'กีฬา': 1, 'อาหาร & สินค้า': 2, 'อีเวนต์': 3, 'Vlog': 2},
  'medium': {'ท่องเที่ยว': 1, 'สตรีท': 2, 'พอร์ตเทรต': 3, 'วิวทิวทัศน์': 3, 'สัตว์ป่า': 1, 'กีฬา': 1, 'อาหาร & สินค้า': 3, 'อีเวนต์': 2, 'Vlog': 1},
  'fisheye': {'ท่องเที่ยว': 2, 'สตรีท': 3, 'พอร์ตเทรต': 1, 'วิวทิวทัศน์': 3, 'สัตว์ป่า': 1, 'กีฬา': 3, 'อาหาร & สินค้า': 1, 'อีเวนต์': 2, 'Vlog': 3},
  'macro': {'ท่องเที่ยว': 1, 'สตรีท': 1, 'พอร์ตเทรต': 2, 'วิวทิวทัศน์': 2, 'สัตว์ป่า': 3, 'กีฬา': 1, 'อาหาร & สินค้า': 3, 'อีเวนต์': 2, 'Vlog': 2},
  'action': {'ท่องเที่ยว': 3, 'สตรีท': 2, 'พอร์ตเทรต': 1, 'วิวทิวทัศน์': 2, 'สัตว์ป่า': 2, 'กีฬา': 3, 'อาหาร & สินค้า': 1, 'อีเวนต์': 1, 'Vlog': 1},
  'actioncam': {'ท่องเที่ยว': 3, 'สตรีท': 2, 'พอร์ตเทรต': 1, 'วิวทิวทัศน์': 2, 'สัตว์ป่า': 2, 'กีฬา': 3, 'อาหาร & สินค้า': 1, 'อีเวนต์': 1, 'Vlog': 3},
  'gimbal': {'ท่องเที่ยว': 3, 'สตรีท': 2, 'พอร์ตเทรต': 2, 'วิวทิวทัศน์': 2, 'สัตว์ป่า': 1, 'กีฬา': 2, 'อาหาร & สินค้า': 1, 'อีเวนต์': 3, 'Vlog': 3},
  'drone': {'ท่องเที่ยว': 3, 'สตรีท': 1, 'พอร์ตเทรต': 1, 'วิวทิวทัศน์': 3, 'สัตว์ป่า': 2, 'กีฬา': 3, 'อาหาร & สินค้า': 1, 'อีเวนต์': 2, 'Vlog': 3},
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
  const Phase(this.nameTh, this.stats, this.shortTh);
  final String nameTh;
  final List<Stat> stats; // [main, secondary]
  final String shortTh; // for the step bar on the project card
  String get name => L(nameTh);
  String get short => L(shortTh);
  Stat get main => stats.first;
}

const List<Phase> phases = [
  Phase('วางคอนเซ็ปต์ & ดีไซน์', [Stat.design, Stat.usability], 'คอนเซ็ปต์'), // ดีไซเนอร์
  Phase('ออกแบบชุดเลนส์', [Stat.optic, Stat.design], 'ชุดเลนส์'), // วิศวกรออปติก
  Phase('ประกอบกลไก & บอดี้', [Stat.durability, Stat.optic], 'กลไก'), // ช่างกลไก
  Phase('ระบบควบคุม & ทดสอบใช้งาน', [Stat.usability, Stat.durability], 'ทดสอบ'), // วิศวกรอิเล็กทรอนิกส์ (from 1980)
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
    required this.nameTh,
    required this.descriptionTh,
    required this.points,
    required this.cost,
    required this.fromYear,
    required this.months,
  });

  final String id;
  final String nameTh;
  final String descriptionTh;
  String get name => L(nameTh);
  String get description => L(descriptionTh);
  final int points; // research points needed
  final int cost; // money needed
  final int fromYear; // cannot be researched before this year
  final int months; // time it takes once started
}

const List<ResearchItem> researchItems = [
  ResearchItem(id: 'tripod', nameTh: 'ขาตั้งกล้อง', descriptionTh: 'ปลดล็อกสินค้า: ขาตั้งกล้อง (อุปกรณ์เสริม ทำเร็ว)',
      points: 10, cost: 20000, fromYear: 1960, months: 6),
  ResearchItem(id: 'zoom', nameTh: 'เลนส์ซูม', descriptionTh: 'ปลดล็อกสินค้า: เลนส์ซูม',
      points: 20, cost: 60000, fromYear: 1965, months: 9),
  ResearchItem(id: 'instant', nameTh: 'ฟิล์มอินสแตนท์', descriptionTh: 'ปลดล็อกสินค้า: กล้องอินสแตนท์ ถ่ายปุ๊บได้รูปปั๊บ',
      points: 25, cost: 80000, fromYear: 1965, months: 9),
  ResearchItem(id: 'medium', nameTh: 'มีเดียมฟอร์แมต', descriptionTh: 'ปลดล็อกสินค้า: กล้องมีเดียมฟอร์แมต (ขายน้อย กำไรต่อชิ้นสูง)',
      points: 35, cost: 150000, fromYear: 1970, months: 12),
  ResearchItem(id: 'speciallens', nameTh: 'เลนส์พิเศษ', descriptionTh: 'ปลดล็อกสินค้า: เลนส์ฟิชอาย และเลนส์มาโคร',
      points: 35, cost: 120000, fromYear: 1970, months: 12),
  ResearchItem(id: 'compact', nameTh: 'กล้องคอมแพ็ค', descriptionTh: 'ปลดล็อกสินค้า: กล้องคอมแพ็คสำหรับทุกบ้าน',
      points: 35, cost: 100000, fromYear: 1975, months: 12),
  ResearchItem(id: 'action', nameTh: 'กล้องกันน้ำ', descriptionTh: 'ปลดล็อกสินค้า: กล้องกันน้ำ พาลงทะเลได้',
      points: 45, cost: 180000, fromYear: 1980, months: 12),
  ResearchItem(id: 'af', nameTh: 'ออโต้โฟกัส', descriptionTh: 'กล้องทุกรุ่นได้แต้มพัฒนามากขึ้น · ปลดล็อกสเปก: ออโต้โฟกัส',
      points: 50, cost: 150000, fromYear: 1985, months: 15),
  ResearchItem(id: 'stabilization', nameTh: 'ระบบกันสั่น', descriptionTh: 'ปลดล็อกสเปก: กันสั่นในบอดี้ และกันสั่นในเลนส์',
      points: 60, cost: 250000, fromYear: 1994, months: 12),
  ResearchItem(id: 'digital', nameTh: 'เซนเซอร์ดิจิทัล', descriptionTh: 'ปลดล็อกสินค้า: กล้องดิจิทัลคอมแพ็ค',
      points: 70, cost: 250000, fromYear: 1995, months: 18),
  ResearchItem(id: 'dslr', nameTh: 'DSLR', descriptionTh: 'ปลดล็อกสินค้า: กล้อง DSLR',
      points: 90, cost: 400000, fromYear: 2000, months: 18),
  ResearchItem(id: 'fullframe', nameTh: 'เซนเซอร์ฟูลเฟรม', descriptionTh: 'ปลดล็อกสเปก: เซนเซอร์ฟูลเฟรม สำหรับ DSLR และ Mirrorless',
      points: 100, cost: 500000, fromYear: 2002, months: 15),
  ResearchItem(id: 'mirrorless', nameTh: 'Mirrorless', descriptionTh: 'ปลดล็อกสินค้า: กล้อง Mirrorless',
      points: 110, cost: 600000, fromYear: 2008, months: 18),
  ResearchItem(id: 'actioncam', nameTh: 'กล้องแอคชัน', descriptionTh: 'ปลดล็อกสินค้า: กล้องแอคชัน ติดหมวก ติดจักรยาน ถ่ายวิดีโอลุยได้ทุกที่',
      points: 100, cost: 450000, fromYear: 2004, months: 12),
  ResearchItem(id: 'gimbal', nameTh: 'กิมบอลกันสั่น', descriptionTh: 'ปลดล็อกสินค้า: กิมบอล (อุปกรณ์เสริม ทำเร็ว)',
      points: 90, cost: 400000, fromYear: 2010, months: 12),
  ResearchItem(id: 'drone', nameTh: 'โดรน', descriptionTh: 'ปลดล็อกสินค้า: โดรนติดกล้อง ภาพมุมสูง',
      points: 120, cost: 700000, fromYear: 2012, months: 18),
  ResearchItem(id: 'video8k', nameTh: 'วิดีโอ 8K', descriptionTh: 'ปลดล็อกสเปก: วิดีโอ 8K สำหรับกล้องดิจิทัล',
      points: 130, cost: 800000, fromYear: 2019, months: 15),
];

ResearchItem researchById(String id) => researchItems.firstWhere((r) => r.id == id);

/// Autofocus makes camera work go faster.
bool hasAutofocusBonus(GameState s, ProductType t) => s.unlocked.contains('af') && t.isCamera;

// ---------------------------------------------------------------------------
// Recruiting: pay for an ad, then pick from the people who apply

class RecruitChannel {
  const RecruitChannel(this.id, this.nameTh, this.cost, this.minLevel, this.maxLevel, this.fromYear);
  final String id;
  final String nameTh;
  String get name => L(nameTh);
  final int cost;
  final int minLevel;
  final int maxLevel;
  final int fromYear;
}

const String andromeda = 'andromeda';
const String milkyWay = 'milkyway';

/// Electronics engineers turn up this often among applicants (they were rare as one job in four).
const double elecApplicantShare = 0.35;

const List<RecruitChannel> recruitChannels = [
  // A ladder: the newspaper already finds people a little better than the starting staff (Lv3).
  RecruitChannel('newspaper', 'หนังสือพิมพ์', 5000, 3, 4, 1960),
  RecruitChannel('photoclub', 'ชมรมถ่ายภาพ', 10000, 3, 5, 1960),
  RecruitChannel('magazine', 'นิตยสารกล้อง', 20000, 4, 5, 1960),
  RecruitChannel('agency', 'บริษัทจัดหางาน', 60000, 5, 6, 1960),
  RecruitChannel('poach', 'ซื้อตัวจากคู่แข่ง', 200000, 6, 8, 1960),
  RecruitChannel('abroad', 'มหาวิทยาลัยต่างประเทศ', 400000, 7, 9, 1960),
  RecruitChannel('institute', 'สถาบันออปติกชั้นสูง', 1000000, 9, 11, 1960),
  RecruitChannel(milkyWay, 'กาแล็กซี่ทางช้างเผือก', 5000000, 10, 14, 1960), // famous camera people (parody names)
  RecruitChannel(andromeda, 'กาแล็กซี่แอนโดรเมด้า', 10000000, 12, 18, 1960), // special characters only
];

// ---------------------------------------------------------------------------
// Rivals, the yearly PhotoExpo and Camera of the Year

const List<String> rivalBrands = ['Orbis', 'Zenko', 'Hanami', 'Lumio', 'Ferro', 'Polar', 'Vanta', 'Kestrel'];

class Booth {
  const Booth(this.nameTh, this.cost, this.base);
  final String nameTh;
  String get name => L(nameTh);
  final int cost;
  final int base; // starting popularity
}

/// Booth sizes; each year the three shows get new names (see `expoEventNames` in sim.dart).
const List<Booth> booths = [
  Booth('บูธเล็ก', 50000, 20),
  Booth('บูธกลาง', 150000, 45),
  Booth('บูธใหญ่', 400000, 80),
];

const int expoCrowdBase = 4000; // people at a medium show in 1960 (all booths together)

// Show names (Thai, English); the year is added after the name.
const List<(String, String)> expoSmallNames = [
  ('ตลาดนัดกล้องชุมชน', 'Community Camera Market'),
  ('งานกล้องมือสองหน้าห้าง', 'Mall Camera Swap'),
  ('เทศกาลถ่ายรูปริมคลอง', 'Canal Photo Festival'),
  ('คาราวานกล้องสัญจร', 'Camera Caravan'),
  ('ชมรมกล้องพบปะ', 'Camera Club Meetup'),
  ('งานวัดกล้องฟิล์ม', 'Film Camera Temple Fair'),
  ('Shutter Bazaar', 'Shutter Bazaar'),
  ('Click Market', 'Click Market'),
];
const List<(String, String)> expoMediumNames = [
  ('Photo Fair Bangkok', 'Photo Fair Bangkok'),
  ('มหกรรมกล้องแห่งชาติ', 'National Camera Fest'),
  ('Lens Land Expo', 'Lens Land Expo'),
  ('Shutter Summit', 'Shutter Summit'),
  ('Aperture Week', 'Aperture Week'),
  ('Flash Festival', 'Flash Festival'),
  ('Focus Fest', 'Focus Fest'),
  ('Pixel Parade', 'Pixel Parade'),
];
const List<(String, String)> expoLargeNames = [
  ('World Camera Show', 'World Camera Show'),
  ('Tokyo Photo Grand Expo', 'Tokyo Photo Grand Expo'),
  ('Photokina-ish', 'Photokina-ish'),
  ('Global Lens Congress', 'Global Lens Congress'),
  ('Mega Shutter World', 'Mega Shutter World'),
  ('International Imaging Expo', 'International Imaging Expo'),
  ('CP+ (Camera Party Plus)', 'CP+ (Camera Party Plus)'),
  ('Galaxy Camera Expo', 'Galaxy Camera Expo'),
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

const Set<String> filmCameras = {'slr', 'rf', 'tlr', 'compact', 'film', 'instant', 'medium', 'action'}; // film rolls follow film cameras
const Set<String> pocketCameras = {'compact', 'digicompact', 'action'};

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
  1975: 'ยุคกล้องคอมแพ็คมาแล้ว! ครอบครัวทั่วไปอยากได้กล้องใช้ง่าย',
  1980: 'ยุคอิเล็กทรอนิกส์: กล้องเริ่มมีวงจรและมอเตอร์ในตัว',
  1985: 'ออโต้โฟกัสกำลังเปลี่ยนวงการ ลองวิจัยดูได้แล้ว',
  1995: 'กล้องดิจิทัลรุ่นแรกๆ เริ่มออกสู่ตลาด',
  2002: 'ดิจิทัลแทนที่ฟิล์ม! กล้องฟิล์มขายยากขึ้นมาก',
  2010: 'มือถือถ่ายรูปได้ดีแล้ว ตลาดกล้องคอมแพ็คหดตัวหนัก',
  2016: 'ฟิล์มกลับมาฮิต! กล้องฟิล์มกลับมาขายได้อีกครั้ง',
};

// ---------------------------------------------------------------------------
// Repair jobs: steady cash while no product is in development

class RepairTemplate {
  const RepairTemplate(this.titleTh, this.clientTh, this.stat, this.weeks, this.work, this.pay, {this.fromYear = 1960});
  final String titleTh;
  final String clientTh;
  String get title => L(titleTh);
  String get client => L(clientTh);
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
  const Item(this.id, this.nameTh, this.cost, this.kind, this.noteTh,
      {this.stats = const {}, this.amount = 0, this.money = false, this.icon = 'idea'});
  final String id;
  final String nameTh;
  String get name => L(nameTh);
  final int cost; // idea points, or baht when [money]
  final ItemKind kind;
  final String noteTh; // what it does, shown in the shop
  String get note => L(noteTh);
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
  const Ad(this.id, this.nameTh, this.cost, this.hype, this.fromYear, this.icon);
  final String id;
  final String nameTh;
  String get name => L(nameTh);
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
  const Decor(this.id, this.nameTh, this.cost, this.noteTh, {this.effect = '', this.value = 0, this.minOffice = 0});
  final String id; // sprite assets/images/deco_<id>.png, spot in office_layouts.dart
  final String nameTh;
  String get name => L(nameTh);
  final int cost;
  final String noteTh;
  String get note => L(noteTh);
  /// For the pricier decorations: what they do (see `decorBonus` in sim.dart) and how much.
  final String effect;
  final double value;
  /// The smallest office with room for it (0 = from the start).
  final int minOffice;
}

const List<Decor> decorations = [
  Decor('plant', 'ต้นไม้ใหญ่ฟอกอากาศ', 150000, 'บั๊กเกิดน้อยลง 10%'),
  Decor('vending', 'ตู้กดเครื่องดื่ม', 300000, 'พลังงานหมดช้าลง 10% ทุกคน'),
  Decor('sofa', 'มุมโซฟาพักผ่อน', 500000, 'พักที่บ้านสั้นลง 20%'),
  Decor('studio', 'มุมสตูดิโอถ่ายภาพ', 1200000, 'แต้มพัฒนา +5% ทุกคน'),
  Decor('showcase', 'ตู้โชว์กล้องสะสม', 2000000, 'สินค้าใหม่ทุกชิ้นเริ่มด้วยกระแส +15'),
  // Pricier ones with a sprite and a spot in every office big enough (tools/draw_office.py EXTRA_DECO).
  Decor('bonsai', 'บอนไซอายุร้อยปี', 3000000, 'บั๊กเกิดน้อยลงอีก 5%', effect: 'bugs', value: 0.05, minOffice: 0),
  Decor('espresso', 'เครื่องชงเอสเปรสโซ', 4000000, 'พลังงานหมดช้าลงอีก 5% ทุกคน', effect: 'drain', value: 0.05, minOffice: 0),
  Decor('arcade', 'ตู้เกมอาร์เคด', 6000000, 'พักที่บ้านสั้นลงอีก 10%', effect: 'rest', value: 0.1, minOffice: 0),
  Decor('clock', 'นาฬิกาตั้งพื้นโบราณ', 8000000, 'ไอเดียท้าทายสำเร็จง่ายขึ้น +5%', effect: 'challenge', value: 5, minOffice: 0),
  Decor('aquarium', 'ตู้ปลาทะเล', 12000000, 'พลังงานหมดช้าลงอีก 5% ทุกคน', effect: 'drain', value: 0.05, minOffice: 1),
  Decor('library', 'ชั้นตำราออปติกหายาก', 15000000, 'แต้มวิจัยจากสินค้าใหม่ +10%', effect: 'research', value: 0.1, minOffice: 1),
  Decor('neon', 'ป้ายไฟนีออนโลโก้บริษัท', 18000000, 'สินค้าใหม่ทุกชิ้นเริ่มด้วยกระแส +8', effect: 'hype', value: 8, minOffice: 1),
  Decor('pingpong', 'โต๊ะปิงปอง', 20000000, 'พักที่บ้านสั้นลงอีก 10%', effect: 'rest', value: 0.1, minOffice: 1),
  Decor('darkroom', 'ห้องมืดล้างฟิล์ม', 25000000, 'แต้มพัฒนา +3% ทุกคน', effect: 'points', value: 0.03, minOffice: 1),
  Decor('trophy', 'ตู้โชว์ถ้วยรางวัล', 30000000, 'แฟนจากงานประกาศรางวัล +25%', effect: 'award', value: 0.25, minOffice: 1),
  Decor('globe', 'ลูกโลกตัวแทนจำหน่าย', 35000000, 'ค่าจ้างงานซ่อม +25%', effect: 'repair', value: 0.25, minOffice: 1),
  Decor('testlab', 'ห้องแล็บทดสอบความทนทาน', 40000000, 'แก้บั๊กเร็วขึ้น 20%', effect: 'fix', value: 0.2, minOffice: 1),
  Decor('piano', 'เปียโนแกรนด์', 50000000, 'ไอเดียท้าทายสำเร็จง่ายขึ้น +5%', effect: 'challenge', value: 5, minOffice: 2),
  Decor('telescope', 'กล้องโทรทรรศน์ดาราศาสตร์', 60000000, 'หัวหน้าขั้นไฟลุกบ่อยขึ้น 30%', effect: 'boost', value: 0.3, minOffice: 2),
  Decor('vrpod', 'เครื่องฝึก VR', 70000000, 'ค่าอบรมพนักงานถูกลง 30%', effect: 'train', value: 0.3, minOffice: 2),
  Decor('museum', 'มุมพิพิธภัณฑ์กล้องโบราณ', 80000000, 'บูธในงานโชว์กล้องดึงดูดคนมากขึ้น', effect: 'expo', value: 15, minOffice: 2),
  Decor('statue', 'รูปปั้นกล้องทองคำ', 120000000, 'แฟนจากสินค้าใหม่ +10%', effect: 'fans', value: 0.1, minOffice: 2),
  Decor('robot', 'แขนหุ่นยนต์ประกอบกล้อง', 150000000, 'แต้มพัฒนา +5% ทุกคน', effect: 'points', value: 0.05, minOffice: 2),
  Decor('fountain', 'น้ำพุหินอ่อน', 200000000, 'สินค้าทุกชิ้นขายดีขึ้น 5%', effect: 'sales', value: 0.05, minOffice: 2),
  Decor('rocket', 'โมเดลจรวดอวกาศ', 300000000, 'แฟนจากสินค้าใหม่ +15%', effect: 'fans', value: 0.15, minOffice: 2),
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
/// Development takes this share of each type's [ProductType.months] (shorter since the game
/// clock slowed to 16 s a month); points and expectations still use the full months.
const double devTimeScale = 0.6;

/// Every product's points are measured as if it were an 18-month camera (see [ProductType.pointDays]).
const int pointProjectMonths = 18;
const double phasePushShare = 0.05; // push points per stat = stat × days in the phase × this (× aptitude)
const double outsiderPushMult = 0.9; // outsiders don't know our product as well
const int freelancerCost = 20000, consultantCost = 150000; // per 3 months of phase (prices +3%/year)
