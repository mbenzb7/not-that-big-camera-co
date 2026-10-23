import 'lang.dart';
import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import 'game_state.dart';
import 'owner.dart';
import 'theme.dart';

/// Magazine review: four reviewers reveal their scores one by one.
class ReviewDialog extends StatefulWidget {
  const ReviewDialog({
    super.key,
    required this.productName,
    required this.scores,
    required this.expectedUnits,
    required this.newFans,
    required this.researchPoints,
  });

  final String productName;
  final List<int> scores;
  final int expectedUnits; // rough first-month sales
  final int newFans;
  final int researchPoints;

  @override
  State<ReviewDialog> createState() => _ReviewDialogState();
}

class _ReviewDialogState extends State<ReviewDialog> {
  int _shown = 0; // how many scores are revealed
  Timer? _timer;

  /// A different panel of reviewers every time (random people, random backdrops).
  final _rnd = Random();
  late final List<OwnerLook> _faces = [for (var i = 0; i < 4; i++) OwnerLook.random(_rnd)];
  late final List<Color> _backdrops = [
    for (var i = 0; i < 4; i++)
      const [Color(0xFFA8D8EA), Color(0xFFF6C6C6), Color(0xFFC9E3B5), Color(0xFFD8CBE8), Color(0xFFFBE7A8)][_rnd.nextInt(5)],
  ];

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 500), (t) {
      if (!mounted) return;
      setState(() => _shown++);
      if (_shown > widget.scores.length) t.cancel();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.scores.fold(0, (a, b) => a + b);
    final allShown = _shown > widget.scores.length;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(14),
      child: PixelPanel(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('PHOTO WEEKLY', style: pixel(14, color: AppColors.red)),
            const SizedBox(height: 4),
            Text(tr('รีวิว ${widget.productName}', '${widget.productName} reviews'), style: thai(22, bold: true), textAlign: TextAlign.center),
            const SizedBox(height: 12),
            for (var row = 0; row < 2; row++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    for (var col = 0; col < 2; col++) ...[
                      if (col == 1) const SizedBox(width: 8),
                      Expanded(child: _reviewer(row * 2 + col)),
                    ],
                  ],
                ),
              ),
            const SizedBox(height: 6),
            AnimatedOpacity(
              opacity: allShown ? 1 : 0,
              duration: const Duration(milliseconds: 300),
              child: Column(
                children: [
                  Text('$total/40', style: pixel(48)),
                  if (total >= hallOfFameScore) ...[
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                      color: AppColors.brown,
                      child: Text(tr('เข้า Hall of Fame!', 'Hall of Fame!'), style: thai(16, color: AppColors.yellow, bold: true)),
                    ),
                    Text(tr('ทำภาคต่อ (Version ถัดไป) ได้จากหน้าพัฒนา', 'You can make a sequel (next version) from the Develop screen'),
                        style: thai(13, color: AppColors.muted), textAlign: TextAlign.center),
                  ],
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tr('แฟนใหม่ +${commas(widget.newFans)}', 'New fans +${commas(widget.newFans)}'), style: thai(15, color: AppColors.design, bold: true)),
                        Text(tr('แต้มวิจัย +${widget.researchPoints}', 'Research points +${widget.researchPoints}'), style: thai(15, color: AppColors.optic, bold: true)),
                        Text(tr('คาดว่าเดือนแรกจะขายได้ราว ${commas(widget.expectedUnits)} ชิ้น', 'Expected first-month sales: about ${commas(widget.expectedUnits)} units'), style: thai(15)),
                        Text(tr('ยอดขายจะเข้ามาทุกเดือน จนกว่าความนิยมจะหมด', 'Sales come in every month until interest fades'), style: thai(13, color: AppColors.muted)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: TextButton(
                onPressed: allShown ? () => Navigator.of(context).pop() : null,
                style: TextButton.styleFrom(
                  backgroundColor: allShown ? AppColors.green : AppColors.creamDark,
                  foregroundColor: AppColors.brown,
                  shape: const RoundedRectangleBorder(side: BorderSide(color: AppColors.brown, width: 3)),
                ),
                child: Text(tr('วางขาย!', 'Launch!'), style: thai(20, bold: true)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _reviewer(int i) {
    final revealed = _shown > i;
    return Container(
      height: 76,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: AppColors.creamDark,
        border: Border.all(color: AppColors.brown, width: 2),
      ),
      child: Row(
        children: [
          Container(
            decoration: BoxDecoration(border: Border.all(color: AppColors.brown, width: 2)),
            // the reviewer's face: the top of a random chibi person
            child: Container(
              width: 48,
              height: 48,
              color: _backdrops[i],
              child: ClipRect(
                child: OverflowBox(
                  alignment: Alignment.topCenter,
                  maxHeight: 18 * 4 + 8,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: OwnerSprite(_faces[i], scale: 4),
                  ),
                ),
              ),
            ),
          ),
          const Spacer(),
          AnimatedScale(
            scale: revealed ? 1 : 1.8,
            duration: const Duration(milliseconds: 250),
            child: AnimatedOpacity(
              opacity: revealed ? 1 : 0,
              duration: const Duration(milliseconds: 250),
              child: Text('${widget.scores[i]}', style: pixel(38, color: AppColors.optic)),
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
    );
  }
}
