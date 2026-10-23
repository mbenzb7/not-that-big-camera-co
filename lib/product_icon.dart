import 'package:flutter/material.dart';

import 'catalog.dart';
import 'game_state.dart';
import 'theme.dart';
import 'trophy_widgets.dart';

/// Colour pairs (box, label) a film roll's box can get; each new film picks one at random
/// (`Project.filmColor`, kept by the released product).
const List<(int, int)> filmBoxColors = [
  (0xFFF2C14E, 0xFFD1495B), // yellow / red
  (0xFF3D7EA6, 0xFFF2C14E), // blue / yellow
  (0xFF66A182, 0xFFF4F4F2), // green / white
  (0xFFD1495B, 0xFF2B2B35), // red / black
  (0xFF7B5EA7, 0xFFF2C14E), // purple / yellow
  (0xFF2B2B35, 0xFFE3A35A), // black / orange
  (0xFFF4F4F2, 0xFF3D6FB0), // white / blue
  (0xFFE07A5F, 0xFF2E3D5F), // coral / navy
  (0xFF8FD3C7, 0xFFD1495B), // mint / red
  (0xFFC9A24D, 0xFF2F5A4C), // gold / green
];

/// A product's icon. Film rolls are drawn in their own random box colours.
Widget productIcon(String typeId, double size, {int filmColor = -1}) {
  if (typeId == 'film' && filmColor >= 0) {
    return CustomPaint(size: Size(size, size), painter: _FilmIconPainter(filmBoxColors[filmColor % filmBoxColors.length]));
  }
  final icon = productTypes.any((t) => t.id == typeId) ? productTypeById(typeId).icon : 'ic_slr';
  return PixelImage(icon, width: size, height: size);
}

/// A launched product's icon, with a small cup at the top right if it won an award
/// (gold 1st, silver 2nd, bronze 3rd: the best place it ever got).
Widget releasedIcon(Released r, double size) {
  final medal = r.bestMedal;
  final icon = productIcon(r.typeId, size, filmColor: r.filmColor);
  if (medal == 0) return icon;
  final cup = (size * 0.48).clamp(12.0, 40.0).toDouble();
  return SizedBox(
    width: size,
    height: size,
    child: Stack(clipBehavior: Clip.none, children: [
      icon,
      Positioned(right: -cup * 0.3, top: -cup * 0.3, child: CupIcon(medal, size: cup)),
    ]),
  );
}

class _FilmIconPainter extends CustomPainter {
  _FilmIconPainter(this.colors);
  final (int, int) colors;

  // Same drawing as assets/images/ic_film.png: B box, C shine, D label, E/F film tongue.
  static const _rows = [
    '................',
    '....AAA.........',
    '...AAAAAA.......',
    '..ABBBBBBA......',
    '..ABBCBBBAAAAAA.',
    '..ADDDDDDAEEEEEA',
    '..ADDDDDDAEFEFEA',
    '..ADCDDDDAEEEEEA',
    '..ADDDDDDAEFEFEA',
    '..ADDDDDDAEEEEEA',
    '..ABBBBBBAAAAAA.',
    '..ABBBBBBA......',
    '...AAAAAA.......',
    '....AAA.........',
    '................',
    '................',
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final px = size.width / 16;
    final box = Color(colors.$1);
    final palette = {
      'A': const Color(0xFF1B1420),
      'B': box,
      'C': Color.lerp(box, Colors.white, 0.6)!,
      'D': Color(colors.$2),
      'E': const Color(0xFF5E3E28),
      'F': const Color(0xFFC58F57),
    };
    final paint = Paint()..isAntiAlias = false;
    for (var y = 0; y < 16; y++) {
      for (var x = 0; x < 16; x++) {
        final c = palette[_rows[y][x]];
        if (c == null) continue;
        paint.color = c;
        canvas.drawRect(Rect.fromLTWH(x * px, y * px, px + 0.5, px + 0.5), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_FilmIconPainter old) => old.colors != colors;
}
