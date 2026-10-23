import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'game_state.dart';
import 'lang.dart';

// v4: staff have full-body looks, energy and phase leads (older saves can't be converted).
// Up to [saveSlots] games, one per slot; slot 0 keeps the old key so earlier saves still load.

const int saveSlots = 8;

/// The slot the running game saves into (picked on the title screen).
int currentSlot = 0;

String _key(int slot) => slot == 0 ? 'ntbcc-save-v4' : 'ntbcc-save-v4-s$slot';

Future<GameState?> loadGame([int? slot]) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key(slot ?? currentSlot));
    if (raw == null) return null;
    return GameState.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  } catch (_) {
    return null; // corrupt or old save: treat the slot as empty
  }
}

/// Every slot (null = empty), for the save list.
Future<List<GameState?>> loadAllSlots() async => [for (var i = 0; i < saveSlots; i++) await loadGame(i)];

/// Saves into [slot] (default: the current one).
Future<void> saveGame(GameState state, {int? slot}) async {
  state.cloudSavedAt = DateTime.now().millisecondsSinceEpoch; // newest save wins when phone and cloud differ
  await _write(state, slot ?? currentSlot);
}

/// Stores a save as it is, keeping its time stamp (e.g. a save just downloaded from the cloud).
Future<void> storeGame(GameState state, int slot) => _write(state, slot);

Future<void> _write(GameState state, int slot) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key(slot), jsonEncode(state.toJson()));
  } catch (_) {
    // Saving is best-effort; the game keeps running.
  }
}

Future<void> deleteSave([int? slot]) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key(slot ?? currentSlot));
  } catch (_) {}
}

// ---------------------------------------------------------------------------
// Language (chosen on the title screen; English by default)

const String _langKey = 'ntbcc-lang';

Future<void> loadLanguage() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    lang = prefs.getString(_langKey) == 'th' ? Lang.th : Lang.en;
  } catch (_) {}
}

Future<void> saveLanguage(Lang l) async {
  lang = l;
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_langKey, l == Lang.th ? 'th' : 'en');
  } catch (_) {}
}
