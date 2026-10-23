import 'package:flutter/material.dart';

import 'cloud.dart';
import 'game_state.dart';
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
      '${g.companyName}\nปี ${g.year} · เงิน ${baht(g.money)} · สินค้า ${g.released.length} ชิ้น';

  Future<void> _signIn() => _run(() async {
        final error = await _cloud.signIn();
        if (!mounted) return;
        if (error != null) {
          setState(() => _message = error);
          return;
        }
        final s = _s;
        if (s == null) {
          setState(() => _message = 'ล็อกอินแล้ว! เซฟบนคลาวด์จะขึ้นในรายการเซฟ');
          return;
        }
        // Already a save up there in this slot? Let the player choose which one to keep.
        final (cloud, err) = await _cloud.download(currentSlot);
        if (!mounted) return;
        if (err != null) {
          setState(() => _message = 'ล็อกอินแล้ว แต่$err');
          return;
        }
        if (cloud == null) {
          // Put the last save of this slot up there (not the unsaved game in progress).
          final saved = await loadGame(currentSlot);
          final up = saved == null ? null : await _cloud.upload(saved, currentSlot);
          if (mounted) {
            setState(() => _message = up ?? (saved == null ? 'ล็อกอินแล้ว! กด "บันทึก" เพื่อเซฟขึ้นคลาวด์' : 'ล็อกอินแล้ว! เซฟล่าสุดของช่องนี้ขึ้นคลาวด์แล้ว'));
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
          if (mounted) setState(() => _message = up ?? 'ใช้เซฟในเครื่อง และเซฟทับบนคลาวด์แล้ว');
        }
      });

  Future<void> _upload() => _run(() async {
        final s = _s;
        if (s == null) return;
        await saveGame(s);
        final error = await _cloud.upload(s, currentSlot);
        if (mounted) setState(() => _message = error ?? 'บันทึกขึ้นคลาวด์แล้ว ☁');
      });

  Future<void> _download() => _run(() async {
        final (cloud, error) = await _cloud.download(currentSlot);
        if (!mounted) return;
        if (error != null || cloud == null) {
          setState(() => _message = error ?? 'ยังไม่มีเซฟบนคลาวด์');
          return;
        }
        final ok = await confirmDialog(
            context, 'โหลดเซฟจากคลาวด์?', 'เกมที่เล่นอยู่ในเครื่องจะถูกแทนที่ด้วย\n${_describe(cloud)}', 'โหลดเลย');
        if (ok && mounted) await _open(cloud);
      });

  Future<void> _signOut() => _run(() async {
        await _cloud.signOut();
        if (mounted) setState(() => _message = 'ออกจากระบบแล้ว เซฟในเครื่องยังอยู่');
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
          const ScreenHeader('บัญชี / เซฟบนคลาวด์'),
          const SizedBox(height: 14),
          PixelPanel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                const PixelImage('hud_save', width: 28, height: 28),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    !cloud.available
                        ? 'ยังไม่ได้เชื่อม Firebase'
                        : cloud.signedIn
                            ? 'ล็อกอินอยู่: ${cloud.who}'
                            : 'ยังไม่ได้ล็อกอิน',
                    style: thai(16, bold: true),
                  ),
                ),
              ]),
              const SizedBox(height: 8),
              Text(
                cloud.signedIn
                    ? 'เกมจะเซฟขึ้นคลาวด์ทุกครั้งที่กดปุ่ม "บันทึก"\nเปลี่ยนเครื่องเมื่อไหร่ แค่ล็อกอินบัญชีเดิม เกมก็กลับมา'
                    : 'ล็อกอินด้วยบัญชี Google เพื่อเก็บเซฟไว้บนคลาวด์ เปลี่ยนเครื่องเล่นต่อได้ ไม่หาย',
                style: thai(14, color: AppColors.muted),
              ),
            ]),
          ),
          const SizedBox(height: 12),
          if (!cloud.available) ...[
            PixelPanel(
              color: AppColors.creamDark,
              child: Text(
                'สำหรับเจ้าของเกม: ใส่ไฟล์ google-services.json จาก Firebase ไว้ที่ android/app/ '
                'เปิด Google sign-in และ Cloud Firestore แล้ว build แอปใหม่ (ขั้นตอนเต็มอยู่ใน README)',
                style: thai(13),
              ),
            ),
          ] else if (!cloud.signedIn) ...[
            _button('ล็อกอินด้วย Google', _signIn, main: true),
          ] else ...[
            if (_s != null) ...[
              Text('เกมนี้อยู่ในช่องเซฟที่ ${currentSlot + 1}', style: thai(13, color: AppColors.light)),
              const SizedBox(height: 6),
              _button('บันทึกขึ้นคลาวด์ตอนนี้', _upload, main: true),
              const SizedBox(height: 8),
              _button('โหลดเซฟช่องนี้จากคลาวด์', _download),
              const SizedBox(height: 8),
            ],
            _button('ออกจากระบบ', _signOut),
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
          Text('เจอเซฟบนคลาวด์!', style: thai(18, bold: true), textAlign: TextAlign.center),
          Text('จะเล่นต่อจากเซฟไหน? อีกอันจะถูกเขียนทับ', style: thai(13, color: AppColors.muted), textAlign: TextAlign.center),
          const SizedBox(height: 10),
          option('ใช้เซฟบนคลาวด์', cloud, true),
          option('ใช้เซฟในเครื่องนี้', local, false),
        ]),
      ),
    );
  }
}
