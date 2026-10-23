import 'package:flutter/material.dart';

import 'achievements.dart';
import 'game_state.dart';
import 'lang.dart';
import 'sim.dart';
import 'theme.dart';
import 'trophy_widgets.dart';

/// The trophy panel on the company screen: the first 18 badges (6 × 3), unlocked first.
class TrophyGrid extends StatelessWidget {
  const TrophyGrid({super.key, required this.state});
  final GameState state;

  @override
  Widget build(BuildContext context) {
    final s = state;
    checkAchievements(s); // goals met while away from the office count too
    final shown = badgeOrder(s).take(18).toList();
    return PixelPanel(
      color: const Color(0xFFFBE7A8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
            child: Text(tr('ตู้ถ้วยรางวัล', 'Trophy Case'), style: thai(16, bold: true)),
          ),
          Text('${badgeCount(s)}/${achievements.length}', style: pixel(15, color: AppColors.brown)),
        ]),
        const SizedBox(height: 8),
        _BadgeGrid(state: s, items: shown),
        const SizedBox(height: 8),
        PixelButton(
          height: 40,
          color: AppColors.creamDark,
          borderColor: AppColors.brown,
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => TrophyScreen(state: s))),
          child: Text(tr('ดูทั้งหมด', 'See all'), style: thai(14, bold: true)),
        ),
      ]),
    );
  }
}

class _BadgeGrid extends StatelessWidget {
  const _BadgeGrid({required this.state, required this.items});
  final GameState state;
  final List<Achievement> items;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      const cols = 6;
      final cell = box.maxWidth / cols;
      return Wrap(children: [
        for (final a in items)
          SizedBox(
            width: cell,
            height: cell,
            child: Center(
              child: GestureDetector(
                onTap: () => showBadgeDetail(context, state, a),
                child: Semantics(
                  button: true,
                  label: a.title,
                  child: BadgeIcon(a, unlocked: state.achievements.containsKey(a.id), size: cell * 0.86),
                ),
              ),
            ),
          ),
      ]);
    });
  }
}

/// Every badge (locked too) and the full list of cups won over the years.
class TrophyScreen extends StatelessWidget {
  const TrophyScreen({super.key, required this.state});
  final GameState state;

  @override
  Widget build(BuildContext context) {
    final s = state;
    final cups = s.trophies.reversed.toList();
    return GameBoard(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ScreenHeader(tr('ถ้วยรางวัลทั้งหมด', 'All Trophies')),
          const SizedBox(height: 10),
          Expanded(
            child: ListView(children: [
              PixelPanel(
                color: const Color(0xFFFBE7A8),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text(tr('ปลดล็อกแล้ว ${badgeCount(s)} จาก ${achievements.length}',
                      'Unlocked ${badgeCount(s)} of ${achievements.length}'),
                      style: thai(15, bold: true)),
                  const SizedBox(height: 8),
                  _BadgeGrid(state: s, items: badgeOrder(s)),
                ]),
              ),
              const SizedBox(height: 10),
              PixelPanel(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text(tr('ประวัติรางวัลประจำปี (${cups.length})', 'Awards by year (${cups.length})'),
                      style: thai(15, bold: true)),
                  const SizedBox(height: 6),
                  if (cups.isEmpty)
                    Text(
                        tr('ยังไม่มี · ติด 1 ใน 3 ในงานประกาศรางวัลต้นปี หรือมีคนมาบูธเยอะที่สุดในงานโชว์กล้อง (เดือน 9)',
                            'None yet: finish top 3 at the awards (start of the year) or draw the biggest crowd at the camera show (month 9)'),
                        style: thai(13, color: AppColors.muted)),
                  for (final t in cups) _cupLine(t),
                ]),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

Widget _cupLine(Trophy t) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CupIcon(t.place, size: 18),
        const SizedBox(width: 6),
        Text('${t.year} ', style: pixel(14)),
        Expanded(
          child: Text(
              '${_trophyTitle(t)}${t.place > 1 ? tr(' (ที่ ${t.place})', ' (#${t.place})') : ''}'
              '${t.detail.isEmpty ? '' : ' · ${t.detail}'}',
              style: thai(13)),
        ),
      ]),
    );

/// The cup's title in the current language (award cups are rebuilt from their award id).
String _trophyTitle(Trophy t) {
  if (t.kind.startsWith('award:')) return '${awardById(t.kind.substring(6)).title} ${t.year}';
  return t.title;
}

/// Popup with a badge's details.
Future<void> showBadgeDetail(BuildContext context, GameState s, Achievement a) {
  final year = s.achievements[a.id];
  final cups = trophiesFor(s, a);
  const tierName = {
    BadgeTier.bronze: ('ทองแดง', 'Bronze'),
    BadgeTier.silver: ('เงิน', 'Silver'),
    BadgeTier.gold: ('ทอง', 'Gold'),
    BadgeTier.platinum: ('แพลทินัม', 'Platinum'),
  };
  final tier = tierName[a.tier]!;
  return showDialog<void>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 34, vertical: 80),
      child: PixelPanel(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Center(child: BadgeIcon(a, unlocked: year != null, size: 110)),
          const SizedBox(height: 10),
          Text(a.title, style: thai(20, bold: true), textAlign: TextAlign.center),
          Text(tr('ระดับ${tier.$1}', '${tier.$2} badge'), style: thai(13, color: AppColors.muted), textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text(a.description, style: thai(15), textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 6),
            color: year != null ? AppColors.yellow : AppColors.creamDark,
            child: Text(
              year != null ? tr('ได้รับเมื่อปี $year', 'Unlocked in $year') : tr('ยังไม่ปลดล็อก', 'Locked'),
              style: thai(15, bold: true, color: year != null ? AppColors.brown : AppColors.muted),
              textAlign: TextAlign.center,
            ),
          ),
          if (cups.isNotEmpty) ...[
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 160),
              child: SingleChildScrollView(child: Column(children: [for (final t in cups) _cupLine(t)])),
            ),
          ],
          const SizedBox(height: 10),
          PixelButton(height: 44, onTap: () => Navigator.of(ctx).pop(), child: Text(tr('ปิด', 'Close'), style: thai(15))),
        ]),
      ),
    ),
  );
}

/// "Trophy unlocked!" popup for badges that were just earned. Returns true when the player
/// tapped View (the caller then opens [TrophyScreen]).
Future<bool> showBadgesUnlocked(BuildContext context, List<Achievement> fresh) async {
  final view = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 30, vertical: 60),
      child: PixelPanel(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(tr('ปลดล็อกถ้วยรางวัล!', 'Trophy unlocked!'),
              style: thai(20, color: AppColors.red, bold: true), textAlign: TextAlign.center),
          const SizedBox(height: 10),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 300),
            child: SingleChildScrollView(
              child: Column(children: [
                for (final a in fresh)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(children: [
                      BadgeIcon(a, unlocked: true, size: fresh.length == 1 ? 72 : 48),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(a.title, style: thai(16, bold: true)),
                          Text(a.description, style: thai(13, color: AppColors.muted)),
                        ]),
                      ),
                    ]),
                  ),
              ]),
            ),
          ),
          const SizedBox(height: 6),
          Row(children: [
            Expanded(
              child: PixelButton(
                height: 46,
                onTap: () => Navigator.of(ctx).pop(false),
                child: Text(tr('ปิด', 'Close'), style: thai(16)),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: PixelButton(
                height: 46,
                color: AppColors.yellow,
                borderColor: AppColors.brown,
                onTap: () => Navigator.of(ctx).pop(true),
                child: Text(tr('ดู', 'View'), style: thai(16, bold: true)),
              ),
            ),
          ]),
        ]),
      ),
    ),
  );
  return view == true;
}
