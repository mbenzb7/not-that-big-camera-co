import 'dart:math';

import 'package:flutter/material.dart';

import 'catalog.dart';
import 'game_state.dart';
import 'lang.dart';
import 'product_icon.dart';
import 'sim.dart';
import 'specs.dart';
import 'theme.dart';
import 'trophy_widgets.dart';

/// Menu → ข้อมูล → สินค้า: every product the company ever made, newest first, filtered by
/// category; tap one for its full record (specs, points, reviews, team, awards, sales).
class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key, required this.state});
  final GameState state;

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  String? _category; // null = all

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final all = s.released.reversed.toList();
    final shown = [
      for (final r in all)
        if (_category == null || productTypeById(r.typeId).category == _category) r,
    ];
    final hof = s.released.where((r) => r.hallOfFame).length;
    final medals = s.released.fold(0, (n, r) => n + r.medals.length);
    final best = s.released.isEmpty ? 0 : s.released.map((r) => r.score).reduce(max);

    Widget chip(String? cat, String label) {
      final on = _category == cat;
      return Padding(
        padding: const EdgeInsets.only(right: 6, bottom: 6),
        child: PixelButton(
          height: 34,
          color: on ? AppColors.yellow : AppColors.creamDark,
          borderColor: on ? AppColors.brown : const Color(0xFFB8A67A),
          onTap: () => setState(() => _category = cat),
          child: Text(label, style: thai(13, bold: on)),
        ),
      );
    }

    return GameBoard(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            const BackSquare(),
            const SizedBox(width: 10),
            Expanded(child: Text(tr('สินค้าทั้งหมด', 'All Products'), style: thai(22, color: AppColors.cream, bold: true))),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _summary(tr('ผลิตแล้ว', 'Made'), '${s.released.length}')),
            const SizedBox(width: 6),
            Expanded(child: _summary('Hall of Fame', '$hof')),
            const SizedBox(width: 6),
            Expanded(child: _summary(tr('ถ้วยรางวัล', 'Awards'), '$medals')),
            const SizedBox(width: 6),
            Expanded(child: _summary(tr('คะแนนสูงสุด', 'Best score'), best == 0 ? '—' : '$best')),
          ]),
          const SizedBox(height: 10),
          Wrap(children: [
            chip(null, tr('ทั้งหมด', 'All')),
            for (final c in categories) chip(c, L(c)),
          ]),
          const SizedBox(height: 4),
          Expanded(
            child: shown.isEmpty
                ? Center(
                    child: Text(
                        s.released.isEmpty
                            ? tr('ยังไม่เคยผลิตสินค้า\nพัฒนาสินค้าชิ้นแรกก่อนนะ', 'Nothing made yet\nDevelop your first product')
                            : tr('ยังไม่มีสินค้าหมวดนี้', 'Nothing in this category yet'),
                        style: thai(16, color: AppColors.light),
                        textAlign: TextAlign.center),
                  )
                : ListView.separated(
                    itemCount: shown.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) => _row(context, shown[i]),
                  ),
          ),
        ]),
      ),
    );
  }

  Widget _summary(String label, String value) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(border: Border.all(color: AppColors.slateLine, width: 2)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text(label, style: thai(12, color: AppColors.light), maxLines: 1, softWrap: false)),
          Text(value, style: pixel(18, color: AppColors.yellow)),
        ]),
      );

  Widget _row(BuildContext context, Released r) {
    final type = productTypeById(r.typeId);
    return GestureDetector(
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ProductDetailScreen(state: widget.state, product: r))),
      child: PixelPanel(
        color: r.onSale ? AppColors.cream : AppColors.creamDark,
        padding: const EdgeInsets.all(10),
        child: Row(children: [
          releasedIcon(r, 36),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(r.name, style: thai(16, bold: true)),
              Text('${type.name} × ${L(r.theme)} · ${r.year}', style: thai(12, color: AppColors.muted)),
              if (r.medals.isNotEmpty || r.hallOfFame || r.onSale)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Wrap(spacing: 4, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                    if (r.onSale) _tag(tr('วางขาย', 'On sale'), AppColors.green, AppColors.ink),
                    if (r.hallOfFame) _tag('Hall of Fame', AppColors.yellow, AppColors.brown),
                    for (final m in _sortedMedals(r)) CupIcon(m.place, size: 16),
                  ]),
                ),
            ]),
          ),
          const SizedBox(width: 8),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('${r.score}', style: pixel(24, color: r.hallOfFame ? AppColors.red : AppColors.ink)),
            Text('/40', style: pixel(12, color: AppColors.muted)),
          ]),
        ]),
      ),
    );
  }
}

List<Medal> _sortedMedals(Released r) => List.of(r.medals)..sort((a, b) => a.place != b.place ? a.place.compareTo(b.place) : a.year.compareTo(b.year));

Widget _tag(String text, Color bg, Color fg) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      color: bg,
      child: Text(text, style: thai(11, color: fg, bold: true)),
    );

/// A stored worker / outsider name in today's language.
String _personName(String raw) {
  for (final f in famousStaff) {
    if (f.th == raw || f.en == raw) return f.name;
  }
  switch (raw) {
    case 'นักเขียนฟรีแลนซ์':
    case 'Freelance Writer':
      return tr('นักเขียนฟรีแลนซ์', 'Freelance Writer');
    case 'ที่ปรึกษาชื่อดัง':
    case 'Star Consultant':
      return tr('ที่ปรึกษาชื่อดัง', 'Star Consultant');
  }
  return L(raw);
}

/// Everything about one product.
class ProductDetailScreen extends StatelessWidget {
  const ProductDetailScreen({super.key, required this.state, required this.product});
  final GameState state;
  final Released product;

  @override
  Widget build(BuildContext context) {
    final r = product;
    final type = productTypeById(r.typeId);
    final stats = productStats(r.typeId);
    final steps = phasesFor(r.typeId);
    final fit = comboFit(r.typeId, r.theme);

    return GameBoard(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            const BackSquare(),
            const SizedBox(width: 10),
            Expanded(child: Text(tr('ข้อมูลสินค้า', 'Product Details'), style: thai(22, color: AppColors.cream, bold: true))),
          ]),
          const SizedBox(height: 10),
          Expanded(
            child: ListView(children: [
              // Header
              PixelPanel(
                child: Row(children: [
                  releasedIcon(r, 64),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(r.name, style: thai(19, bold: true)),
                      Text('${L(type.category)} · ${type.name} × ${L(r.theme)}', style: thai(14, bold: true)),
                      Text(tr('ออกขายปี ${r.year} · แบรนด์ ${r.brand}', 'Launched ${r.year} · brand ${r.brand}'), style: thai(13, color: AppColors.muted)),
                      const SizedBox(height: 4),
                      Wrap(spacing: 4, runSpacing: 4, children: [
                        if (r.hallOfFame) _tag('Hall of Fame', AppColors.yellow, AppColors.brown),
                        if (r.sequel) _tag(tr('ภาคต่อ', 'Sequel'), AppColors.slate, AppColors.cream),
                        if (r.sequelMade) _tag(tr('ทำภาคต่อแล้ว', 'Sequel made'), AppColors.slate, AppColors.cream),
                        _tag(r.onSale ? tr('วางขายอยู่', 'On sale') : tr('เลิกขายแล้ว', 'Off the market'), r.onSale ? AppColors.green : AppColors.muted,
                            r.onSale ? AppColors.ink : AppColors.cream),
                      ]),
                    ]),
                  ),
                ]),
              ),
              const SizedBox(height: 10),

              // Review
              _section(tr('รีวิว', 'Review'), [
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('${r.score}', style: pixel(36, color: r.hallOfFame ? AppColors.red : AppColors.ink)),
                  Text(' / 40', style: pixel(16, color: AppColors.muted)),
                  const Spacer(),
                  for (final v in r.reviews)
                    Container(
                      width: 34,
                      height: 34,
                      margin: const EdgeInsets.only(left: 6),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: AppColors.ink, width: 2)),
                      child: Text('$v', style: pixel(18, color: v >= 9 ? AppColors.red : AppColors.ink)),
                    ),
                ]),
                const SizedBox(height: 4),
                Text(tr('ความเข้ากันของประเภทกับธีม: ${L(comboFitLabel[fit])}', 'Type × theme fit: ${L(comboFitLabel[fit])}'), style: thai(13, color: AppColors.muted)),
                if (r.bugs >= 0) Text(tr('บั๊กที่เหลือตอนออกขาย: ${r.bugs}', 'Bugs left at launch: ${r.bugs}'), style: thai(13, color: r.bugs > 0 ? AppColors.red : AppColors.muted)),
                if (r.hype >= 0) Text(tr('กระแสตอนออกขาย: ${r.hype}', 'Hype at launch: ${r.hype}'), style: thai(13, color: AppColors.muted)),
              ]),

              // Stats
              _section(tr('ค่าในด้านต่าง ๆ', 'Stats'), [
                for (final st in stats) _statRow(r, st),
                if (r.points.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(tr('สินค้ารุ่นเก่า (ก่อนอัปเดตนี้) ไม่ได้เก็บแต้มไว้ จึงแสดงแค่คะแนน 0–10', 'Older products did not keep their points: only the 0–10 rating is shown'),
                        style: thai(12, color: AppColors.muted)),
                  ),
              ]),

              // Awards
              _section(tr('รางวัลที่ได้รับ', 'Awards'), [
                if (r.medals.isEmpty) Text(tr('ยังไม่ได้รางวัล', 'No awards'), style: thai(14, color: AppColors.muted)),
                for (final m in _sortedMedals(r))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(children: [
                      CupIcon(m.place, size: 22),
                      const SizedBox(width: 8),
                      Expanded(child: Text('${awardById(m.award).title} ${m.year}', style: thai(14, bold: m.place == 1))),
                      Text(tr('ที่ ${m.place}', ['', '1st', '2nd', '3rd'][m.place]), style: pixel(14, color: AppColors.muted)),
                    ]),
                  ),
              ]),

              // Specs
              if (r.specs.isNotEmpty)
                _section(tr('สเปก', 'Spec'), [
                  for (final g in specGroupsFor(type))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        SizedBox(width: 130, child: Text(g.label.replaceAll(RegExp(r'\s*\(.*\)'), ''), style: thai(13, color: AppColors.muted))),
                        Expanded(
                          child: Text(
                            (r.specs[g.id] ?? const []).isEmpty
                                ? '—'
                                : [for (final id in r.specs[g.id]!) if (g.options.any((o) => o.id == id)) g.option(id).label].join(', '),
                            style: thai(14),
                          ),
                        ),
                      ]),
                    ),
                ]),

              // Team
              if (r.team.isNotEmpty)
                _section(tr('ทีมพัฒนา', 'Team'), [
                  for (var k = 0; k < r.team.length && k < steps.length; k++)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        SizedBox(width: 130, child: Text(steps[k].name, style: thai(13, color: AppColors.muted))),
                        Expanded(child: Text(r.team[k] == null ? '—' : _personName(r.team[k]!), style: thai(14))),
                      ]),
                    ),
                ]),

              // Sales
              _section(tr('ยอดขาย', 'Sales'), [
                _MonthBars(r.history, active: r.onSale),
                const SizedBox(height: 6),
                _kv(tr('ขายรวม', 'Total sold'), tr('${commas(r.unitsSold)} ชิ้น', commas(r.unitsSold))),
                _kv(tr('รายได้รวม', 'Total income'), baht(r.revenue)),
                _kv(tr('กำไรต่อชิ้น', 'Profit per unit'), baht(r.profitPerUnit)),
                _kv(tr('เดือนที่ขายดีที่สุด', 'Best month'), tr('${commas(r.bestMonthUnits)} ชิ้น', commas(r.bestMonthUnits))),
                _kv(tr('เดือนล่าสุด', 'Last month'), tr('${commas(r.lastMonthUnits)} ชิ้น', commas(r.lastMonthUnits))),
                _kv(
                    tr('วางขายมาแล้ว', 'Months on sale'),
                    r.onSale
                        ? tr('${r.months} เดือน (เหลือ ${max(0, monthsOnSaleFor(r) - r.months)})', '${r.months} (${max(0, monthsOnSaleFor(r) - r.months)} left)')
                        : tr('${r.months} เดือน', '${r.months}')),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _section(String title, List<Widget> children) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: PixelPanel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(title, style: thai(16, bold: true, color: AppColors.brown)),
            const SizedBox(height: 6),
            ...children,
          ]),
        ),
      );

  Widget _kv(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 1),
        child: Row(children: [
          Expanded(child: Text(k, style: thai(14, color: AppColors.muted))),
          Text(v, style: pixel(15)),
        ]),
      );

  Widget _statRow(Released r, Stat st) {
    final rating = r.rating(st).clamp(0.0, 10.0);
    final pts = r.points[st];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(children: [
        PixelImage(statIcon(r.typeId, st), width: 20, height: 20),
        const SizedBox(width: 6),
        SizedBox(width: 84, child: Text(statName(r.typeId, st), style: thai(14, color: statColor[st]!))),
        Expanded(
          child: Container(
            height: 12,
            decoration: BoxDecoration(color: AppColors.creamDark, border: Border.all(color: AppColors.ink, width: 1)),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: rating / 10,
              child: Container(color: statColor[st]!),
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(width: 44, child: Text(pts == null ? '—' : '$pts', style: pixel(15, color: statColor[st]!), textAlign: TextAlign.right)),
        SizedBox(width: 44, child: Text(rating.toStringAsFixed(1), style: pixel(13, color: AppColors.muted), textAlign: TextAlign.right)),
      ]),
    );
  }
}

/// One small bar per month on sale (the last 36), the latest on the right.
class _MonthBars extends StatelessWidget {
  const _MonthBars(this.history, {required this.active});
  final List<int> history;
  final bool active;

  @override
  Widget build(BuildContext context) {
    const height = 40.0;
    if (history.isEmpty) {
      return SizedBox(
        height: height,
        child: Center(child: Text(tr('รอยอดขายเดือนแรก…', 'Waiting for the first month of sales…'), style: thai(12, color: AppColors.muted))),
      );
    }
    final double top = max(1, history.reduce(max)).toDouble();
    final shown = history.length > 36 ? history.sublist(history.length - 36) : history;
    return SizedBox(
      height: height,
      child: LayoutBuilder(builder: (context, box) {
        final w = min(10.0, (box.maxWidth / shown.length) - 2);
        return Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          for (var i = 0; i < shown.length; i++)
            Container(
              width: max(2.0, w),
              height: max(2.0, height * shown[i] / top),
              margin: const EdgeInsets.only(right: 2),
              color: i == shown.length - 1 && active ? AppColors.yellow : AppColors.durability,
            ),
        ]);
      }),
    );
  }
}
