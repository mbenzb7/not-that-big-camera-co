import 'package:flutter/material.dart';

import 'lang.dart';
import 'catalog.dart';
import 'game_state.dart';
import 'sim.dart';
import 'theme.dart';

/// Spend research points (earned from launches) and money to start research; it takes months to finish.
/// One item at a time.
class ResearchScreen extends StatefulWidget {
  const ResearchScreen({super.key, required this.state});

  final GameState state;

  @override
  State<ResearchScreen> createState() => _ResearchScreenState();
}

class _ResearchScreenState extends State<ResearchScreen> {
  String? _message;

  GameState get _s => widget.state;

  void _research(ResearchItem r) {
    setState(() {
      final error = startResearch(_s, r);
      _message = error ?? tr('เริ่มวิจัย ${r.name} · ใช้เวลา ${monthsLabel(r.months)}', 'Started researching ${r.name} · takes ${monthsLabel(r.months)}');
    });
  }

  @override
  Widget build(BuildContext context) {
    return GameBoard(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ScreenHeader(tr('วิจัย', 'Research'), trailing: Text(baht(_s.money), style: pixel(17, color: AppColors.yellow))),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(border: Border.all(color: AppColors.slateLine, width: 2)),
              child: Row(children: [
                Expanded(
                  child: Text(tr('แต้มวิจัย (ได้จากคะแนนรีวิวทุกครั้งที่ออกสินค้า)', 'Research points (earned from reviews at every launch)'),
                      style: thai(13, color: AppColors.light)),
                ),
                Text('${_s.research}', style: pixel(24, color: AppColors.yellow)),
              ]),
            ),
            if (_s.researching != null) ...[
              const SizedBox(height: 8),
              _progress(),
            ],
            const SizedBox(height: 10),
            Expanded(
              child: ListView.separated(
                itemCount: researchItems.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, i) => _item(researchItems[i]),
              ),
            ),
            if (_message != null)
              Container(
                margin: const EdgeInsets.only(top: 6),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                color: AppColors.brown,
                child: Text(_message!, style: thai(14, color: AppColors.cream), textAlign: TextAlign.center),
              ),
          ],
        ),
      ),
    );
  }

  Widget _item(ResearchItem r) {
    final done = _s.unlocked.contains(r.id);
    final tooEarly = _s.year < r.fromYear;
    final active = _s.researching == r.id;
    final busy = _s.researching != null;
    final unlocks = productTypes.where((t) => t.research == r.id).toList();
    // A product it unlocks, or its own picture for research that unlocks a spec (res_<id>.png).
    final icon = unlocks.isEmpty ? 'res_${r.id}' : unlocks.first.icon;

    return PixelPanel(
      color: done ? AppColors.creamDark : AppColors.cream,
      padding: const EdgeInsets.all(10),
      child: Row(children: [
        Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          color: done ? AppColors.green : (tooEarly ? AppColors.creamDark : AppColors.yellow),
          child: PixelImage(icon, width: 32, height: 32),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(r.name, style: thai(16, bold: true)),
            Text(r.description, style: thai(12, color: AppColors.muted)),
            Text(
              tooEarly
                  ? tr('วิจัยได้ตั้งแต่ปี ${r.fromYear}', 'Available from ${r.fromYear}')
                  : tr('${r.points} แต้ม · ${baht(r.cost)} · ${monthsLabel(r.months)}', '${r.points} pts · ${baht(r.cost)} · ${monthsLabel(r.months)}'),
              style: thai(12, color: tooEarly ? AppColors.red : AppColors.optic, bold: true),
            ),
          ]),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 76,
          child: done
              ? Text(tr('เสร็จแล้ว', 'Done'), style: thai(14, color: AppColors.durability, bold: true), textAlign: TextAlign.center)
              : active
                  ? Text(tr('กำลังวิจัย', 'In progress'), style: thai(14, color: AppColors.optic, bold: true), textAlign: TextAlign.center)
              : PixelButton(
                  height: 44,
                  color: tooEarly || busy ? AppColors.creamDark : AppColors.yellow,
                  borderColor: AppColors.brown,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  onTap: () => _research(r),
                  child: Text(tr('วิจัย', 'Research'), style: thai(15, bold: true)),
                ),
        ),
      ]),
    );
  }

  Widget _progress() {
    final r = researchById(_s.researching!);
    final total = _s.researchDaysTotal <= 0 ? 1 : _s.researchDaysTotal;
    final done = (total - _s.researchDaysLeft) / total;
    final monthsLeft = (_s.researchDaysLeft / daysPerMonth).ceil();
    return PixelPanel(
      color: const Color(0xFFDCEBF5),
      padding: const EdgeInsets.all(10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('กำลังวิจัย: ${r.name}', 'Researching: ${r.name}'), style: thai(15, bold: true)),
        const SizedBox(height: 4),
        Container(
          height: 12,
          decoration: BoxDecoration(border: Border.all(color: AppColors.brown, width: 2)),
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: done.clamp(0.0, 1.0).toDouble(),
            child: Container(color: AppColors.optic),
          ),
        ),
        const SizedBox(height: 2),
        Text(tr('เหลืออีกราว ${monthsLabel(monthsLeft)} · วิจัยได้ทีละอย่าง', 'About ${monthsLabel(monthsLeft)} left · one at a time'), style: thai(12, color: AppColors.muted)),
      ]),
    );
  }
}
