/// The game's two languages. PURE Dart (no Flutter), so the rules files can use it too.
///
/// Every text the player sees goes through [tr] with both versions written side by side:
///   Text(tr('เริ่มเกมใหม่', 'New game'))
/// English is the default; the title screen switches, and storage.dart remembers the choice.
library;
import 'strings_en.dart';

enum Lang { en, th }

Lang lang = Lang.en;

bool get isThai => lang == Lang.th;

/// Thai or English, whichever is chosen.
String tr(String th, String en) => lang == Lang.th ? th : en;

/// Game data written in Thai (names, descriptions, themes …) shown in the current language:
/// the English comes from [thEn] in strings_en.dart. Text not in the table is shown as it is.
String L(String th) => lang == Lang.th ? th : (thEn[th] ?? th);
