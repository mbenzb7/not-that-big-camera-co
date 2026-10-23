import 'package:flutter/material.dart';

import 'cloud.dart';
import 'game_state.dart';
import 'lang.dart';
import 'owner.dart';
import 'owner_screen.dart';
import 'sim.dart';
import 'storage.dart';
import 'theme.dart';
import 'trophy_screen.dart';

/// Company overview: size, money in and out, results so far, and starting over.
class CompanyScreen extends StatelessWidget {
  const CompanyScreen({super.key, required this.state, this.onMove});

  final GameState state;
  final VoidCallback? onMove; // moves to the next office (the office screen does the move)

  Future<void> _move(BuildContext context, Office next) async {
    final ok = await confirmDialog(
      context,
      tr('ย้ายไป${next.name}?', 'Move to the ${next.name}?'),
      tr('ค่าย้าย ${baht(next.moveCost)} · โต๊ะพนักงาน ${next.desks} ตัว · ค่าเช่า x${next.rentMult}', 'Moving costs ${baht(next.moveCost)} · ${next.desks} desks · rent x${next.rentMult}'),
      tr('ย้ายเลย', 'Move now'),
    );
    if (!ok || !context.mounted) return;
    Navigator.of(context).pop();
    onMove?.call();
  }

  Future<void> _startOver(BuildContext context) async {
    final ok = await confirmDialog(
      context,
      tr('เริ่มบริษัทใหม่?', 'Start a new company?'),
      tr('ข้อมูลของ ${state.companyName} จะหายทั้งหมด และย้อนกลับไม่ได้', 'Everything about ${state.companyName} will be lost for good'),
      tr('เริ่มใหม่', 'Start over'),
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
    final nextRank = s.rankIndex < ranks.length - 1 ? rankFans[s.rankIndex + 1] : null;

    return GameBoard(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ScreenHeader(tr('บริษัท', 'Company')),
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
                      Text(tr('เจ้าของ: ${s.ownerName}', 'Owner: ${s.ownerName}'), style: thai(14, bold: true)),
                      Text(dateLabel(s.day), style: thai(13, color: AppColors.muted)),
                      Text(playedLabel(s.day), style: thai(13, color: AppColors.optic, bold: true)),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        color: AppColors.yellow,
                        child: Text('Lv${s.rankIndex + 1} · ${ranks[s.rankIndex]}', style: pixel(16)),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        nextRank == null
                            ? tr('บริษัทใหญ่ที่สุดแล้ว!', 'As big as it gets!')
                            : tr('ขั้นถัดไป ${ranks[s.rankIndex + 1]} เมื่อมีแฟน ${commas(nextRank)} คน (ตอนนี้ ${commas(s.fans)})', 'Next: ${ranks[s.rankIndex + 1]} at ${commas(nextRank)} fans (now ${commas(s.fans)})'),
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
                      Text(tr('การเงินต่อเดือน', 'Monthly money'), style: thai(16, bold: true)),
                      const SizedBox(height: 6),
                      _line(tr('เงินเดือนพนักงาน (${s.workers.length} คน)', 'Salaries (${s.workers.length} staff)'), baht(s.pay(s.salaries))),
                      _line(tr('ค่าเช่าออฟฟิศ (ตามขนาดบริษัท)', 'Office rent (by company size)'), baht(s.pay(s.rent))),
                      _line(tr('รวมค่าใช้จ่ายต่อเดือน', 'Total monthly costs'), baht(s.monthlyCosts), bold: true),
                      const Divider(color: AppColors.creamDark, thickness: 2),
                      _line(tr('เดือนที่แล้ว: รายได้จากการขาย', 'Last month: sales income'), baht(s.lastMonthIncome)),
                      _line(tr('เดือนที่แล้ว: กำไร / ขาดทุน', 'Last month: profit / loss'), net >= 0 ? '+${baht(net)}' : baht(net),
                          color: net >= 0 ? AppColors.durability : AppColors.red, bold: true),
                      if (s.debtMonths > 0)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            tr('เงินติดลบมา ${s.debtMonths} เดือน! ถ้าครบ $bankruptAfterMonths เดือนติดกัน บริษัทจะล้มละลาย', 'In the red for ${s.debtMonths} months! $bankruptAfterMonths months in a row means bankruptcy'),
                            style: thai(13, color: AppColors.red, bold: true),
                          ),
                        ),
                    ]),
                  ),
                  const SizedBox(height: 10),
                  PixelPanel(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(tr('ผลงาน', 'Track record'), style: thai(16, bold: true)),
                      const SizedBox(height: 6),
                      _line(tr('สินค้าที่ออกแล้ว', 'Products launched'), tr('${s.released.length} ชิ้น', '${s.released.length}')),
                      _line(tr('เข้า Hall of Fame', 'Hall of Fame'), tr('$hallOfFame ชิ้น', '$hallOfFame')),
                      _line(tr('ขายไปทั้งหมด', 'Units sold'), tr('${commas(totalUnits)} ชิ้น', commas(totalUnits))),
                      _line(tr('งานซ่อมที่ทำเสร็จทันกำหนด', 'Repair jobs done on time'), tr('${s.jobsDone} งาน', '${s.jobsDone}')),
                      _line(tr('ยี่ห้อ', 'Brands'), s.brands.isEmpty ? '-' : s.brands.map((b) => b.name).join(', ')),
                      if (best != null) _line(tr('ดีที่สุด', 'Best'), '${best.name} (${best.score}/40)'),
                    ]),
                  ),
                  const SizedBox(height: 10),
                  TrophyGrid(state: s),
                ],
              ),
            ),
            const SizedBox(height: 10),
            PixelButton(
              height: 52,
              color: AppColors.slate,
              borderColor: AppColors.red,
              onTap: () => _startOver(context),
              child: Text(tr('เริ่มบริษัทใหม่', 'Start a new company'), style: thai(16, color: AppColors.cream, bold: true)),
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
        Text(tr('ออฟฟิศ', 'Office'), style: thai(16, bold: true)),
        const SizedBox(height: 6),
        _line(tr('ตอนนี้', 'Now'), tr('${s.office.name} · โต๊ะ ${s.workers.length}/${s.maxStaff}', '${s.office.name} · desks ${s.workers.length}/${s.maxStaff}')),
        _line(tr('ไอเดียพอยต์', 'Idea points'), '${s.ideaPoints}'),
        if (next == null)
          Text(tr('ออฟฟิศที่ดีที่สุดแล้ว!', 'The best office already!'), style: thai(13, color: AppColors.durability, bold: true))
        else ...[
          _line(tr('ถัดไป', 'Next'), tr('${next.name} · ${next.desks} โต๊ะ', '${next.name} · ${next.desks} desks')),
          _line(tr('ย้ายได้เมื่อมีเงิน', 'Can move at'), baht(next.unlockMoney), color: canMove ? AppColors.durability : AppColors.muted),
          const SizedBox(height: 6),
          SizedBox(
            width: double.infinity,
            child: PixelButton(
              height: 44,
              color: canMove ? AppColors.yellow : AppColors.creamDark,
              borderColor: AppColors.brown,
              onTap: canMove && onMove != null ? () => _move(context, next) : null,
              child: Text(canMove ? tr('ย้ายไป${next.name} (${baht(next.moveCost)})', 'Move to the ${next.name} (${baht(next.moveCost)})') : tr('ยังย้ายไม่ได้', 'Can\'t move yet'),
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
