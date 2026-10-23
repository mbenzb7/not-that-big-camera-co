import 'package:flutter/material.dart';

import 'lang.dart';
import 'catalog.dart';
import 'game_state.dart';
import 'name_product_screen.dart';
import 'specs.dart';
import 'theme.dart';

/// Step 2 of a new product: the detailed spec (focal length, colour, weight, mount, features;
/// film: format, kind, ISO). Pops with the new [Project] after the naming step, or null.
class SpecScreen extends StatefulWidget {
  const SpecScreen({super.key, required this.state, required this.type, required this.theme, this.sequel});

  final GameState state;
  final ProductType type;
  final String theme;
  final Released? sequel;

  @override
  State<SpecScreen> createState() => _SpecScreenState();
}

class _SpecScreenState extends State<SpecScreen> {
  late final Specs _picks = _startingSpecs();

  GameState get _s => widget.state;
  ProductType get _type => widget.type;

  /// A sequel starts from the original's spec; anything else from sensible defaults.
  Specs _startingSpecs() {
    final picks = defaultSpecs(_s, _type);
    final seq = widget.sequel;
    if (seq != null) {
      for (final e in seq.specs.entries) {
        picks[e.key] = List.of(e.value);
      }
      fixSpecs(_s, _type, picks);
    }
    return picks;
  }

  void _tap(SpecGroup g, SpecOption o) {
    setState(() {
      final picked = _picks[g.id] ?? <String>[];
      if (g.maxPicks == 1) {
        _picks[g.id] = [o.id];
      } else if (picked.contains(o.id)) {
        picked.remove(o.id);
      } else if (picked.length < g.maxPicks) {
        picked.add(o.id);
      } else {
        picked
          ..removeAt(0)
          ..add(o.id);
      }
      fixSpecs(_s, _type, _picks);
    });
  }

  Future<void> _next() async {
    final project = await Navigator.of(context).push<Project>(
      MaterialPageRoute(
        builder: (_) => NameProductScreen(
          state: _s,
          type: _type,
          theme: widget.theme,
          sequel: widget.sequel,
          specs: _picks,
        ),
      ),
    );
    if (project != null && mounted) Navigator.of(context).pop(project);
  }

  @override
  Widget build(BuildContext context) {
    final cost = projectCost(_type.id, _picks, year: _s.year);
    final profit = _type.profitPerUnit + specProfit(_type.id, _picks);
    final review = specReview(_type.id, _picks, widget.theme);

    return GameBoard(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              const BackSquare(),
              const SizedBox(width: 10),
              Text(tr('เลือกสเปก', 'Choose specs'), style: thai(22, color: AppColors.cream, bold: true)),
              const Spacer(),
              PixelImage(_type.icon, width: 32, height: 32),
            ]),
            const SizedBox(height: 4),
            Text('${_type.name} × ${L(widget.theme)}', style: thai(14, color: AppColors.light)),
            const SizedBox(height: 8),
            Expanded(
              child: ListView(
                children: [
                  for (final g in specGroupsFor(_type)) ...[
                    _group(g),
                    const SizedBox(height: 8),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              color: AppColors.brown,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tr('งบพัฒนา ${baht(cost)} · กำไรต่อชิ้น ${baht(profit)}', 'Budget ${baht(cost)} · profit per unit ${baht(profit)}'), style: thai(14, color: AppColors.cream)),
                Text(
                  tr('สเปกนี้กับธีม${widget.theme}: รีวิว ${review >= 0 ? '+' : ''}${review.toStringAsFixed(1)} ต่อคน',
                          'These specs for ${L(widget.theme)}: review ${review >= 0 ? '+' : ''}${review.toStringAsFixed(1)} each') +
                      (_type.category == catFilm ? tr(' · ฟิล์มขายได้ตลอด ไม่มีเลิกขาย', ' · film sells forever, never leaves the shops') : ''),
                  style: thai(13, color: review > 0 ? AppColors.yellow : AppColors.light),
                ),
              ]),
            ),
            const SizedBox(height: 8),
            PixelButton(
              height: 56,
              color: AppColors.green,
              borderColor: AppColors.cream,
              onTap: _next,
              child: Text(tr('ถัดไป: ตั้งชื่อสินค้า', 'Next: name the product'), style: thai(19, color: AppColors.ink, bold: true)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _group(SpecGroup g) {
    final picked = _picks[g.id] ?? const <String>[];
    final chosen = [for (final o in g.options) if (picked.contains(o.id)) o];
    return PixelPanel(
      padding: const EdgeInsets.all(10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(g.label, style: thai(15, bold: true)),
        const SizedBox(height: 6),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final o in g.options)
            if (optionFits(_type, o, _picks)) _chip(g, o, picked.contains(o.id)),
        ]),
        for (final o in chosen)
          if (optionEffect(o).isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('${o.label}: ${optionEffect(o)}', style: thai(12, color: AppColors.muted)),
            ),
      ]),
    );
  }

  Widget _chip(SpecGroup g, SpecOption o, bool selected) {
    final lock = o.lockReason(_s);
    return PixelButton(
      height: 38,
      color: selected ? AppColors.yellow : (lock == null ? AppColors.creamDark : const Color(0xFFD9D0B5)),
      borderColor: selected ? AppColors.brown : const Color(0xFFB8A67A),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      onTap: lock == null ? () => _tap(g, o) : null,
      child: Text(lock == null ? o.label : '${o.label} ($lock)',
          style: thai(13, bold: selected, color: lock == null ? AppColors.brown : AppColors.muted)),
    );
  }
}
