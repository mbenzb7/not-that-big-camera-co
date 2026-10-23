import 'package:flutter/material.dart';

import 'achievements.dart';

// Pixel badges (trophy grid) and small cups (award medals on product icons).

/// 9 × 9 pictures for the middle of a badge: '#' light, 'o' dark detail, '.' empty.
const Map<String, List<String>> badgeGlyphs = {
  'camera': ['.........', '..##.....', '.#######.', '.#..o..#.', '.#.ooo.#.', '.#..o..#.', '.#######.', '.........', '.........'],
  'lens': ['...###...', '..#ooo#..', '.#o###o#.', '.#o#.#o#.', '.#o###o#.', '..#ooo#..', '...###...', '.........', '.........'],
  'film': ['.........', '.#######.', '.#o#o#o#.', '.#######.', '.#.....#.', '.#######.', '.#o#o#o#.', '.#######.', '.........'],
  'flash': ['....##...', '...##....', '..##.....', '.######..', '....##...', '...##....', '..##.....', '.##......', '.........'],
  'box': ['.........', '..#####..', '.#ooooo#.', '.#######.', '.#..#..#.', '.#..#..#.', '.#######.', '.........', '.........'],
  'factory': ['.........', '.#.......', '.#..#..#.', '.#.##.##.', '.########', '.#o#o#o##', '.########', '.........', '.........'],
  'two': ['..####...', '.#....#..', '......#..', '....##...', '..##.....', '.#.......', '.######..', '.........', '.........'],
  'star': ['....#....', '....#....', '...###...', '#########', '.#######.', '..#####..', '..##.##..', '.##...##.', '.........'],
  'stars': ['..#......', '.###.....', '..#...#..', '.....###.', '..#...#..', '.###.....', '..#...#..', '.....###.', '......#..'],
  'ten': ['.........', '.#..###..', '##.#...#.', '.#.#...#.', '.#.#...#.', '.#.#...#.', '###.###..', '.........', '.........'],
  'chart': ['.........', '.......#.', '.....#.#.', '.....#.#.', '...#.#.#.', '.#.#.#.#.', '.#.#.#.#.', '#########', '.........'],
  'globe': ['...###...', '..#o#o#..', '.#ooo#o#.', '.#o#ooo#.', '.#oo#oo#.', '..#o#o#..', '...###...', '.........', '.........'],
  'up': ['....#....', '...###...', '..#####..', '.#######.', '...###...', '...###...', '...###...', '...###...', '.........'],
  'heart': ['.........', '.##...##.', '####.####', '#########', '#########', '.#######.', '..#####..', '...###...', '....#....'],
  'hearts': ['.##.##...', '#######..', '#######..', '.#####...', '..###.##.', '...####.#', '....####.', '.....##..', '.........'],
  'crown': ['.........', '#...#...#', '##.###.##', '#########', '#o#o#o#o#', '#########', '#########', '.........', '.........'],
  'coin': ['..#####..', '.#ooooo#.', '#oo#o#oo#', '#o#####o#', '#oo#o#oo#', '#o#####o#', '.#ooooo#.', '..#####..', '.........'],
  'coins': ['...####..', '..#oooo#.', '..######.', '.####o#..', '#oooo##..', '######...', '#oooo#...', '######...', '.........'],
  'bag': ['...#.#...', '....#....', '..#####..', '.#ooooo#.', '#oo#o#oo#', '#o#####o#', '#oo#o#oo#', '.#######.', '.........'],
  'diamond': ['.........', '..#####..', '.#o#o#o#.', '#########', '.#o#o#o#.', '..#o#o#..', '...#o#...', '....#....', '.........'],
  'building': ['..#####..', '..#o#o#..', '..#####..', '..#o#o#..', '..#####..', '..#o#o#..', '..##.##..', '#########', '.........'],
  'tower': ['....#....', '...###...', '...#o#...', '..#####..', '..#o#o#..', '..#####..', '.#o#o#o#.', '.#######.', '#########'],
  'team': ['.##...##.', '.##...##.', '....#....', '###.###..', '###.###..', '..#####..', '..#####..', '.........', '.........'],
  'medal': ['.#.....#.', '..#...#..', '...#.#...', '..#####..', '.##ooo##.', '.#o###o#.', '.##ooo##.', '..#####..', '.........'],
  'sparkle': ['....#....', '....#....', '...#o#...', '##o###o##', '...#o#...', '....#....', '....#....', '.#.....#.', '.........'],
  'alien': ['.#.....#.', '..#####..', '.#######.', '##o###o##', '##oo#oo##', '.#######.', '..##.##..', '.##...##.', '.........'],
  'flask': ['...###...', '....#....', '....#....', '...#.#...', '..#ooo#..', '.#ooooo#.', '.#######.', '.........', '.........'],
  'atom': ['....#....', '.#.#o#.#.', '..#ooo#..', '##o#.#o##', '..#ooo#..', '.#.#o#.#.', '....#....', '.........', '.........'],
  'wrench': ['.#...#...', '.##.##...', '..###....', '...##....', '....##...', '.....##..', '......##.', '.......##', '.........'],
  'cup3': ['.#######.', '##ooooo##', '#.#ooo#.#', '.##ooo##.', '...#o#...', '....#....', '..#####..', '.#######.', '.........'],
  'cup': ['.#######.', '##ooooo##', '#.#ooo#.#', '.##ooo##.', '...###...', '....#....', '..#####..', '.#######.', '.........'],
  'flag': ['.#.......', '.######..', '.#o#o#o#.', '.######..', '.#.......', '.#.......', '.#.......', '###......', '.........'],
  'flags': ['#....#...', '####.####', '#oo#.#oo#', '####.####', '#....#...', '#....#...', '#....#...', '#....#...', '.........'],
  'clock': ['..#####..', '.#ooooo#.', '#ooo#ooo#', '#ooo#ooo#', '#ooo###o#', '#ooooooo#', '.#ooooo#.', '..#####..', '.........'],
  'hourglass': ['#########', '.#ooooo#.', '..#ooo#..', '...#o#...', '...#.#...', '..#.o.#..', '.#ooooo#.', '#########', '.........'],
  'chip': ['.#.#.#.#.', '#########', '.#ooooo#.', '##o###o##', '.#o###o#.', '##ooooo##', '#########', '.#.#.#.#.', '.........'],
};

const Map<BadgeTier, (Color, Color, Color)> _tierColors = {
  // rim, rim shade, face
  BadgeTier.bronze: (Color(0xFFD08A4E), Color(0xFF8A5228), Color(0xFF5B3A26)),
  BadgeTier.silver: (Color(0xFFD7DDE6), Color(0xFF8B95A5), Color(0xFF3E4A5E)),
  BadgeTier.gold: (Color(0xFFFFD34D), Color(0xFFB8860B), Color(0xFF7A3E12)),
  BadgeTier.platinum: (Color(0xFFB9F2FF), Color(0xFF5BB8D6), Color(0xFF243A6B)),
};

/// A round pixel badge. Locked badges are grey with a padlock.
class BadgeIcon extends StatelessWidget {
  const BadgeIcon(this.achievement, {super.key, required this.unlocked, this.size = 52});
  final Achievement achievement;
  final bool unlocked;
  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _BadgePainter(achievement, unlocked));
}

class _BadgePainter extends CustomPainter {
  _BadgePainter(this.a, this.unlocked);
  final Achievement a;
  final bool unlocked;

  static const int _n = 17; // badge is 17 × 17 pixels

  @override
  void paint(Canvas canvas, Size size) {
    final px = size.width / _n;
    final paint = Paint()..isAntiAlias = false;
    void dot(int x, int y, Color c) {
      paint.color = c;
      canvas.drawRect(Rect.fromLTWH(x * px, y * px, px + 0.3, px + 0.3), paint);
    }

    final (rim, shade, face) = unlocked ? _tierColors[a.tier]! : (const Color(0xFF8A8F99), const Color(0xFF555A63), const Color(0xFF3A3E46));
    const c = (_n - 1) / 2;
    for (var y = 0; y < _n; y++) {
      for (var x = 0; x < _n; x++) {
        final dx = x - c, dy = y - c;
        final d = dx * dx + dy * dy;
        if (d > 8.6 * 8.6) continue;
        Color col;
        if (d > 7.6 * 7.6) {
          col = const Color(0xFF1B1420); // outline
        } else if (d > 6.2 * 6.2) {
          col = (dx + dy < 0) ? rim : shade; // lit top-left, shaded bottom-right
        } else {
          col = face;
          if (dx + dy < -6 && d > 4.8 * 4.8) col = Color.lerp(face, Colors.white, 0.18)!;
        }
        dot(x, y, col);
      }
    }
    // Glyph (or a padlock when locked)
    final glyph = unlocked ? (badgeGlyphs[a.glyph] ?? badgeGlyphs['star']!) : _lock;
    final light = unlocked ? Color.lerp(rim, Colors.white, 0.35)! : const Color(0xFF9EA3AD);
    final dark = unlocked ? shade : const Color(0xFF555A63);
    for (var y = 0; y < glyph.length; y++) {
      for (var x = 0; x < glyph[y].length; x++) {
        final ch = glyph[y][x];
        if (ch == '.') continue;
        dot(x + 4, y + 4, ch == '#' ? light : dark);
      }
    }
  }

  static const _lock = ['...###...', '..#...#..', '..#...#..', '.#######.', '.###o###.', '.###o###.', '.#######.', '.........', '.........'];

  @override
  bool shouldRepaint(_BadgePainter old) => old.a != a || old.unlocked != unlocked;
}

/// Cup colours by place: 1 gold, 2 silver, 3 bronze.
const List<(Color, Color)> cupColors = [
  (Color(0xFFFFD34D), Color(0xFFB8860B)),
  (Color(0xFFE3E7EE), Color(0xFF8B95A5)),
  (Color(0xFFE09A5C), Color(0xFF8A5228)),
];

/// A small pixel trophy cup for 1st, 2nd or 3rd place.
class CupIcon extends StatelessWidget {
  const CupIcon(this.place, {super.key, this.size = 16});
  final int place;
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _CupPainter(place));
}

class _CupPainter extends CustomPainter {
  _CupPainter(this.place);
  final int place;

  // K outline, A light, B shade
  static const _rows = [
    'KKKKKKKKK.',
    'KAAAAAAABK',
    'KAKAAAABKK',
    'KAKAAAABK.',
    'KKAAAAABK.',
    '.KKAAABKK.',
    '...KABK...',
    '...KABK...',
    '..KAAABK..',
    '.KKKKKKKK.',
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final (a, b) = cupColors[(place - 1).clamp(0, 2)];
    final px = size.width / 10;
    final paint = Paint()..isAntiAlias = false;
    for (var y = 0; y < _rows.length; y++) {
      for (var x = 0; x < _rows[y].length; x++) {
        final ch = _rows[y][x];
        if (ch == '.') continue;
        paint.color = ch == 'K' ? const Color(0xFF1B1420) : (ch == 'A' ? a : b);
        canvas.drawRect(Rect.fromLTWH(x * px, y * px, px + 0.3, px + 0.3), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_CupPainter old) => old.place != place;
}
