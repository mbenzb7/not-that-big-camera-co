import 'package:flutter/material.dart';

import 'game_state.dart';
import 'owner.dart';
import 'theme.dart';

/// A staff member's full 16 × 32 sprite at a whole [scale]: special characters from the
/// Andromeda Galaxy use their own picture (assets/images/sp_<id>.png), everyone else the layered look.
Widget workerSprite(Worker w, double scale) {
  final sp = w.special;
  if (sp == null) return OwnerSprite(w.look, scale: scale);
  return PixelImage('sp_$sp', width: 16 * scale, height: 32 * scale);
}
