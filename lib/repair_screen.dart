import 'package:flutter/material.dart';

import 'game_state.dart';
import 'sim.dart';
import 'theme.dart';

/// This month's repair job board. Pops with the chosen [RepairJob], or null.
class RepairScreen extends StatelessWidget {
  const RepairScreen({super.key, required this.state});

  final GameState state;

  @override
  Widget build(BuildContext context) {
    final offers = repairOffersFor(state);
    return GameBoard(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ScreenHeader('รับงานซ่อม', trailing: Text(baht(state.money), style: pixel(17, color: AppColors.yellow))),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(border: Border.all(color: AppColors.slateLine, width: 2)),
              child: Text(
                'งานจ้างระหว่างที่ยังไม่ได้พัฒนาสินค้า ทุกคนในออฟฟิศช่วยกันซ่อม '
                'เสร็จทันกำหนดได้เงินเต็ม ถ้าไม่ทันได้แค่บางส่วน · งานใหม่มาทุกเดือน',
                style: thai(13, color: AppColors.light),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: ListView.separated(
                itemCount: offers.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, i) => _offer(context, offers[i]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _offer(BuildContext context, RepairJob job) {
    final difficulty = repairDifficulty(state, job);
    final diffColor = [AppColors.durability, AppColors.optic, AppColors.red][difficulty];
    return PixelPanel(
      padding: const EdgeInsets.all(10),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(job.title, style: thai(16, bold: true)),
            Text('ลูกค้า: ${job.client}', style: thai(12, color: AppColors.muted)),
            const SizedBox(height: 2),
            Text('ใช้ทักษะ${statLabel[job.stat]} ${job.work} แต้ม · ภายใน ${job.weeks} สัปดาห์',
                style: thai(13, color: statColor[job.stat]!, bold: true)),
            Text('ความยาก: ${repairDifficultyLabel[difficulty]}', style: thai(13, color: diffColor, bold: true)),
          ]),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 96,
          child: PixelButton(
            height: 56,
            color: AppColors.yellow,
            borderColor: AppColors.brown,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            onTap: () => Navigator.of(context).pop(job),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('รับงาน', style: thai(15, bold: true)),
              Text(baht(job.pay), style: pixel(14, color: AppColors.brown)),
            ]),
          ),
        ),
      ]),
    );
  }
}
