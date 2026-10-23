import 'lang.dart';
import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'game_state.dart';

/// Sign in with Google and keep the save in Cloud Firestore, so the game carries over to a new
/// phone. Everything is best-effort: without Firebase set up (no google-services.json) or without
/// internet the game plays as before and saves on the phone only.
///
/// Firestore: one document per player, `saves/<uid>` = {data: <save JSON>, savedAt, company, year, money}.
class CloudSave {
  CloudSave._();
  static final CloudSave instance = CloudSave._();

  static const _timeout = Duration(seconds: 12);

  /// Firebase started (google-services.json is in android/app and the app was rebuilt).
  bool available = false;
  String? setupError;

  User? get _user => available ? FirebaseAuth.instance.currentUser : null;
  bool get signedIn => _user != null;
  String get who => _user?.email ?? _user?.displayName ?? '';

  DocumentReference<Map<String, dynamic>> _doc(String uid) => FirebaseFirestore.instance.collection('saves').doc(uid);

  /// Called once at start-up.
  Future<void> init() async {
    try {
      await Firebase.initializeApp().timeout(_timeout);
      await GoogleSignIn.instance.initialize().timeout(_timeout);
      available = true;
      // The signed-in user is restored from the phone a moment after start-up: wait for it, so the
      // save list asks the cloud with the right account.
      try {
        await FirebaseAuth.instance.authStateChanges().first.timeout(const Duration(seconds: 4));
      } catch (_) {}
    } catch (e) {
      available = false;
      setupError = '$e';
    }
  }

  /// Google sign-in, then Firebase sign-in with the Google token. Returns an error message, or null.
  Future<String?> signIn() async {
    if (!available) return tr('ยังไม่ได้ตั้งค่า Firebase (ดูวิธีตั้งค่าในหน้านี้)', 'Firebase is not set up (see this screen for how)');
    try {
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) return tr('ล็อกอินไม่สำเร็จ (ไม่ได้รับ token จาก Google)', 'Sign-in failed (no token from Google)');
      await FirebaseAuth.instance
          .signInWithCredential(GoogleAuthProvider.credential(idToken: idToken))
          .timeout(_timeout);
      return null;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return tr('ยกเลิกการล็อกอินแล้ว', 'Sign-in cancelled');
      return tr('ล็อกอินไม่สำเร็จ: ${e.description ?? e.code.name}', 'Sign-in failed: ${e.description ?? e.code.name}');
    } on TimeoutException {
      return tr('เชื่อมต่อนานเกินไป ลองใหม่อีกครั้ง', 'Connection timed out, try again');
    } catch (e) {
      return tr('ล็อกอินไม่สำเร็จ: $e', 'Sign-in failed: $e');
    }
  }

  Future<void> signOut() async {
    if (!available) return;
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {}
  }

  CollectionReference<Map<String, dynamic>> _slots(String uid) => _doc(uid).collection('slots');

  /// Uploads the save into [slot]. Returns an error message, or null.
  Future<String?> upload(GameState s, int slot) async {
    final user = _user;
    if (user == null) return tr('ยังไม่ได้ล็อกอิน', 'Not signed in');
    try {
      if (s.cloudSavedAt == 0) s.cloudSavedAt = DateTime.now().millisecondsSinceEpoch;
      await _slots(user.uid).doc('$slot').set({'data': jsonEncode(s.toJson()), 'savedAt': s.cloudSavedAt}).timeout(_timeout);
      await _doc(user.uid).set({
        'slots': {'$slot': CloudSlot.of(s).toJson()},
        'updated': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true)).timeout(_timeout);
      return null;
    } on TimeoutException {
      return tr('อัปโหลดไม่ทัน (เน็ตช้าหรือออฟไลน์) เซฟในเครื่องแล้ว', 'Upload timed out (slow or offline); saved on this phone');
    } catch (e) {
      return tr('เซฟขึ้นคลาวด์ไม่สำเร็จ: $e', 'Cloud save failed: $e');
    }
  }

  /// The save in [slot] on the cloud (null when there is none), or an error message.
  Future<(GameState?, String?)> download(int slot) async {
    final user = _user;
    if (user == null) return (null, tr('ยังไม่ได้ล็อกอิน', 'Not signed in'));
    try {
      final snap = await _slots(user.uid).doc('$slot').get().timeout(_timeout);
      var data = snap.data();
      if ((data == null || data['data'] is! String) && slot == 0) {
        data = (await _doc(user.uid).get().timeout(_timeout)).data(); // a save from before there were slots
      }
      final raw = data?['data'];
      if (raw is! String) return (null, null);
      final state = GameState.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      final at = data?['savedAt'];
      if (at is num && state.cloudSavedAt == 0) state.cloudSavedAt = at.toInt();
      return (state, null);
    } on TimeoutException {
      return (null, tr('โหลดไม่ทัน (เน็ตช้าหรือออฟไลน์)', 'Load timed out (slow or offline)'));
    } catch (e) {
      return (null, tr('โหลดเซฟจากคลาวด์ไม่สำเร็จ: $e', 'Loading the cloud save failed: $e'));
    }
  }

  /// Why the last [summaries] call found nothing (null when it worked or nobody is signed in).
  String? summariesError;

  /// What is in each slot on the cloud (slot → summary), without downloading the saves.
  /// Tries twice (the first connection on a real phone can be slow); on failure returns an empty
  /// map and puts the reason in [summariesError].
  Future<Map<int, CloudSlot>> summaries() async {
    summariesError = null;
    final user = _user;
    if (user == null) return const {};
    Object? last;
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        return await _readSummaries(user.uid);
      } catch (e) {
        last = e;
      }
    }
    summariesError = last is TimeoutException
        ? tr('อ่านเซฟบนคลาวด์ไม่ทัน (เน็ตช้าหรือออฟไลน์)', 'Reading cloud saves timed out (slow or offline)')
        : tr('อ่านเซฟบนคลาวด์ไม่สำเร็จ: $last', 'Could not read cloud saves: $last');
    return const {};
  }

  Future<Map<int, CloudSlot>> _readSummaries(String uid) async {
    {
      final data = (await _doc(uid).get().timeout(const Duration(seconds: 20))).data() ??
          const <String, dynamic>{};
      final out = <int, CloudSlot>{};
      final slots = data['slots'];
      if (slots is Map) {
        for (final e in slots.entries) {
          final i = int.tryParse('${e.key}');
          if (i != null && e.value is Map) out[i] = CloudSlot.fromJson(Map<String, dynamic>.from(e.value as Map));
        }
      }
      if (!out.containsKey(0) && data['data'] is String) {
        out[0] = CloudSlot('${data['company'] ?? ''}', ((data['year'] as num?)?.toInt() ?? startYear) - startYear, 0,
            (data['money'] as num?)?.toInt() ?? 0, (data['savedAt'] as num?)?.toInt() ?? 0);
      }
      return out;
    }
  }

  /// Removes [slot] from the cloud (bankruptcy, or the player started a new game there).
  Future<void> deleteSlot(int slot) async {
    final user = _user;
    if (user == null) return;
    try {
      await _slots(user.uid).doc('$slot').delete().timeout(_timeout);
      await _doc(user.uid).set({
        'slots': {'$slot': FieldValue.delete()},
        if (slot == 0) 'data': FieldValue.delete(),
      }, SetOptions(merge: true)).timeout(_timeout);
    } catch (_) {}
  }
}

/// A cloud save's label for the save list.
class CloudSlot {
  const CloudSlot(this.company, this.yearIndex, this.day, this.money, this.savedAt);

  factory CloudSlot.of(GameState s) => CloudSlot(s.companyName, 0, s.day, s.money, s.cloudSavedAt);

  factory CloudSlot.fromJson(Map<String, dynamic> j) => CloudSlot(j['company'] as String? ?? '', 0,
      (j['day'] as num?)?.toInt() ?? 0, (j['money'] as num?)?.toInt() ?? 0, (j['savedAt'] as num?)?.toInt() ?? 0);

  final String company;
  final int yearIndex; // only for saves from before slots (no day stored): years since 1960
  final int day;
  final int money;
  final int savedAt;

  int get dayOrYear => day > 0 ? day : yearIndex * daysPerYear;

  Map<String, dynamic> toJson() => {'company': company, 'day': day, 'money': money, 'savedAt': savedAt};
}
