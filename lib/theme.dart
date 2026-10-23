import 'package:flutter/material.dart';

import 'lang.dart';
import 'game_state.dart';

/// Every UI colour lives here so the pixel look stays consistent.
class AppColors {
  static const navy = Color(0xFF1F2A44);
  static const ink = Color(0xFF0D1322);
  static const cream = Color(0xFFFFF6D5);
  static const creamDark = Color(0xFFE8DCB5);
  static const brown = Color(0xFF2B2118);
  static const muted = Color(0xFF5C4A3A);
  static const yellow = Color(0xFFF2C14E);
  static const red = Color(0xFFD1495B);
  static const green = Color(0xFF66A182);
  static const slate = Color(0xFF2E3D5F);
  static const slateLine = Color(0xFF4A5D85);
  static const light = Color(0xFFC9D3E6);

  // One colour per product stat.
  static const optic = Color(0xFF1D5A80);
  static const usability = Color(0xFF7A5A12);
  static const design = Color(0xFF9C2F43);
  static const durability = Color(0xFF3B6B51);
}

/// Base logical screen (portrait phone). The whole game is laid out on a board at least this big,
/// scaled to fit the screen. On wider screens (foldables, tablets) the board gets wider, on taller
/// ones taller, so it always fills the screen: read the real size with [boardSize].
const double gameW = 390;
const double gameH = 844;

/// The board is never wider than this (a square, for unfolded foldables).
const double maxBoardW = gameH;

/// The size of the game board on this screen (at least [gameW] × [gameH]).
/// Works anywhere: inside a [GameBoard] it reads the board, elsewhere (e.g. a screen's own
/// context, above its GameBoard) it works it out from the screen minus the safe area.
Size boardSize(BuildContext context) {
  final inBoard = _BoardScope.maybeOf(context);
  if (inBoard != null) return inBoard;
  final screen = MediaQuery.sizeOf(context);
  final pad = MediaQuery.paddingOf(context);
  return boardFor(Size(screen.width - pad.horizontal, screen.height - pad.vertical));
}

/// Board size for a screen of [screen] logical pixels: as wide (or tall) as needed to fill it.
Size boardFor(Size screen) {
  if (screen.width <= 0 || screen.height <= 0) return const Size(gameW, gameH);
  final aspect = screen.width / screen.height;
  if (aspect >= gameW / gameH) {
    return Size((gameH * aspect).clamp(gameW, maxBoardW).toDouble(), gameH); // wider screen
  }
  return Size(gameW, gameW / aspect); // taller screen
}

class _BoardScope extends InheritedWidget {
  const _BoardScope({required this.size, required super.child});
  final Size size;
  static Size? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<_BoardScope>()?.size;
  @override
  bool updateShouldNotify(_BoardScope old) => old.size != size;
}

TextStyle thai(double size, {Color color = AppColors.brown, bool bold = false}) => TextStyle(
      fontFamily: 'Kanit',
      fontSize: size,
      color: color,
      fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
      height: 1.3,
    );

TextStyle pixel(double size, {Color color = AppColors.brown}) => TextStyle(
      fontFamily: 'PixelifySans',
      fontFamilyFallback: const ['Kanit'], // Thai letters the pixel font doesn't have
      fontSize: size,
      color: color,
      fontWeight: FontWeight.w700,
      height: 1.1,
    );

/// Cream panel with a dark border and a hard drop shadow.
class PixelPanel extends StatelessWidget {
  const PixelPanel({super.key, required this.child, this.color = AppColors.cream, this.padding = const EdgeInsets.all(12)});

  final Widget child;
  final Color color;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        border: Border.all(color: AppColors.ink, width: 3),
        boxShadow: const [BoxShadow(color: AppColors.ink, offset: Offset(4, 4))],
      ),
      child: child,
    );
  }
}

/// Every screen is laid out on a fixed 390 x 844 board, scaled to fit the phone.
class GameBoard extends StatelessWidget {
  const GameBoard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ink,
      body: SafeArea(
        child: LayoutBuilder(builder: (context, box) {
          final size = boardFor(box.biggest);
          return SizedBox.expand(
            child: FittedBox(
              fit: BoxFit.contain,
              child: SizedBox(
                width: size.width,
                height: size.height,
                child: _BoardScope(size: size, child: ColoredBox(color: AppColors.navy, child: child)),
              ),
            ),
          );
        }),
      ),
    );
  }
}

/// Flat pixel-style button. [selected] gives it the bright yellow look.
class PixelButton extends StatelessWidget {
  const PixelButton({
    super.key,
    required this.child,
    required this.onTap,
    this.color = AppColors.creamDark,
    this.borderColor = const Color(0xFFB8A67A),
    this.height,
    this.padding = const EdgeInsets.symmetric(horizontal: 10),
  });

  final Widget child;
  final VoidCallback? onTap;
  final Color color;
  final Color borderColor;
  final double? height;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Material(
        color: color,
        shape: RoundedRectangleBorder(side: BorderSide(color: borderColor, width: 2)),
        child: InkWell(
          onTap: onTap,
          // widthFactor 1: hug the label inside a Wrap; still fills when the parent forces a width.
          child: Padding(padding: padding, child: Center(widthFactor: 1, child: child)),
        ),
      ),
    );
  }
}

/// Square "<" back button.
class BackSquare extends StatelessWidget {
  const BackSquare({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44,
      height: 44,
      child: PixelButton(
        color: AppColors.slate,
        borderColor: AppColors.slateLine,
        padding: EdgeInsets.zero,
        onTap: () => Navigator.of(context).pop(),
        child: Text('<', style: pixel(20, color: AppColors.cream)),
      ),
    );
  }
}

/// One-button message box in the pixel style (news, bankruptcy, …).
class MessageDialog extends StatelessWidget {
  const MessageDialog({super.key, required this.title, required this.body, required this.button});

  final String title;
  final String body;
  final String button;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(24),
      child: PixelPanel(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: thai(18, color: AppColors.red, bold: true), textAlign: TextAlign.center),
            const SizedBox(height: 10),
            Text(body, style: thai(16), textAlign: TextAlign.center),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: PixelButton(
                height: 52,
                color: AppColors.yellow,
                borderColor: AppColors.brown,
                onTap: () => Navigator.of(context).pop(),
                child: Text(button, style: thai(18, bold: true)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Asks yes / no. Pops with true when the player confirms.
Future<bool> confirmDialog(BuildContext context, String title, String body, String yes) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(24),
      child: PixelPanel(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: thai(18, bold: true), textAlign: TextAlign.center),
            const SizedBox(height: 10),
            Text(body, style: thai(15), textAlign: TextAlign.center),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(
                child: PixelButton(
                  height: 48,
                  onTap: () => Navigator.of(ctx).pop(false),
                  child: Text(tr('ยกเลิก', 'Cancel'), style: thai(16)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: PixelButton(
                  height: 48,
                  color: AppColors.red,
                  borderColor: AppColors.brown,
                  onTap: () => Navigator.of(ctx).pop(true),
                  child: Text(yes, style: thai(16, color: AppColors.cream, bold: true)),
                ),
              ),
            ]),
          ],
        ),
      ),
    ),
  );
  return ok ?? false;
}

/// Screen title row with a back button.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader(this.title, {super.key, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      const BackSquare(),
      const SizedBox(width: 10),
      Expanded(child: Text(title, style: thai(22, color: AppColors.cream, bold: true))),
      if (trailing != null) trailing!,
    ]);
  }
}

/// Pixel art image drawn with sharp, unsmoothed pixels.
class PixelImage extends StatelessWidget {
  const PixelImage(this.name, {super.key, required this.width, required this.height});

  final String name;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/$name.png',
      width: width,
      height: height,
      fit: BoxFit.fill,
      filterQuality: FilterQuality.none,
      isAntiAlias: false,
    );
  }
}

/// Colour of each product stat in bars, bubbles and labels.
const Map<Stat, Color> statColor = {
  Stat.optic: AppColors.optic,
  Stat.usability: AppColors.usability,
  Stat.design: AppColors.design,
  Stat.durability: AppColors.durability,
};


/// Spec names joined by " · " that only break between items, never inside one.
class SpecLine extends StatelessWidget {
  const SpecLine(this.items, {super.key, required this.style});
  final List<String> items;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => Wrap(children: [
        for (var i = 0; i < items.length; i++)
          Text(i == items.length - 1 ? items[i] : '${items[i]}\u00A0·\u00A0', style: style),
      ]);
}
