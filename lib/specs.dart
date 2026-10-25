import 'dart:math';

import 'catalog.dart';
import 'game_state.dart';
import 'lang.dart';

// Pure Dart: the detailed spec of a product (focal length, colour, weight, lens mount, special
// features, and for film: format, kind and ISO). Every option nudges cost, profit, review score,
// how well it suits the chosen theme, the points staff earn while developing, bugs and demand.

class SpecOption {
  const SpecOption(
    this.id,
    this.labelTh, {
    this.cost = 0,
    this.profit = 0,
    this.review = 0,
    this.demand = 1.0,
    this.themes = const {},
    this.statMult = const {},
    this.bugs = 1.0,
    this.fromYear = startYear,
    this.research,
    this.onlyWith = const {},
    this.onlyTypes = const {},
  });

  final String id;
  final String labelTh;
  String get label => L(labelTh);
  final int cost; // extra development budget
  final int profit; // extra profit per unit sold (can be negative)
  final double review; // added to every reviewer's score
  final double demand; // sales multiplier
  final Map<String, double> themes; // extra review score when the product's theme matches
  final Map<Stat, double> statMult; // points staff earn in these stats while developing
  final double bugs; // bug rate multiplier while developing
  final int fromYear;
  final String? research; // research item needed
  final Map<String, List<String>> onlyWith; // only with these options picked in other groups
  final Set<String> onlyTypes; // only on these product types (empty = every type that has the group)

  bool available(GameState s) => s.year >= fromYear && (research == null || s.unlocked.contains(research));

  /// Why it can't be picked right now, or null.
  String? lockReason(GameState s) {
    if (s.year < fromYear) return tr('ปี $fromYear', 'Year $fromYear');
    if (research != null && !s.unlocked.contains(research)) return tr('ต้องวิจัย${researchById(research!).name}', 'Needs ${researchById(research!).name}');
    return null;
  }
}

class SpecGroup {
  const SpecGroup(this.id, this.labelTh, this.options, {this.maxPicks = 1, this.optional = false});
  final String id;
  final String labelTh;
  String get label => L(labelTh);
  final List<SpecOption> options;
  final int maxPicks; // 1 = pick exactly one; more = pick up to this many
  final bool optional; // can be left empty (special features)

  SpecOption option(String id) => options.firstWhere((o) => o.id == id);
}

/// Products sharing a lens mount help each other sell: cameras with lenses, lenses with cameras.
const double mountSynergyPerProduct = 0.15;
const int mountSynergyMax = 3;

/// Film rolls sell at a steady level for their 3 years (no fade): this share of what a normal
/// product would sell in its launch month, every month. About the same total as before (a launch
/// that fades to 15%), spread evenly.
const double filmFloor = 0.26;

/// Month-to-month swing of film sales: × (1 − this … 1 + this), plus a gentle seasonal wave.
const double filmSwing = 0.45;
const double filmSeason = 0.2;

/// Film rolls share one market: each extra roll on sale takes this much from every roll.
const double filmSaturation = 0.25;

// ---------------------------------------------------------------------------
// Shared groups

const _mount = SpecGroup('mount', 'เมาท์เลนส์', [
  SpecOption('screw', 'เกลียว S', themes: {'สตรีท': 0.2}),
  SpecOption('bayonet', 'บาโยเน็ต B', cost: 10000, review: 0.2, themes: {'กีฬา': 0.2, 'สัตว์ป่า': 0.2}),
  SpecOption('wide', 'เมาท์กว้าง W', cost: 30000, review: 0.4, fromYear: 2008, themes: {'Vlog': 0.2, 'พอร์ตเทรต': 0.2}),
]);

const _bodyColor = SpecGroup('color', 'สี', [
  SpecOption('black', 'ดำ', themes: {'กีฬา': 0.3, 'สัตว์ป่า': 0.3}),
  SpecOption('silver', 'เงิน', themes: {'ท่องเที่ยว': 0.3, 'สตรีท': 0.2}),
  SpecOption('twotone', 'สองโทน', cost: 5000, profit: 50, themes: {'สตรีท': 0.3, 'อีเวนต์': 0.3}),
  SpecOption('bright', 'สีสดใส', cost: 5000, fromYear: 1985, demand: 1.05, themes: {'Vlog': 0.4, 'ท่องเที่ยว': 0.2}),
]);

const _lensColor = SpecGroup('color', 'สี', [
  SpecOption('black', 'ดำ', themes: {'สตรีท': 0.2, 'พอร์ตเทรต': 0.2}),
  SpecOption('silver', 'เงิน', themes: {'ท่องเที่ยว': 0.2, 'อีเวนต์': 0.2}),
  SpecOption('white', 'ขาว', cost: 5000, themes: {'กีฬา': 0.4, 'สัตว์ป่า': 0.3}),
]);

const _weight = SpecGroup('weight', 'น้ำหนัก', [
  SpecOption('light', 'เบากะทัดรัด',
      statMult: {Stat.usability: 1.15, Stat.durability: 0.9}, themes: {'ท่องเที่ยว': 0.2, 'Vlog': 0.2}),
  SpecOption('normal', 'มาตรฐาน'),
  SpecOption('tough', 'แข็งแรงทนทาน',
      cost: 8000, statMult: {Stat.durability: 1.15, Stat.usability: 0.9}, themes: {'กีฬา': 0.2, 'วิวทิวทัศน์': 0.2}),
]);

// ---------------------------------------------------------------------------
// Cameras

const _cameraFeatures = SpecGroup('features', 'ฟังก์ชันพิเศษ (สูงสุด 2)', [
  SpecOption('timer', 'ตั้งเวลาถ่าย', cost: 5000, review: 0.2, themes: {'วิวทิวทัศน์': 0.2}),
  SpecOption('motor', 'มอเตอร์ไดรฟ์', cost: 20000, profit: 250, review: 0.3, fromYear: 1970, statMult: {Stat.usability: 1.1}, themes: {'กีฬา': 0.4, 'สัตว์ป่า': 0.2}, onlyTypes: {'slr', 'medium'}),
  SpecOption('prism', 'ช่องมองภาพเปลี่ยนได้', cost: 15000, profit: 150, review: 0.3, themes: {'พอร์ตเทรต': 0.2, 'วิวทิวทัศน์': 0.2}, onlyTypes: {'slr'}),
  SpecOption('brightframe', 'ช่องมองภาพสว่างพิเศษ', cost: 10000, profit: 100, review: 0.3, themes: {'สตรีท': 0.4}, onlyTypes: {'rf'}),
  SpecOption('meter', 'วัดแสงในตัว', cost: 15000, profit: 150, review: 0.4, fromYear: 1965, statMult: {Stat.usability: 1.1}, bugs: 1.1, onlyTypes: {'slr', 'rf', 'tlr', 'compact', 'medium'}),
  SpecOption('weather', 'กันน้ำกันฝุ่น', cost: 25000, profit: 200, fromYear: 1980, statMult: {Stat.durability: 1.1}, themes: {'วิวทิวทัศน์': 0.3, 'กีฬา': 0.3}, onlyTypes: {'compact', 'digicompact', 'dslr', 'mirrorless'}),
  SpecOption('flash', 'แฟลชในตัว', cost: 10000, review: 0.2, fromYear: 1975, themes: {'อีเวนต์': 0.3}, onlyTypes: {'compact', 'digicompact', 'dslr', 'mirrorless'}),
  SpecOption('af', 'ออโต้โฟกัส', cost: 30000, profit: 300, review: 0.5, research: 'af', bugs: 1.2, themes: {'กีฬา': 0.3, 'สัตว์ป่า': 0.3}, onlyTypes: {'compact', 'digicompact', 'dslr', 'mirrorless'}),
  SpecOption('ibis', 'กันสั่นในบอดี้', cost: 40000, profit: 400, review: 0.5, research: 'stabilization', onlyTypes: {'digicompact', 'dslr', 'mirrorless'}),
  SpecOption('flip', 'จอพับได้', cost: 20000, fromYear: 2005, onlyWith: {'digital': ['yes']}, themes: {'Vlog': 0.5}),
  SpecOption('wifi', 'Wi-Fi ส่งรูป', cost: 15000, demand: 1.1, fromYear: 2012, onlyWith: {'digital': ['yes']}, themes: {'Vlog': 0.3, 'ท่องเที่ยว': 0.2}),
  SpecOption('video4k', 'วิดีโอ 4K', cost: 40000, profit: 300, fromYear: 2014, bugs: 1.2, onlyWith: {'digital': ['yes']}, themes: {'Vlog': 0.6}),
  SpecOption('video8k', 'วิดีโอ 8K', cost: 70000, profit: 600, review: 0.5, research: 'video8k', bugs: 1.25, onlyWith: {'digital': ['yes']}, themes: {'Vlog': 0.7}),
], maxPicks: 2, optional: true);

/// Sensor size for DSLRs and mirrorless cameras; full frame needs research.
const _sensor = SpecGroup('sensor', 'ขนาดเซนเซอร์', [
  SpecOption('apsc', 'APS-C', themes: {'ท่องเที่ยว': 0.1}),
  SpecOption('fullframe', 'ฟูลเฟรม', cost: 60000, profit: 900, review: 0.5, research: 'fullframe',
      statMult: {Stat.optic: 1.1}, themes: {'อีเวนต์': 0.3, 'พอร์ตเทรต': 0.2}),
]);

/// Medium format film size.
const _mediumFormat = SpecGroup('mformat', 'ขนาดภาพ', [
  SpecOption('645', '6×4.5', themes: {'พอร์ตเทรต': 0.2}),
  SpecOption('66', '6×6 สี่เหลี่ยม', cost: 10000, profit: 300, themes: {'พอร์ตเทรต': 0.3, 'อาหาร & สินค้า': 0.2}),
  SpecOption('67', '6×7', cost: 25000, profit: 800, review: 0.3, themes: {'วิวทิวทัศน์': 0.4, 'อีเวนต์': 0.2}),
]);

const _instantPrint = SpecGroup('print', 'ขนาดรูป', [
  SpecOption('mini', 'มินิ', demand: 1.15, themes: {'อีเวนต์': 0.3, 'Vlog': 0.2}),
  SpecOption('square', 'สี่เหลี่ยมจัตุรัส', cost: 5000, profit: 100, themes: {'สตรีท': 0.3, 'พอร์ตเทรต': 0.2}),
  SpecOption('wide', 'ภาพกว้าง', cost: 10000, profit: 200, themes: {'อีเวนต์': 0.4, 'ท่องเที่ยว': 0.2}),
]);

const _instantFeatures = SpecGroup('features', 'ฟังก์ชันพิเศษ (สูงสุด 2)', [
  SpecOption('autoexp', 'ปรับแสงอัตโนมัติ', cost: 8000, review: 0.3, statMult: {Stat.usability: 1.1}),
  SpecOption('flash', 'แฟลชในตัว', cost: 6000, review: 0.2, themes: {'อีเวนต์': 0.3, 'พอร์ตเทรต': 0.2}),
  SpecOption('mirror', 'กระจกเซลฟี่', cost: 3000, demand: 1.1, fromYear: 1990, themes: {'Vlog': 0.4}),
  SpecOption('hybrid', 'พิมพ์รูปจากมือถือได้', cost: 25000, profit: 300, fromYear: 2015, demand: 1.15, themes: {'Vlog': 0.4}),
], maxPicks: 2, optional: true);

const _actionFeatures = SpecGroup('features', 'ฟังก์ชันพิเศษ (สูงสุด 2)', [
  SpecOption('deep', 'กันน้ำลึก 30 เมตร', cost: 15000, profit: 200, statMult: {Stat.durability: 1.15}, themes: {'ท่องเที่ยว': 0.3}),
  SpecOption('ultrawide', 'เลนส์มุมกว้างพิเศษ', cost: 10000, review: 0.2, themes: {'กีฬา': 0.3, 'Vlog': 0.2}),
  SpecOption('mounts', 'ชุดตัวยึดติดหมวก/จักรยาน', cost: 5000, demand: 1.1, themes: {'กีฬา': 0.4}),
  SpecOption('eis', 'กันสั่นอิเล็กทรอนิกส์', cost: 20000, profit: 200, review: 0.3, themes: {'กีฬา': 0.2, 'Vlog': 0.3}),
  SpecOption('wifi', 'Wi-Fi ส่งรูป', cost: 15000, demand: 1.1, fromYear: 2012, themes: {'Vlog': 0.3}),
  SpecOption('video4k', 'วิดีโอ 4K', cost: 40000, profit: 300, fromYear: 2014, bugs: 1.2, themes: {'Vlog': 0.6}),
  SpecOption('video8k', 'วิดีโอ 8K', cost: 70000, profit: 600, review: 0.5, research: 'video8k', bugs: 1.25, themes: {'Vlog': 0.7}),
], maxPicks: 2, optional: true);

/// The waterproof compact (film era): no video, no Wi-Fi.
const _waterproofFeatures = SpecGroup('features', 'ฟังก์ชันพิเศษ (สูงสุด 2)', [
  SpecOption('deep', 'กันน้ำลึก 30 เมตร', cost: 15000, profit: 200, statMult: {Stat.durability: 1.15}, themes: {'ท่องเที่ยว': 0.3, 'สัตว์ป่า': 0.2}),
  SpecOption('flash', 'แฟลชในตัว', cost: 6000, review: 0.2, themes: {'อีเวนต์': 0.2}),
  SpecOption('timer', 'ตั้งเวลาถ่าย', cost: 4000, review: 0.2, themes: {'ท่องเที่ยว': 0.2}),
  SpecOption('af', 'ออโต้โฟกัส', cost: 20000, profit: 200, review: 0.4, research: 'af', themes: {'กีฬา': 0.3}, bugs: 1.15),
], maxPicks: 2, optional: true);

const _droneFeatures = SpecGroup('features', 'ฟังก์ชันพิเศษ (สูงสุด 2)', [
  SpecOption('gps', 'GPS บินกลับบ้านเอง', cost: 20000, profit: 300, review: 0.3, statMult: {Stat.usability: 1.1}, themes: {'วิวทิวทัศน์': 0.2}),
  SpecOption('avoid', 'เซนเซอร์หลบสิ่งกีดขวาง', cost: 30000, profit: 400, review: 0.4, statMult: {Stat.durability: 1.1}, bugs: 1.1),
  SpecOption('fold', 'พับเก็บได้', cost: 15000, demand: 1.15, themes: {'ท่องเที่ยว': 0.4}),
  SpecOption('video4k', 'วิดีโอ 4K', cost: 40000, profit: 300, fromYear: 2014, bugs: 1.2, themes: {'Vlog': 0.5}),
  SpecOption('video8k', 'วิดีโอ 8K', cost: 70000, profit: 600, review: 0.5, research: 'video8k', bugs: 1.25, themes: {'Vlog': 0.6}),
], maxPicks: 2, optional: true);

const _gimbalFeatures = SpecGroup('features', 'ฟังก์ชันพิเศษ (สูงสุด 2)', [
  SpecOption('track', 'ติดตามใบหน้าอัตโนมัติ', cost: 8000, profit: 100, review: 0.3, themes: {'Vlog': 0.4}),
  SpecOption('heavy', 'รับน้ำหนักกล้องใหญ่', cost: 10000, profit: 200, statMult: {Stat.durability: 1.1}, themes: {'อีเวนต์': 0.4}),
  SpecOption('fold', 'พับเก็บได้', cost: 5000, demand: 1.1, themes: {'ท่องเที่ยว': 0.3}),
], maxPicks: 2, optional: true);

// ---------------------------------------------------------------------------
// Lenses

const _focal50 = SpecGroup('focal', 'ระยะเลนส์', [
  SpecOption('28', '28mm', themes: {'วิวทิวทัศน์': 0.3, 'สตรีท': 0.3}),
  SpecOption('35', '35mm', themes: {'สตรีท': 0.4}),
  SpecOption('50', '50mm', review: 0.1, themes: {'พอร์ตเทรต': 0.2, 'อาหาร & สินค้า': 0.2}),
  SpecOption('85', '85mm', cost: 10000, profit: 200, themes: {'พอร์ตเทรต': 0.5}),
]);

const _focalTele = SpecGroup('focal', 'ระยะเลนส์', [
  SpecOption('135', '135mm', themes: {'พอร์ตเทรต': 0.2}),
  SpecOption('200', '200mm', themes: {'อีเวนต์': 0.2, 'กีฬา': 0.2}),
  SpecOption('300', '300mm', cost: 20000, profit: 500, themes: {'กีฬา': 0.5}),
  SpecOption('600', '600mm', cost: 60000, profit: 1500, demand: 0.6, fromYear: 1980, themes: {'สัตว์ป่า': 0.7}),
]);

const _focalZoom = SpecGroup('focal', 'ระยะเลนส์', [
  SpecOption('24-70', '24-70mm', themes: {'อีเวนต์': 0.3, 'ท่องเที่ยว': 0.3}),
  SpecOption('70-200', '70-200mm', cost: 20000, profit: 500, themes: {'กีฬา': 0.4, 'สัตว์ป่า': 0.3}),
  SpecOption('16-35', '16-35mm', cost: 10000, themes: {'วิวทิวทัศน์': 0.4}),
  SpecOption('18-55', '18-55mm (เลนส์คิท)', profit: -400, demand: 1.3, fromYear: 1990, themes: {'ท่องเที่ยว': 0.4, 'อาหาร & สินค้า': 0.2}),
]);

const _lensFeatures = SpecGroup('features', 'ฟังก์ชันพิเศษ (สูงสุด 2)', [
  SpecOption('fast', 'รูรับแสงกว้างพิเศษ', cost: 20000, profit: 600, statMult: {Stat.optic: 1.15}, bugs: 1.1, themes: {'พอร์ตเทรต': 0.3}),
  SpecOption('macro', 'ถ่ายมาโคร', cost: 10000, review: 0.2, fromYear: 1970, themes: {'อาหาร & สินค้า': 0.3}, onlyTypes: {'lens50', 'tele', 'zoom'}),
  SpecOption('weather', 'กันน้ำกันฝุ่น', cost: 15000, profit: 200, fromYear: 1980, themes: {'สัตว์ป่า': 0.3, 'วิวทิวทัศน์': 0.2}),
  SpecOption('af', 'ออโต้โฟกัส', cost: 25000, profit: 300, review: 0.4, research: 'af', bugs: 1.15),
  SpecOption('is', 'กันสั่นในเลนส์', cost: 30000, profit: 400, review: 0.4, research: 'stabilization', onlyTypes: {'lens50', 'tele', 'zoom', 'macro'}),
  SpecOption('quiet', 'มอเตอร์เงียบ', cost: 15000, fromYear: 2005, themes: {'Vlog': 0.4, 'สัตว์ป่า': 0.2}),
], maxPicks: 2, optional: true);

const _focalFisheye = SpecGroup('focal', 'ระยะเลนส์', [
  SpecOption('8', '8mm (ภาพวงกลม)', themes: {'สตรีท': 0.3, 'Vlog': 0.2}),
  SpecOption('15', '15mm (เต็มเฟรม)', cost: 5000, profit: 200, themes: {'กีฬา': 0.3, 'วิวทิวทัศน์': 0.3}),
]);

const _focalMacro = SpecGroup('focal', 'ระยะเลนส์', [
  SpecOption('60', '60mm', themes: {'อาหาร & สินค้า': 0.3}),
  SpecOption('100', '100mm', cost: 10000, profit: 300, review: 0.2, themes: {'อาหาร & สินค้า': 0.4}),
  SpecOption('180', '180mm', cost: 25000, profit: 700, demand: 0.7, themes: {'สัตว์ป่า': 0.3}),
]);

// ---------------------------------------------------------------------------
// Accessories

const _flashFeatures = SpecGroup('features', 'ฟังก์ชันพิเศษ (สูงสุด 2)', [
  SpecOption('swivel', 'หัวหมุนได้', cost: 3000, review: 0.2, themes: {'อีเวนต์': 0.3}),
  SpecOption('ttl', 'วัดแสงผ่านเลนส์ (TTL)', cost: 8000, profit: 80, review: 0.4, fromYear: 1975, bugs: 1.1, themes: {'อาหาร & สินค้า': 0.2}),
  SpecOption('wireless', 'สั่งงานไร้สาย', cost: 10000, profit: 100, fromYear: 2005, themes: {'อีเวนต์': 0.3, 'พอร์ตเทรต': 0.2}),
], maxPicks: 2, optional: true);

const _tripodFeatures = SpecGroup('features', 'ฟังก์ชันพิเศษ (สูงสุด 2)', [
  SpecOption('ballhead', 'หัวบอลหมุนรอบ', cost: 3000, review: 0.2, themes: {'อาหาร & สินค้า': 0.2}),
  SpecOption('carbon', 'คาร์บอนไฟเบอร์', cost: 10000, profit: 150, fromYear: 1990, statMult: {Stat.durability: 1.1}, themes: {'วิวทิวทัศน์': 0.3}),
  SpecOption('selfie', 'พับเป็นไม้เซลฟี่', cost: 5000, demand: 1.15, fromYear: 2012, themes: {'Vlog': 0.5}),
], maxPicks: 2, optional: true);

// ---------------------------------------------------------------------------
// Film rolls

const _filmFormat = SpecGroup('format', 'ขนาดฟิล์ม', [
  SpecOption('35', '35mm'),
  SpecOption('120', '120 (มีเดียมฟอร์แมต)', profit: 25, demand: 0.5, themes: {'พอร์ตเทรต': 0.3, 'วิวทิวทัศน์': 0.2}),
]);

const _filmKind = SpecGroup('kind', 'ชนิดฟิล์ม', [
  SpecOption('color', 'ฟิล์มสี', demand: 1.2, themes: {'ท่องเที่ยว': 0.3, 'อีเวนต์': 0.3}),
  SpecOption('bw', 'ขาวดำ', themes: {'สตรีท': 0.4, 'พอร์ตเทรต': 0.3}),
  SpecOption('slide', 'สไลด์', profit: 20, demand: 0.7, review: 0.2, themes: {'วิวทิวทัศน์': 0.3}),
  SpecOption('cine', 'ฟิล์มหนัง', profit: 30, demand: 0.5, onlyWith: {'format': ['35']}, themes: {'Vlog': 0.3, 'อีเวนต์': 0.3}),
]);

const _filmIso = SpecGroup('iso', 'ความไวแสง (ISO)', [
  SpecOption('160', 'ISO 160', onlyWith: {'kind': ['color', 'bw', 'slide']}, themes: {'พอร์ตเทรต': 0.3}),
  SpecOption('200', 'ISO 200', onlyWith: {'kind': ['color', 'bw', 'slide']}, themes: {'ท่องเที่ยว': 0.2, 'วิวทิวทัศน์': 0.2}),
  SpecOption('400', 'ISO 400', demand: 1.15, onlyWith: {'kind': ['color', 'bw', 'slide']}, themes: {'สตรีท': 0.2}),
  SpecOption('800', 'ISO 800', profit: 5, fromYear: 1975, onlyWith: {'kind': ['color', 'bw', 'slide']}, themes: {'กีฬา': 0.3, 'อีเวนต์': 0.2}),
  SpecOption('250d', 'ISO 250D (แสงกลางวัน)', onlyWith: {'kind': ['cine']}, themes: {'ท่องเที่ยว': 0.2}),
  SpecOption('500t', 'ISO 500T (แสงไฟ)', onlyWith: {'kind': ['cine']}, themes: {'สตรีท': 0.2, 'อีเวนต์': 0.2}),
]);

// ---------------------------------------------------------------------------

const Set<String> digitalTypes = {'digicompact', 'dslr', 'mirrorless'};
const Set<String> mountTypes = {'slr', 'rf', 'dslr', 'mirrorless', 'lens50', 'tele', 'zoom', 'fisheye', 'macro'};

/// The spec groups for a product type, in the order they are shown.
List<SpecGroup> specGroupsFor(ProductType t) {
  switch (t.id) {
    case 'film':
      return const [_filmFormat, _filmKind, _filmIso];
    case 'lens50':
      return const [_focal50, _mount, _lensColor, _weight, _lensFeatures];
    case 'tele':
      return const [_focalTele, _mount, _lensColor, _weight, _lensFeatures];
    case 'zoom':
      return const [_focalZoom, _mount, _lensColor, _weight, _lensFeatures];
    case 'flash':
      return const [_bodyColor, _weight, _flashFeatures];
    case 'tripod':
      return const [_bodyColor, _weight, _tripodFeatures];
    case 'fisheye':
      return const [_focalFisheye, _mount, _lensColor, _weight, _lensFeatures];
    case 'macro':
      return const [_focalMacro, _mount, _lensColor, _weight, _lensFeatures];
    case 'instant':
      return const [_instantPrint, _bodyColor, _weight, _instantFeatures];
    case 'medium':
      return const [_mediumFormat, _bodyColor, _weight, _cameraFeatures];
    case 'action':
      return const [_bodyColor, _weight, _waterproofFeatures];
    case 'actioncam':
      return const [_bodyColor, _weight, _actionFeatures];
    case 'drone':
      return const [_bodyColor, _weight, _droneFeatures];
    case 'gimbal':
      return const [_bodyColor, _weight, _gimbalFeatures];
    case 'dslr':
    case 'mirrorless':
      return const [_sensor, _mount, _bodyColor, _weight, _cameraFeatures];
  }
  return [if (mountTypes.contains(t.id)) _mount, _bodyColor, _weight, _cameraFeatures];
}

/// Specs chosen for a product: group id → picked option ids.
typedef Specs = Map<String, List<String>>;

/// Whether [o] fits with the other picks (e.g. cine film only in 35mm, 4K only on digital cameras).
bool optionFits(ProductType t, SpecOption o, Specs picks) {
  if (o.onlyTypes.isNotEmpty && !o.onlyTypes.contains(t.id)) return false;
  for (final e in o.onlyWith.entries) {
    if (e.key == 'digital') {
      if (!digitalTypes.contains(t.id)) return false;
      continue;
    }
    final picked = picks[e.key] ?? const [];
    if (picked.isNotEmpty && !picked.any(e.value.contains)) return false;
  }
  return true;
}

/// A complete, valid starting spec: the first option that can be picked in every required group.
Specs defaultSpecs(GameState s, ProductType t) {
  final picks = <String, List<String>>{};
  for (final g in specGroupsFor(t)) {
    if (g.optional) {
      picks[g.id] = [];
      continue;
    }
    final first = g.options.firstWhere((o) => o.available(s) && optionFits(t, o, picks), orElse: () => g.options.first);
    picks[g.id] = [first.id];
  }
  return picks;
}

/// After a pick changed, replaces picks that no longer fit (e.g. ISO 400 after switching to cine film).
void fixSpecs(GameState s, ProductType t, Specs picks) {
  for (final g in specGroupsFor(t)) {
    final kept = (picks[g.id] ?? const []).where((id) {
      final o = g.options.where((o) => o.id == id);
      return o.isNotEmpty && optionFits(t, o.first, picks);
    }).toList();
    if (kept.isEmpty && !g.optional) {
      final first = g.options.where((o) => o.available(s) && optionFits(t, o, picks));
      if (first.isNotEmpty) kept.add(first.first.id);
    }
    picks[g.id] = kept;
  }
}

/// Every picked option of a product.
List<SpecOption> pickedOptions(String typeId, Specs specs) {
  final out = <SpecOption>[];
  for (final g in specGroupsFor(productTypeById(typeId))) {
    for (final id in specs[g.id] ?? const <String>[]) {
      final o = g.options.where((o) => o.id == id);
      if (o.isNotEmpty) out.add(o.first);
    }
  }
  return out;
}

int specCost(String typeId, Specs specs) => pickedOptions(typeId, specs).fold(0, (a, o) => a + o.cost);
int specProfit(String typeId, Specs specs) => pickedOptions(typeId, specs).fold(0, (a, o) => a + o.profit);
double specDemand(String typeId, Specs specs) => pickedOptions(typeId, specs).fold(1.0, (a, o) => a * o.demand);
double specBugs(String typeId, Specs specs) => pickedOptions(typeId, specs).fold(1.0, (a, o) => a * o.bugs);

/// Points multiplier for [stat] while developing.
double specStatMult(String typeId, Specs specs, Stat stat) =>
    pickedOptions(typeId, specs).fold(1.0, (a, o) => a * (o.statMult[stat] ?? 1.0));

/// Review bonus per reviewer: the options' own bonus plus how well they suit [theme].
double specReview(String typeId, Specs specs, String theme) =>
    pickedOptions(typeId, specs).fold(0.0, (a, o) => a + o.review + (o.themes[theme] ?? 0));

/// Development budget including the spec.
/// The budget to develop a product, in the money of [year] (grows with [costInflation]).
int projectCost(String typeId, Specs specs, {int year = startYear}) =>
    ((productTypeById(typeId).cost + specCost(typeId, specs)) * costInflation(year) / 1000).round() * 1000;

/// Short text like "50mm · บาโยเน็ต B · ดำ · กันสั่นในเลนส์".
String specSummary(String typeId, Specs specs) => specLabels(typeId, specs).join(' · ');

/// The picked options' names (the default "normal" ones left out).
List<String> specLabels(String typeId, Specs specs) =>
    pickedOptions(typeId, specs).where((o) => o.id != 'normal').map((o) => o.label).toList();

/// What one option does, in a few words.
String optionEffect(SpecOption o) {
  final parts = <String>[
    if (o.cost > 0) tr('ทุน +${o.cost ~/ 1000}k', 'Budget +${o.cost ~/ 1000}k'),
    if (o.profit > 0) tr('กำไร/ชิ้น +${o.profit}', 'Profit/unit +${o.profit}'),
    if (o.profit < 0) tr('กำไร/ชิ้น ${o.profit}', 'Profit/unit ${o.profit}'),
    if (o.review > 0) tr('รีวิว +${o.review}', 'Review +${o.review}'),
    if (o.demand > 1) tr('ขายดีขึ้น', 'Sells better'),
    if (o.demand < 1) tr('ตลาดเล็กลง', 'Smaller market'),
    for (final e in o.statMult.entries) '${statLabel[e.key]} ${e.value > 1 ? '↑' : '↓'}',
    if (o.bugs > 1) tr('บั๊กง่ายขึ้น', 'More bugs'),
    if (o.themes.isNotEmpty) tr('เหมาะกับ ${o.themes.keys.map(L).join('/')}', 'Good for ${o.themes.keys.map(L).join('/')}'),
  ];
  return parts.join(' · ');
}

/// A model name that says what the product is (lenses: "85mm"; film: "Color 400", "Pan 400 120",
/// "Cine 500T"), or null to keep the usual numbered names.
String? specModelHint(String typeId, Specs specs) {
  final t = productTypeById(typeId);
  if (t.category == catLens) {
    final focal = specs['focal'];
    if (focal == null || focal.isEmpty) return null;
    if (t.id == 'fisheye') return '${focal.first}mm Fisheye';
    if (t.id == 'macro') return '${focal.first}mm Macro';
    return '${focal.first}mm';
  }
  if (t.id == 'film') {
    const names = {'color': 'Color', 'bw': 'Pan', 'slide': 'Chrome', 'cine': 'Cine'};
    final kind = names[(specs['kind'] ?? const ['color']).first] ?? 'Color';
    final iso = (specs['iso'] ?? const ['200']).first.toUpperCase();
    final medium = (specs['format'] ?? const ['35']).first == '120' ? ' 120' : '';
    return '$kind $iso$medium';
  }
  return null;
}

/// Share of the film market one roll gets when several of our rolls are on sale.
double filmShare(GameState s, Released r) {
  if (!r.evergreen) return 1.0;
  final rolls = s.released.where((o) => o.onSale && o.evergreen).length;
  return 1 / (1 + filmSaturation * max(0, rolls - 1));
}

/// Sales boost from other products on sale that share this product's lens mount.
double mountBoost(GameState s, Released r) {
  final mount = r.specs['mount'];
  if (mount == null || mount.isEmpty) return 1.0;
  final cat = productTypeById(r.typeId).category;
  final partners = s.released.where((o) =>
      o.onSale &&
      !identical(o, r) &&
      productTypeById(o.typeId).category != cat &&
      (o.specs['mount'] ?? const []).contains(mount.first));
  return 1 + mountSynergyPerProduct * partners.length.clamp(0, mountSynergyMax);
}
