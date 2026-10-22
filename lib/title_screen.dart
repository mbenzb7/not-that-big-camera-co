import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'account_screen.dart';
import 'cloud.dart';
import 'game_state.dart';
import 'office_layouts.dart';
import 'office_screen.dart';
import 'owner_screen.dart';
import 'storage.dart';
import 'theme.dart';

/// First screen after the preload: the game's title over our city, New game / Continue /
/// Account, and the save list with up to [saveSlots] companies (phone and cloud).
class TitleScreen extends StatefulWidget {
  const TitleScreen({super.key});

  @override
  State<TitleScreen> createState() => _TitleScreenState();
}

/// One line in the save list: what's on the phone and what's on the cloud for a slot.
class _Slot {
  _Slot(this.index, this.local, this.cloud);
  final int index;
  final GameState? local;
  final CloudSlot? cloud;

  bool get empty => local == null && cloud == null;
  bool get cloudNewer => cloud != null && (local == null || cloud!.savedAt > local!.cloudSavedAt);
  String get company => cloudNewer ? cloud!.company : local?.companyName ?? '';
  int get day => cloudNewer ? cloud!.dayOrYear : local?.day ?? 0;
  int get money => cloudNewer ? cloud!.money : local?.money ?? 0;
}

class _TitleScreenState extends State<TitleScreen> {
  List<_Slot> _slots = [];
  bool _loading = true;
  bool _busy = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final local = await loadAllSlots();
    final cloud = await CloudSave.instance.summaries();
    if (!mounted) return;
    setState(() {
      _slots = [for (var i = 0; i < saveSlots; i++) _Slot(i, local[i], cloud[i])];
      _loading = false;
    });
  }

  bool get _anySave => _slots.any((s) => !s.empty);

  Future<void> _continue() async {
    final slot = await _pick(newGame: false);
    if (slot == null || !mounted) return;
    GameState? state = slot.local;
    if (slot.cloudNewer) {
      setState(() => _busy = true);
      final (cloud, error) = await CloudSave.instance.download(slot.index);
      if (!mounted) return;
      setState(() => _busy = false);
      if (cloud != null) {
        state = cloud;
        await storeGame(cloud, slot.index);
      } else if (state == null) {
        setState(() => _message = error ?? 'โหลดเซฟจากคลาวด์ไม่สำเร็จ');
        return;
      }
    }
    if (state == null || !mounted) return;
    currentSlot = slot.index;
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => OfficeScreen(state: state!)));
  }

  Future<void> _newGame() async {
    final slot = await _pick(newGame: true);
    if (slot == null || !mounted) return;
    if (!slot.empty) {
      final ok = await confirmDialog(context, 'เขียนทับช่อง ${slot.index + 1}?',
          '${slot.company} จะหายไป (ทั้งในเครื่องและบนคลาวด์)', 'เริ่มใหม่ทับ');
      if (!ok || !mounted) return;
      await deleteSave(slot.index);
      await CloudSave.instance.deleteSlot(slot.index);
    }
    if (!mounted) return;
    currentSlot = slot.index;
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const OwnerScreen()));
  }

  Future<void> _account() async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AccountScreen()));
    if (mounted) _refresh();
  }

  /// The save list. For a new game every slot can be picked; to continue only slots with a save.
  Future<_Slot?> _pick({required bool newGame}) => showDialog<_Slot>(
        context: context,
        builder: (ctx) => Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 60),
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFFF4F6FB),
              border: Border.all(color: AppColors.slate, width: 3),
              boxShadow: const [BoxShadow(color: AppColors.ink, offset: Offset(4, 4))],
            ),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Container(
                color: const Color(0xFFD9E3F7),
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(newGame ? 'เลือกช่องสำหรับเกมใหม่' : 'เลือกเซฟ',
                    style: thai(19, color: AppColors.navy, bold: true), textAlign: TextAlign.center),
              ),
              if (CloudSave.instance.signedIn)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text('☁ ${CloudSave.instance.who}',
                      style: thai(12, color: AppColors.slateLine), textAlign: TextAlign.center),
                ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
                  children: [
                    for (final s in _slots)
                      _SlotCard(
                        slot: s,
                        enabled: newGame || !s.empty,
                        onTap: () => Navigator.of(ctx).pop(s),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(10),
                child: PixelButton(
                  height: 44,
                  color: Colors.white,
                  borderColor: AppColors.slate,
                  onTap: () => Navigator.of(ctx).pop(),
                  child: Text('กลับ', style: thai(16, color: AppColors.navy)),
                ),
              ),
            ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final focus = roomFocus[1];
    return GameBoard(
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          // Sky, then our office building and its street at the bottom
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF6F9BD1), Color(0xFFF3D3B8)],
                ),
              ),
            ),
          ),
          Positioned(
            left: 195 - focus.dx * worldScale,
            top: 600 - (focus.dy + 75 / worldScale) * worldScale,
            child: const PixelImage('office1', width: worldW * worldScale, height: worldH * worldScale),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: 300,
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF6F9BD1), Color(0xD96F9BD1), Color(0x006F9BD1)],
                  stops: [0, 0.6, 1],
                ),
              ),
            ),
          ),

          // Title
          Positioned(
            left: 0,
            right: 0,
            top: 70,
            child: Column(children: [
              const PixelImage('logo', width: 16 * 7, height: 12 * 7),
              const SizedBox(height: 10),
              Text('NOT THAT BIG', style: pixel(40, color: AppColors.yellow).copyWith(shadows: _outline)),
              Text('CAMERA COMPANY', style: pixel(32, color: AppColors.cream).copyWith(shadows: _outline)),
              const SizedBox(height: 4),
              Text('บริษัทกล้องเล็ก ๆ ที่ฝันใหญ่', style: thai(16, color: AppColors.cream, bold: true).copyWith(shadows: _outline)),
            ]),
          ),

          // Menu
          Positioned(
            left: 70,
            right: 70,
            top: 400,
            child: Column(children: [
              _TitleButton('เริ่มเกมใหม่', onTap: _loading ? null : _newGame, highlight: !_anySave),
              const SizedBox(height: 10),
              _TitleButton('เล่นต่อ', onTap: _loading || !_anySave ? null : _continue, highlight: _anySave),
              const SizedBox(height: 10),
              _TitleButton('บัญชี / คลาวด์', onTap: _account),
              if (_busy) ...[
                const SizedBox(height: 14),
                const CircularProgressIndicator(color: AppColors.yellow),
              ],
              if (_message != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(8),
                  color: AppColors.brown,
                  child: Text(_message!, style: thai(13, color: AppColors.cream), textAlign: TextAlign.center),
                ),
              ],
            ]),
          ),

          // Bottom bar like in the game
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 106,
            child: Container(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [AppColors.slate, AppColors.navy],
                ),
                border: Border(top: BorderSide(color: AppColors.ink, width: 3)),
              ),
              child: Column(children: [
                Row(children: [
                  Text(CloudSave.instance.signedIn ? '☁ ${CloudSave.instance.who}' : 'ยังไม่ได้ล็อกอิน (เซฟในเครื่อง)',
                      style: thai(12, color: AppColors.light)),
                  const Spacer(),
                  SizedBox(
                    width: 120,
                    child: PixelButton(
                      height: 52,
                      color: AppColors.cream,
                      borderColor: AppColors.ink,
                      onTap: () => SystemNavigator.pop(),
                      child: Text('ออกจากเกม', style: thai(16, bold: true)),
                    ),
                  ),
                ]),
                const Spacer(),
                Align(alignment: Alignment.centerRight, child: Text('ver 0.2', style: pixel(14, color: AppColors.light))),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

const List<Shadow> _outline = [
  Shadow(color: AppColors.ink, offset: Offset(-2, 0)),
  Shadow(color: AppColors.ink, offset: Offset(2, 0)),
  Shadow(color: AppColors.ink, offset: Offset(0, -2)),
  Shadow(color: AppColors.ink, offset: Offset(0, 2)),
  Shadow(color: AppColors.ink, offset: Offset(2, 3)),
];

class _TitleButton extends StatelessWidget {
  const _TitleButton(this.label, {required this.onTap, this.highlight = false});
  final String label;
  final VoidCallback? onTap;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final disabled = onTap == null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 54,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: highlight ? const Color(0xFF8FE3F2) : const Color(0xFF1C2140),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: highlight ? const Color(0xFF2E9FC0) : AppColors.ink, width: 3),
          boxShadow: const [BoxShadow(color: Color(0x88000000), offset: Offset(0, 3))],
        ),
        child: Opacity(
          opacity: disabled ? 0.45 : 1,
          child: Text(label, style: thai(21, color: highlight ? AppColors.brown : Colors.white, bold: highlight)),
        ),
      ),
    );
  }
}

class _SlotCard extends StatelessWidget {
  const _SlotCard({required this.slot, required this.enabled, required this.onTap});
  final _Slot slot;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final week = (slot.day % daysPerMonth) ~/ 7 + 1;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Opacity(
        opacity: enabled ? 1 : 0.5,
        child: Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: const BorderSide(color: Color(0xFFC9D3E6), width: 2),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: enabled ? onTap : null,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 12, 8),
              child: slot.empty
                  ? SizedBox(
                      height: 44,
                      child: Row(children: [
                        Text('${slot.index + 1}', style: pixel(18, color: AppColors.slateLine)),
                        const SizedBox(width: 12),
                        Text('— ช่องว่าง —', style: thai(16, color: AppColors.slateLine)),
                      ]),
                    )
                  : Column(children: [
                      Row(children: [
                        Text('${slot.index + 1}', style: pixel(18, color: AppColors.slateLine)),
                        const SizedBox(width: 8),
                        const PixelImage('hud_save', width: 24, height: 24),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(slot.company,
                              style: thai(18, color: AppColors.navy, bold: true),
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis),
                        ),
                        if (slot.cloudNewer) Text('☁', style: thai(16, color: AppColors.optic)),
                      ]),
                      Row(children: [
                        Text('ปี ${yearOf(slot.day)} ด.${monthOf(slot.day)} ส.$week', style: pixel(16, color: AppColors.navy)),
                        const Spacer(),
                        Text(baht(slot.money), style: pixel(16, color: AppColors.navy)),
                      ]),
                    ]),
            ),
          ),
        ),
      ),
    );
  }
}
