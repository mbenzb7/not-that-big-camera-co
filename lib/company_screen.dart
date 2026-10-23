import 'package:flutter/material.dart';

import 'cloud.dart';
import 'game_state.dart';
import 'owner.dart';
import 'owner_screen.dart';
import 'sim.dart';
import 'storage.dart';
import 'theme.dart';

/// Company overview: size, money in and out, results so far, and starting over.
class CompanyScreen extends StatelessWidget {
  const CompanyScreen({super.key, required this.state, this.onMove});

  final GameState state;
  final VoidCallback? onMove; // moves to the next office (the office screen does the move)

  Future<void> _move(BuildContext context, Office next) async {
    final ok = await confirmDialog(
      context,
      'ย้ายไป${next.name}?',
      'ค่าย้าย ${baht(next.moveCost)} · โต๊ะพนักงาน ${next.desks} ตัว · ค่าเช่า x${next.rentMult}',
      'ย้ายเลย',
    );
    if (!ok || !context.mounted) return;
    Navigator.of(context).pop();
    onMove?.call();
  }

  Future<void> _startOver(BuildContext context) async {
    final ok = await confirmDialog(
      context,
      'เริ่มบริษัทใหม่?',
      'ข้อมูลของ ${state.companyName} จะหายทั้งหมด และย้อนกลับไม่ได้',
      'เริ่มใหม่',
    );
    if (!ok || !context.mounted) return;
    await deleteSave();
    await CloudSave.instance.deleteSlot(currentSlot);
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const OwnerScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = state;
    final net = s.lastMonthIncome - s.lastMonthCosts;
    final best = s.released.isEmpty ? null : s.released.reduce((a, b) => b.score > a.score ? b : a);
    final totalUnits = s.released.fold(0, (sum, r) => sum + r.unitsSold);
    final hallOfFame = s.released.where((r) => r.hallOfFame).length;
    final nextRank = s.rankIndex < ranks.length - 1 ? const [1000, 5000, 20000][s.rankIndex] : null;

    return GameBoard(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const ScreenHeader('บริษัท'),
            const SizedBox(height: 12),
            Expanded(
              child: ListView(
                children: [
                  PixelPanel(
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Container(
                        color: const Color(0xFF9CC2B4),
                        padding: const EdgeInsets.all(4),
                        child: OwnerSprite(s.owner, scale: 4),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(s.companyName, style: pixel(22)),
                      Text('เจ้าของ: ${s.ownerName}', style: thai(14, bold: true)),
                      Text(dateLabel(s.day), style: thai(13, color: AppColors.muted)),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        color: AppColors.yellow,
                        child: Text('Lv${s.rankIndex + 1} · ${ranks[s.rankIndex]}', style: pixel(16)),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        nextRank == null
                            ? 'บริษัทใหญ่ที่สุดแล้ว!'
                            : 'ขั้นถัดไป ${ranks[s.rankIndex + 1]} เมื่อมีแฟน ${commas(nextRank)} คน (ตอนนี้ ${commas(s.fans)})',
                        style: thai(13, color: AppColors.muted),
                      ),
                        ]),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 10),
                  _officePanel(context),
                  const SizedBox(height: 10),
                  PixelPanel(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('การเงินต่อเดือน', style: thai(16, bold: true)),
                      const SizedBox(height: 6),
                      _line('เงินเดือนพนักงาน (${s.workers.length} คน)', baht(s.pay(s.salaries))),
                      _line('ค่าเช่าออฟฟิศ (ตามขนาดบริษัท)', baht(s.pay(s.rent))),
                      _line('รวมค่าใช้จ่ายต่อเดือน', baht(s.monthlyCosts), bold: true),
                      const Divider(color: AppColors.creamDark, thickness: 2),
                      _line('เดือนที่แล้ว: รายได้จากการขาย', baht(s.lastMonthIncome)),
                      _line('เดือนที่แล้ว: กำไร / ขาดทุน', net >= 0 ? '+${baht(net)}' : baht(net),
                          color: net >= 0 ? AppColors.durability : AppColors.red, bold: true),
                      if (s.debtMonths > 0)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            'เงินติดลบมา ${s.debtMonths} เดือน! ถ้าครบ $bankruptAfterMonths เดือนติดกัน บริษัทจะล้มละลาย',
                            style: thai(13, color: AppColors.red, bold: true),
                          ),
                        ),
                    ]),
                  ),
                  const SizedBox(height: 10),
                  PixelPanel(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('ผลงาน', style: thai(16, bold: true)),
                      const SizedBox(height: 6),
                      _line('สินค้าที่ออกแล้ว', '${s.released.length} ชิ้น'),
                      _line('เข้า Hall of Fame', '$hallOfFame ชิ้น'),
                      _line('ขายไปทั้งหมด', '${commas(totalUnits)} ชิ้น'),
                      _line('งานซ่อมที่ทำเสร็จทันกำหนด', '${s.jobsDone} งาน'),
                      _line('ยี่ห้อ', s.brands.isEmpty ? '-' : s.brands.map((b) => b.name).join(', ')),
                      if (best != null) _line('ดีที่สุด', '${best.name} (${best.score}/40)'),
                    ]),
                  ),
                  const SizedBox(height: 10),
                  PixelPanel(
                    color: const Color(0xFFFBE7A8),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('ตู้ถ้วยรางวัล (${s.trophies.length})', style: thai(16, bold: true)),
                      const SizedBox(height: 6),
                      if (s.trophies.isEmpty)
                        Text('ยังไม่มีรางวัล · ชนะ Camera of the Year ตอนสิ้นปี หรือเป็นที่ 1 ในงาน PhotoExpo (เดือน 9)',
                            style: thai(13, color: AppColors.muted)),
                      for (final t in s.trophies.reversed)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('🏆 ${t.year} ', style: pixel(14)),
                            Expanded(
                              child: Text(t.detail.isEmpty ? t.title : '${t.title} · ${t.detail}', style: thai(13)),
                            ),
                          ]),
                        ),
                    ]),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            PixelButton(
              height: 52,
              color: AppColors.slate,
              borderColor: AppColors.red,
              onTap: () => _startOver(context),
              child: Text('เริ่มบริษัทใหม่', style: thai(16, color: AppColors.cream, bold: true)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _officePanel(BuildContext context) {
    final s = state;
    final next = nextOffice(s);
    final canMove = next != null && s.money >= next.unlockMoney;
    return PixelPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('ออฟฟิศ', style: thai(16, bold: true)),
        const SizedBox(height: 6),
        _line('ตอนนี้', '${s.office.name} · โต๊ะ ${s.workers.length}/${s.maxStaff}'),
        _line('ไอเดียพอยต์', '${s.ideaPoints}'),
        if (next == null)
          Text('ออฟฟิศที่ดีที่สุดแล้ว!', style: thai(13, color: AppColors.durability, bold: true))
        else ...[
          _line('ถัดไป', '${next.name} · ${next.desks} โต๊ะ'),
          _line('ย้ายได้เมื่อมีเงิน', baht(next.unlockMoney), color: canMove ? AppColors.durability : AppColors.muted),
          const SizedBox(height: 6),
          SizedBox(
            width: double.infinity,
            child: PixelButton(
              height: 44,
              color: canMove ? AppColors.yellow : AppColors.creamDark,
              borderColor: AppColors.brown,
              onTap: canMove && onMove != null ? () => _move(context, next) : null,
              child: Text(canMove ? 'ย้ายไป${next.name} (${baht(next.moveCost)})' : 'ยังย้ายไม่ได้',
                  style: thai(15, bold: true)),
            ),
          ),
        ],
      ]),
    );
  }

  Widget _line(String label, String value, {Color color = AppColors.brown, bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Text(label, style: thai(14, color: AppColors.muted))),
          const SizedBox(width: 8),
          Flexible(child: Text(value, style: thai(14, color: color, bold: bold), textAlign: TextAlign.right)),
        ]),
      );
}
