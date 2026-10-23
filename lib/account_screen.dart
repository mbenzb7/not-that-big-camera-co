import 'package:flutter/material.dart';

import 'cloud.dart';
import 'game_state.dart';
import 'lang.dart';
import 'office_screen.dart';
import 'storage.dart';
import 'theme.dart';

/// Google login and the cloud save: sign in, save now, load the cloud save, sign out.
/// From the title screen there is no game running ([state] null): only sign in / out.
class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key, this.state});

  final GameState? state;

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  bool _busy = false;
  String? _message;

  CloudSave get _cloud => CloudSave.instance;
  GameState? get _s => widget.state;

  Future<void> _run(Future<void> Function() job) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await job();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _describe(GameState g) =>
      tr('${g.companyName}\nปี ${g.year} · เงิน ${baht(g.money)} · สินค้า ${g.released.length} ชิ้น', '${g.companyName}\nYear ${g.year} · money ${baht(g.money)} · ${g.released.length} products');

  Future<void> _signIn() => _run(() async {
        final error = await _cloud.signIn();
        if (!mounted) return;
        if (error != null) {
          setState(() => _message = error);
          return;
        }
        final s = _s;
        if (s == null) {
          // Say straight away what the cloud has, so a missing save is noticed here.
          final found = await _cloud.summaries();
          if (!mounted) return;
          final err = _cloud.summariesError;
          setState(() => _message = err != null
              ? tr('ล็อกอินแล้ว แต่$err', 'Signed in, but: $err')
              : found.isEmpty
                  ? tr('ล็อกอินแล้ว แต่บัญชีนี้ยังไม่มีเซฟบนคลาวด์ (ต้องกด "บันทึก" ในเกมตอนที่ล็อกอินอยู่ เซฟถึงจะขึ้นคลาวด์)',
                      'Signed in, but this account has no cloud saves yet (a game only goes to the cloud when you tap "Save" while signed in)')
                  : tr('ล็อกอินแล้ว! เจอเซฟบนคลาวด์ ${found.length} เซฟ ดูได้ที่ "เล่นต่อ"',
                      'Signed in! Found ${found.length} cloud saves: see Continue'));
          return;
        }
        // Already a save up there in this slot? Let the player choose which one to keep.
        final (cloud, err) = await _cloud.download(currentSlot);
        if (!mounted) return;
        if (err != null) {
          setState(() => _message = tr('ล็อกอินแล้ว แต่$err', 'Signed in, but $err'));
          return;
        }
        if (cloud == null) {
          // Put the last save of this slot up there (not the unsaved game in progress).
          final saved = await loadGame(currentSlot);
          final up = saved == null ? null : await _cloud.upload(saved, currentSlot);
          if (mounted) {
            setState(() => _message = up ?? (saved == null ? tr('ล็อกอินแล้ว! กด "บันทึก" เพื่อเซฟขึ้นคลาวด์', 'Signed in! Tap "Save" to save to the cloud') : tr('ล็อกอินแล้ว! เซฟล่าสุดของช่องนี้ขึ้นคลาวด์แล้ว', 'Signed in! This slot\'s last save is now in the cloud')));
          }
          return;
        }
        final useCloud = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => _ChooseSave(local: _describe(s), cloud: _describe(cloud)),
        );
        if (!mounted) return;
        if (useCloud == true) {
          await _open(cloud);
        } else {
          final saved = await loadGame(currentSlot);
          final up = saved == null ? null : await _cloud.upload(saved, currentSlot);
          if (mounted) setState(() => _message = up ?? tr('ใช้เซฟในเครื่อง และเซฟทับบนคลาวด์แล้ว', 'Using this phone\'s save; it replaced the cloud save'));
        }
      });

  Future<void> _upload() => _run(() async {
        final s = _s;
        if (s == null) return;
        await saveGame(s);
        final error = await _cloud.upload(s, currentSlot);
        if (mounted) setState(() => _message = error ?? tr('บันทึกขึ้นคลาวด์แล้ว ☁', 'Saved to the cloud ☁'));
      });

  Future<void> _download() => _run(() async {
        final (cloud, error) = await _cloud.download(currentSlot);
        if (!mounted) return;
        if (error != null || cloud == null) {
          setState(() => _message = error ?? tr('ยังไม่มีเซฟบนคลาวด์', 'No cloud save yet'));
          return;
        }
        final ok = await confirmDialog(
            context, tr('โหลดเซฟจากคลาวด์?', 'Load the cloud save?'), tr('เกมที่เล่นอยู่ในเครื่องจะถูกแทนที่ด้วย\n${_describe(cloud)}', 'The game on this phone will be replaced by\n${_describe(cloud)}'), tr('โหลดเลย', 'Load'));
        if (ok && mounted) await _open(cloud);
      });

  Future<void> _signOut() => _run(() async {
        await _cloud.signOut();
        if (mounted) setState(() => _message = tr('ออกจากระบบแล้ว เซฟในเครื่องยังอยู่', 'Signed out. Saves on this phone are still here'));
      });

  /// Replaces the running game with [g] and goes back to the office.
  Future<void> _open(GameState g) async {
    await storeGame(g, currentSlot);
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => OfficeScreen(state: g)),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cloud = _cloud;
    return GameBoard(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ScreenHeader(cloud.signedIn ? tr('บัญชีของคุณ', 'Your account') : tr('เข้าสู่ระบบ', 'Sign in')),
          const SizedBox(height: 14),
          PixelPanel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                const PixelImage('hud_save', width: 28, height: 28),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    !cloud.available
                        ? tr('ยังไม่ได้เชื่อม Firebase', 'Firebase is not set up')
                        : cloud.signedIn
                            ? tr('ล็อกอินอยู่: ${cloud.who}', 'Signed in: ${cloud.who}')
                            : tr('ยังไม่ได้ล็อกอิน', 'Not signed in'),
                    style: thai(16, bold: true),
                  ),
                ),
              ]),
              const SizedBox(height: 8),
              Text(
                cloud.signedIn
                    ? tr('เกมจะเซฟขึ้นคลาวด์ทุกครั้งที่กดปุ่ม "บันทึก"\nเปลี่ยนเครื่องเมื่อไหร่ แค่ล็อกอินบัญชีเดิม เกมก็กลับมา', 'The game saves to the cloud every time you tap "Save"\nOn a new phone, sign in with the same account and your game is back')
                    : tr('ล็อกอินด้วยบัญชี Google เพื่อเก็บเซฟไว้บนคลาวด์ เปลี่ยนเครื่องเล่นต่อได้ ไม่หาย', 'Sign in with Google to keep your saves in the cloud and carry on from any phone'),
                style: thai(14, color: AppColors.muted),
              ),
            ]),
          ),
          const SizedBox(height: 12),
          if (!cloud.available) ...[
            PixelPanel(
              color: AppColors.creamDark,
              child: Text(
                tr('สำหรับเจ้าของเกม: ใส่ไฟล์ google-services.json จาก Firebase ไว้ที่ android/app/ เปิด Google sign-in และ Cloud Firestore แล้ว build แอปใหม่ (ขั้นตอนเต็มอยู่ใน README)',
                    'For the game\'s owner: put google-services.json from Firebase in android/app/, turn on Google sign-in and Cloud Firestore, then rebuild the app (full steps in the README)'),
                style: thai(13),
              ),
            ),
          ] else if (!cloud.signedIn) ...[
            _button(tr('ล็อกอินด้วย Google', 'Sign in with Google'), _signIn, main: true),
          ] else ...[
            if (_s != null) ...[
              Text(tr('เกมนี้อยู่ในช่องเซฟที่ ${currentSlot + 1}', 'This game is in save slot ${currentSlot + 1}'), style: thai(13, color: AppColors.light)),
              const SizedBox(height: 6),
              _button(tr('บันทึกขึ้นคลาวด์ตอนนี้', 'Save to the cloud now'), _upload, main: true),
              const SizedBox(height: 8),
              _button(tr('โหลดเซฟช่องนี้จากคลาวด์', 'Load this slot from the cloud'), _download),
              const SizedBox(height: 8),
            ],
            _button(tr('ออกจากระบบ', 'Sign out'), _signOut),
          ],
          const SizedBox(height: 12),
          if (_busy) const Center(child: CircularProgressIndicator(color: AppColors.yellow)),
          if (_message != null)
            Container(
              padding: const EdgeInsets.all(10),
              color: AppColors.brown,
              child: Text(_message!, style: thai(14, color: AppColors.cream), textAlign: TextAlign.center),
            ),
        ]),
      ),
    );
  }

  Widget _button(String label, VoidCallback onTap, {bool main = false}) => PixelButton(
        height: 54,
        color: main ? AppColors.yellow : AppColors.cream,
        borderColor: AppColors.brown,
        onTap: _busy ? null : onTap,
        child: Text(label, style: thai(17, bold: main)),
      );
}

/// Both the phone and the cloud have a save: which one to keep?
class _ChooseSave extends StatelessWidget {
  const _ChooseSave({required this.local, required this.cloud});
  final String local;
  final String cloud;

  @override
  Widget build(BuildContext context) {
    Widget option(String title, String body, bool value) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: PixelButton(
            height: 84,
            color: value ? AppColors.yellow : AppColors.creamDark,
            borderColor: AppColors.brown,
            onTap: () => Navigator.of(context).pop(value),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(title, style: thai(15, bold: true)),
              Text(body, style: thai(12, color: AppColors.muted), textAlign: TextAlign.center),
            ]),
          ),
        );
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(20),
      child: PixelPanel(
        padding: const EdgeInsets.all(14),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(tr('เจอเซฟบนคลาวด์!', 'Found a cloud save!'), style: thai(18, bold: true), textAlign: TextAlign.center),
          Text(tr('จะเล่นต่อจากเซฟไหน? อีกอันจะถูกเขียนทับ', 'Which save do you continue? The other one is overwritten'), style: thai(13, color: AppColors.muted), textAlign: TextAlign.center),
          const SizedBox(height: 10),
          option(tr('ใช้เซฟบนคลาวด์', 'Use the cloud save'), cloud, true),
          option(tr('ใช้เซฟในเครื่องนี้', 'Use this phone\'s save'), local, false),
        ]),
      ),
    );
  }
}
