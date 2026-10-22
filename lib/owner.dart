import 'package:flutter/material.dart';

import 'owner_look.dart';
import 'owner_parts.dart';

export 'owner_look.dart';

/// Draws the owner from the pixel layers, [scale] screen pixels per sprite pixel (smoothed to 2x with Scale2x).
class OwnerSprite extends StatelessWidget {
  const OwnerSprite(this.look, {super.key, this.scale = 2, this.back = false});

  final OwnerLook look;
  final double scale;

  /// Seen from behind (sitting with their back to us): no face, the head is all hair.
  final bool back;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(ownerW * scale, ownerH * scale),
      painter: _OwnerPainter('${look.toJson()}$back', look, back),
    );
  }
}

class _OwnerPainter extends CustomPainter {
  _OwnerPainter(this.key, this.look, this.back);

  final String key; // repaint only when the look changes
  final OwnerLook look;
  final bool back;

  /// From behind: the skin of the head (rows 1-8) becomes hair, keeping the outline.
  static final OwnerLayer _backOfHead = OwnerLayer(1, [
    for (var j = 1; j <= 8; j++)
      () {
        final row = ownerBody.rows[j];
        final first = row.indexOf(RegExp('[Ss]')), last = row.lastIndexOf(RegExp('[Ss]'));
        return String.fromCharCodes([
          for (var i = 0; i < ownerW; i++)
            () {
              final ch = i < row.length ? row[i] : '.';
              if (ch != 'S' && ch != 's') return '.'.codeUnitAt(0);
              return (i == first || i == last || j == 8 ? 'h' : 'H').codeUnitAt(0);
            }(),
        ]);
      }(),
  ]);

  /// Darker version of a 0xAARRGGBB colour.
  static Color _shade(int argb, double f) => Color.fromARGB(
        255,
        (((argb >> 16) & 0xFF) * f).round(),
        (((argb >> 8) & 0xFF) * f).round(),
        ((argb & 0xFF) * f).round(),
      );

  Map<String, Color> _palette() {
    final skin = ownerSkins[look.skin];
    final hair = ownerHairColors[look.hairColor];
    final top = ownerClothColors[look.topColor];
    final bottom = ownerClothColors[look.bottomColor];
    final shoe = ownerShoeColors[look.shoeColor];
    return {
      for (final e in ownerFixedColors.entries) e.key: Color(e.value),
      'S': Color(skin),
      's': _shade(skin, 0.85),
      'H': Color(hair),
      'h': _shade(hair, 0.72),
      'T': Color(top),
      't': _shade(top, 0.72),
      'B': Color(bottom),
      'b': _shade(bottom, 0.72),
      'F': Color(shoe),
      'f': _shade(shoe, 0.72),
    };
  }

  @override
  void paint(Canvas canvas, Size size) {
    final palette = _palette();
    final hair = ownerHair[look.hair];
    final layers = <OwnerLayer?>[
      hair.back,
      ownerBody,
      ownerBottoms[look.bottom].layer,
      ownerTops[look.top].layer,
      ownerShoes[look.shoes].layer,
      if (back) _backOfHead else (look.gender == Gender.female ? ownerFaceFemale : ownerFaceMale),
      hair.front,
    ];
    // Flatten the layers into one ownerW x ownerH grid of colours…
    final grid = List<Color?>.filled(ownerW * ownerH, null);
    for (final layer in layers) {
      if (layer == null) continue;
      for (var j = 0; j < layer.rows.length; j++) {
        final y = layer.top + j;
        if (y < 0 || y >= ownerH) continue;
        final row = layer.rows[j];
        for (var i = 0; i < row.length && i < ownerW; i++) {
          final color = palette[row[i]];
          if (color != null) grid[y * ownerW + i] = color; // '.' and unknown letters are see-through
        }
      }
    }
    // …then draw it smoothed to twice the pixels (Scale2x, the 32-bit look; tools/scale2x.py does the same).
    Color? at(int x, int y) => x < 0 || y < 0 || x >= ownerW || y >= ownerH ? null : grid[y * ownerW + x];
    final px = size.width / ownerW / 2;
    final paint = Paint()..isAntiAlias = false;
    void dot(int x, int y, Color? c) {
      if (c == null) return;
      paint.color = c;
      // A hair's width of overlap hides seams between pixels when scaled.
      canvas.drawRect(Rect.fromLTWH(x * px, y * px, px + 0.5, px + 0.5), paint);
    }

    for (var y = 0; y < ownerH; y++) {
      for (var x = 0; x < ownerW; x++) {
        final p = at(x, y), a = at(x, y - 1), b = at(x + 1, y), c = at(x - 1, y), d = at(x, y + 1);
        dot(2 * x, 2 * y, c == a && c != d && a != b ? a : p);
        dot(2 * x + 1, 2 * y, a == b && a != c && b != d ? b : p);
        dot(2 * x, 2 * y + 1, d == c && d != b && c != a ? c : p);
        dot(2 * x + 1, 2 * y + 1, b == d && b != a && d != c ? d : p);
      }
    }
  }

  @override
  bool shouldRepaint(_OwnerPainter old) => old.key != key;
}
