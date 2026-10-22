import 'package:flutter/material.dart';

import 'game_state.dart';
import 'owner.dart';
import 'owner_parts.dart';
import 'theme.dart';

/// A staff member's full [ownerW] × [ownerH] (12 × 18 chibi) sprite at a whole [scale]: special characters from the
/// Andromeda Galaxy use their own picture (assets/images/sp_<id>.png), everyone else the layered look.
/// [back]: seen from behind (at a desk facing away from us). Special characters look the same.
Widget workerSprite(Worker w, double scale, {bool back = false}) {
  final sp = w.special;
  if (sp == null) return OwnerSprite(w.look, scale: scale, back: back);
  return PixelImage('sp_$sp', width: ownerW * scale, height: ownerH * scale);
}
