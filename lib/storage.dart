import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'game_state.dart';

// v4: staff have full-body looks, energy and phase leads (older saves can't be converted).
const _saveKey = 'ntbcc-save-v4';

Future<GameState?> loadGame() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_saveKey);
    if (raw == null) return null;
    return GameState.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  } catch (_) {
    return null; // corrupt or old save: start fresh
  }
}

Future<void> saveGame(GameState state) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_saveKey, jsonEncode(state.toJson()));
  } catch (_) {
    // Saving is best-effort; the game keeps running.
  }
}

Future<void> deleteSave() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_saveKey);
  } catch (_) {}
}
