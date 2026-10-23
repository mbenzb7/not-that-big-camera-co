import 'lang.dart';
import 'dart:math';

import 'package:flutter/material.dart';

import 'game_state.dart';
import 'specs.dart';
import 'product_icon.dart';
import 'sim.dart';
import 'theme.dart';

/// Every launched product with its monthly sales. Time is paused while this is open;
/// pass [changes] to refresh the list when it changes.
class SalesScreen extends StatelessWidget {
  const SalesScreen({super.key, required this.state, this.changes});

  final GameState state;
  final Listenable? changes;

  @override
  Widget build(BuildContext context) {
    return GameBoard(
      child: AnimatedBuilder(
        animation: changes ?? const AlwaysStoppedAnimation<double>(0),
        builder: (context, _) {
          final products = [
            ...state.released.where((r) => r.onSale).toList().reversed,
            ...state.released.where((r) => !r.onSale).toList().reversed,
          ];
          final onSale = state.released.where((r) => r.onSale).toList();
          final lastMonth = onSale.fold(0, (sum, r) => sum + r.lastMonthUnits * r.profitPerUnit);

          return Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(children: [
                  const BackSquare(),
                  const SizedBox(width: 10),
                  Expanded(child: Text(tr('ยอดขาย', 'Sales'), style: thai(22, color: AppColors.cream, bold: true))),
                  Text(dateLabel(state.day), style: thai(13, color: AppColors.light)),
                ]),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(child: _stat(tr('วางขายอยู่', 'On sale'), tr('${onSale.length} ชิ้น', '${onSale.length}'))),
                  const SizedBox(width: 8),
                  Expanded(child: _stat(tr('รายได้เดือนล่าสุด', 'Last month income'), '฿${commas(lastMonth)}')),
                ]),
                const SizedBox(height: 12),
                Expanded(
                  child: products.isEmpty
                      ? Center(
                          child: Text(tr('ยังไม่มีสินค้าวางขาย\nพัฒนาสินค้าชิ้นแรกก่อนนะ', 'Nothing on sale yet\nDevelop your first product'),
                              style: thai(16, color: AppColors.light), textAlign: TextAlign.center),
                        )
                      : ListView.separated(
                          itemCount: products.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (_, i) => _ProductRow(products[i]),
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _stat(String label, String value) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(border: Border.all(color: AppColors.slateLine, width: 2)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: thai(13, color: AppColors.light)),
          Text(value, style: pixel(18, color: AppColors.yellow)),
        ]),
      );
}

class _ProductRow extends StatelessWidget {
  const _ProductRow(this.r);

  final Released r;

  @override
  Widget build(BuildContext context) {
    return PixelPanel(
      color: r.onSale ? AppColors.cream : AppColors.creamDark,
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            releasedIcon(r, 32),
            const SizedBox(width: 8),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text(r.name, style: thai(16, bold: true), maxLines: 1, softWrap: false)),
                Text(tr('รีวิว ${r.score}/40 · วางขายมา ${r.months} เดือน', 'Review ${r.score}/40 · on sale ${r.months} months'), style: thai(12, color: AppColors.muted)),
                if (r.specs.isNotEmpty)
                  SpecLine(specLabels(r.typeId, r.specs), style: thai(11, color: AppColors.muted)),
              ]),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
              color: r.onSale ? AppColors.green : AppColors.muted,
              child: Text(r.onSale ? tr('วางขาย · เหลือ ${max(0, monthsOnSaleFor(r) - r.months)} เดือน', 'On sale · ${max(0, monthsOnSaleFor(r) - r.months)} months left') : tr('เลิกขายแล้ว', 'Off the market'),
                  style: thai(12, color: r.onSale ? AppColors.ink : AppColors.cream, bold: true)),
            ),
          ]),
          const SizedBox(height: 8),
          _MonthBars(r.history, active: r.onSale),
          const SizedBox(height: 6),
          Row(children: [
            Expanded(child: _figure(tr('เดือนล่าสุด', 'Last month'), tr('${commas(r.lastMonthUnits)} ชิ้น', commas(r.lastMonthUnits)))),
            Expanded(child: _figure(tr('ขายรวม', 'Total sold'), tr('${commas(r.unitsSold)} ชิ้น', commas(r.unitsSold)))),
            Expanded(child: _figure(tr('รายได้รวม', 'Total income'), '฿${commas(r.revenue)}')),
          ]),
        ],
      ),
    );
  }

  Widget _figure(String label, String value) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: thai(12, color: AppColors.muted)),
        Text(value, style: pixel(14)),
      ]);
}

/// One small bar per month on sale, the latest on the right.
class _MonthBars extends StatelessWidget {
  const _MonthBars(this.history, {required this.active});

  final List<int> history;
  final bool active;

  @override
  Widget build(BuildContext context) {
    const height = 36.0;
    if (history.isEmpty) {
      return SizedBox(
        height: height,
        child: Center(child: Text(tr('รอยอดขายเดือนแรก…', 'Waiting for the first month of sales…'), style: thai(12, color: AppColors.muted))),
      );
    }
    final double top = max(1, history.reduce(max)).toDouble();
    final shown = history.length > 24 ? history.sublist(history.length - 24) : history;
    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < shown.length; i++)
            Container(
              width: 10,
              height: max(2.0, height * shown[i] / top),
              margin: const EdgeInsets.only(right: 3),
              color: i == shown.length - 1 && active ? AppColors.yellow : AppColors.durability,
            ),
        ],
      ),
    );
  }
}
