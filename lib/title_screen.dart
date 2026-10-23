import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'account_screen.dart';
import 'cloud.dart';
import 'game_state.dart';
import 'lang.dart';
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

  /// Why the cloud saves could not be read (shown in the save list), null when fine.
  String? _cloudError;
  int _cloudCount = 0;

  Future<void> _refresh() async {
    final local = await loadAllSlots();
    final cloud = await CloudSave.instance.summaries();
    if (!mounted) return;
    setState(() {
      _slots = [for (var i = 0; i < saveSlots; i++) _Slot(i, local[i], cloud[i])];
      _cloudError = CloudSave.instance.summariesError;
      _cloudCount = cloud.length;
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
        setState(() => _message = error ?? tr('โหลดเซฟจากคลาวด์ไม่สำเร็จ', 'Could not load the cloud save'));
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
      final ok = await confirmDialog(context, tr('เขียนทับช่อง ${slot.index + 1}?', 'Overwrite slot ${slot.index + 1}?'),
          tr('${slot.company} จะหายไป (ทั้งในเครื่องและบนคลาวด์)', '${slot.company} will be gone (on this phone and in the cloud)'), tr('เริ่มใหม่ทับ', 'Overwrite'));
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
        builder: (ctx) => StatefulBuilder(builder: (ctx, setList) => Dialog(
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
                child: Text(newGame ? tr('เลือกช่องสำหรับเกมใหม่', 'Pick a slot for the new game') : tr('เลือกเซฟ', 'Pick a save'),
                    style: thai(19, color: AppColors.navy, bold: true), textAlign: TextAlign.center),
              ),
              if (CloudSave.instance.signedIn)
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 4, 10, 0),
                  child: Row(children: [
                    Expanded(
                      child: Text(
                        _cloudError ??
                            '☁ ${CloudSave.instance.who} · ${tr('บนคลาวด์ $_cloudCount เซฟ', '$_cloudCount in the cloud')}',
                        style: thai(12, color: _cloudError == null ? AppColors.slateLine : AppColors.red),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    // read the cloud again (a slow first connection, or a save made on another phone)
                    GestureDetector(
                      onTap: () async {
                        await _refresh();
                        if (ctx.mounted) setList(() {});
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(border: Border.all(color: AppColors.slate, width: 2)),
                        child: Text(tr('↻ โหลดใหม่', '↻ Refresh'), style: thai(12, color: AppColors.navy, bold: true)),
                      ),
                    ),
                  ]),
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
                        onDelete: newGame || s.empty
                            ? null
                            : () async {
                                final ok = await confirmDialog(
                                    ctx,
                                    tr('ลบเซฟช่อง ${s.index + 1}?', 'Delete save ${s.index + 1}?'),
                                    tr('${s.company} จะหายไปถาวร (ทั้งในเครื่องและบนคลาวด์)',
                                        '${s.company} will be gone for good (on this phone and in the cloud)'),
                                    tr('ลบเซฟ', 'Delete'));
                                if (!ok) return;
                                await deleteSave(s.index);
                                await CloudSave.instance.deleteSlot(s.index);
                                await _refresh();
                                if (!ctx.mounted) return;
                                if (!_anySave) {
                                  Navigator.of(ctx).pop();
                                } else {
                                  setList(() {});
                                }
                              },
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
                  child: Text(tr('กลับ', 'Back'), style: thai(16, color: AppColors.navy)),
                ),
              ),
            ]),
          ),
        )),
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
            left: boardSize(context).width / 2 - focus.dx * worldScale,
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

          // Language: English (default) / Thai
          Positioned(
            right: 12,
            top: 14,
            child: _LangSwitch(onChanged: (l) async {
              setState(() => lang = l);
              await saveLanguage(l);
            }),
          ),

          // Title
          Positioned(
            left: 0,
            right: 0,
            top: 70,
            child: Column(children: [
              const PixelImage('title_camera', width: 64 * 2, height: 48 * 2),
              const SizedBox(height: 10),
              Text('NOT THAT BIG', style: pixel(40, color: AppColors.yellow).copyWith(shadows: _outline)),
              Text('CAMERA CO.', style: pixel(32, color: AppColors.cream).copyWith(shadows: _outline)),
              const SizedBox(height: 4),
              Text(tr('บริษัทกล้องเล็ก ๆ ที่ฝันใหญ่', 'A small camera company with big dreams'), style: thai(16, color: AppColors.cream, bold: true).copyWith(shadows: _outline)),
            ]),
          ),

          // Menu
          Positioned(
            // the buttons keep their width on wider boards
            left: (boardSize(context).width - 250) / 2,
            width: 250,
            top: 400,
            child: Column(children: [
              _TitleButton(tr('เริ่มเกมใหม่', 'New Game'), onTap: _loading ? null : _newGame, highlight: !_anySave),
              const SizedBox(height: 10),
              _TitleButton(tr('เล่นต่อ', 'Continue'), onTap: _loading || !(_anySave || CloudSave.instance.signedIn) ? null : _continue, highlight: _anySave),
              const SizedBox(height: 10),
              _TitleButton(CloudSave.instance.signedIn ? tr('บัญชีของคุณ', 'Your account') : tr('เข้าสู่ระบบ', 'Sign in'),
                  onTap: _account),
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
                  Text(CloudSave.instance.signedIn ? '☁ ${CloudSave.instance.who}' : tr('ยังไม่ได้ล็อกอิน (เซฟในเครื่อง)', 'Not signed in (saves on this phone)'),
                      style: thai(12, color: AppColors.light)),
                  const Spacer(),
                  SizedBox(
                    width: 120,
                    child: PixelButton(
                      height: 52,
                      color: AppColors.cream,
                      borderColor: AppColors.ink,
                      onTap: () => SystemNavigator.pop(),
                      child: Text(tr('ออกจากเกม', 'Quit'), style: thai(16, bold: true)),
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

/// Two small buttons, EN | TH, for the game's language.
class _LangSwitch extends StatelessWidget {
  const _LangSwitch({required this.onChanged});
  final ValueChanged<Lang> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget chip(Lang l, String label) {
      final on = lang == l;
      return GestureDetector(
        onTap: on ? null : () => onChanged(l),
        child: Semantics(
          button: true,
          selected: on,
          label: l == Lang.en ? 'English' : 'ภาษาไทย',
          child: Container(
            width: 52,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on ? AppColors.yellow : const Color(0xFF1C2140),
              border: Border.all(color: AppColors.ink, width: 3),
            ),
            child: Text(label, style: pixel(16, color: on ? AppColors.ink : AppColors.light)),
          ),
        ),
      );
    }

    return Row(mainAxisSize: MainAxisSize.min, children: [chip(Lang.en, 'EN'), const SizedBox(width: 4), chip(Lang.th, 'TH')]);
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
  const _SlotCard({required this.slot, required this.enabled, required this.onTap, this.onDelete});
  final _Slot slot;
  final bool enabled;
  final VoidCallback onTap;
  final VoidCallback? onDelete; // shows a delete button (only when continuing a game)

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
                        Text(tr('— ช่องว่าง —', '— empty —'), style: thai(16, color: AppColors.slateLine)),
                      ]),
                    )
                  : Column(children: [
                      Row(children: [
                        Text('${slot.index + 1}', style: pixel(18, color: AppColors.slateLine)),
                        const SizedBox(width: 8),
                        const PixelImage('hud_save', width: 24, height: 24),
                        const SizedBox(width: 8),
                        Expanded(
                          child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.center, child: Text(slot.company,
                              style: thai(18, color: AppColors.navy, bold: true),
                              textAlign: TextAlign.center,
                              maxLines: 1, softWrap: false)),
                        ),
                        if (slot.cloudNewer) Text('☁', style: thai(16, color: AppColors.optic)),
                        if (onDelete != null) ...[
                          const SizedBox(width: 6),
                          GestureDetector(
                            onTap: onDelete,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFBE3E1),
                                border: Border.all(color: AppColors.red, width: 2),
                              ),
                              child: Text(tr('ลบ', 'Delete'), style: thai(12, color: AppColors.red, bold: true)),
                            ),
                          ),
                        ],
                      ]),
                      Row(children: [
                        Text('${tr('ปี', 'Y')} ${yearOf(slot.day)} ${tr('ด.', 'M')}${monthOf(slot.day)} ${tr('ส.', 'W')}$week',
                            style: pixel(16, color: AppColors.navy)),
                        const Spacer(),
                        Text(baht(slot.money), style: pixel(16, color: AppColors.navy)),
                      ]),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(playedLabel(slot.day), style: thai(12, color: AppColors.slateLine)),
                      ),
                    ]),
            ),
          ),
        ),
      ),
    );
  }
}
