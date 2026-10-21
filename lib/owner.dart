import 'package:flutter/material.dart';

import 'owner_look.dart';
import 'owner_parts.dart';

export 'owner_look.dart';

/// Draws the owner from the pixel layers, [scale] screen pixels per sprite pixel.
class OwnerSprite extends StatelessWidget {
  const OwnerSprite(this.look, {super.key, this.scale = 2});

  final OwnerLook look;
  final double scale;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(ownerW * scale, ownerH * scale),
      painter: _OwnerPainter(look.toJson().toString(), look),
    );
  }
}

class _OwnerPainter extends CustomPainter {
  _OwnerPainter(this.key, this.look);

  final String key; // repaint only when the look changes
  final OwnerLook look;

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
    final px = size.width / ownerW;
    final palette = _palette();
    final paint = Paint()..isAntiAlias = false;
    final hair = ownerHair[look.hair];
    final layers = <OwnerLayer?>[
      hair.back,
      ownerBody,
      ownerBottoms[look.bottom].layer,
      ownerTops[look.top].layer,
      ownerShoes[look.shoes].layer,
      look.gender == Gender.female ? ownerFaceFemale : ownerFaceMale,
      hair.front,
    ];
    for (final layer in layers) {
      if (layer == null) continue;
      for (var j = 0; j < layer.rows.length; j++) {
        final row = layer.rows[j];
        for (var i = 0; i < row.length; i++) {
          final color = palette[row[i]];
          if (color == null) continue; // '.' and unknown letters are see-through
          paint.color = color;
          // A hair's width of overlap hides seams between pixels when scaled.
          canvas.drawRect(Rect.fromLTWH(i * px, (layer.top + j) * px, px + 0.5, px + 0.5), paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_OwnerPainter old) => old.key != key;
}
