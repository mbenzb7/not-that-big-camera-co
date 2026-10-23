import 'dart:math';

import 'package:flutter/material.dart';

import 'new_game_screen.dart';
import 'owner.dart';
import 'owner_parts.dart';
import 'lang.dart';
import 'theme.dart';

/// Step 1 of a new game: create the company owner (name, gender, hair, skin, clothes, shoes).
class OwnerScreen extends StatefulWidget {
  const OwnerScreen({super.key});

  @override
  State<OwnerScreen> createState() => _OwnerScreenState();
}

class _OwnerScreenState extends State<OwnerScreen> {
  final _random = Random();
  OwnerLook _look = OwnerLook.forGender(Gender.male);
  final TextEditingController _name = TextEditingController();
  bool _customised = false; // once the player changes a part, switching gender keeps their choices
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _change(void Function() edit) => setState(() {
        edit();
        _customised = true;
        _error = null;
      });

  void _setGender(Gender g) => setState(() {
        if (_customised) {
          _look.gender = g;
        } else {
          final keepSkin = _look.skin;
          _look = OwnerLook.forGender(g)..skin = keepSkin;
        }
      });

  void _next() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = tr('ตั้งชื่อเจ้าของก่อนนะ', 'Name the owner first'));
      return;
    }
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => NewGameScreen(ownerName: name, owner: _look.copy()),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return GameBoard(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Expanded(child: Text(tr('สร้างเจ้าของบริษัท', 'Create the owner'), style: thai(22, color: AppColors.cream, bold: true))),
              Text(tr('ขั้น 1/2', 'Step 1/2'), style: thai(14, color: AppColors.light)),
            ]),
            const SizedBox(height: 10),

            // Preview + name + gender
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 128,
                  height: 216,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFF9CC2B4),
                    border: Border.all(color: AppColors.ink, width: 3),
                    boxShadow: const [BoxShadow(color: AppColors.ink, offset: Offset(4, 4))],
                  ),
                  child: OwnerSprite(_look, scale: 9),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: PixelPanel(
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(tr('ชื่อเจ้าของ', 'Owner name'), style: thai(14, bold: true)),
                        const SizedBox(height: 4),
                        TextField(
                          controller: _name,
                          maxLength: 16,
                          onChanged: (_) => setState(() => _error = null),
                          style: thai(18, bold: true),
                          decoration: InputDecoration(
                            hintText: tr('เช่น คุณเบนซ์', 'e.g. Benz'),
                            hintStyle: thai(15, color: AppColors.muted),
                            counterText: '',
                            filled: true,
                            fillColor: Colors.white,
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                            enabledBorder: const OutlineInputBorder(
                              borderRadius: BorderRadius.zero,
                              borderSide: BorderSide(color: AppColors.brown, width: 3),
                            ),
                            focusedBorder: const OutlineInputBorder(
                              borderRadius: BorderRadius.zero,
                              borderSide: BorderSide(color: AppColors.optic, width: 3),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(tr('เพศ', 'Gender'), style: thai(14, bold: true)),
                        const SizedBox(height: 4),
                        Row(children: [
                          for (final g in Gender.values) ...[
                            if (g != Gender.values.first) const SizedBox(width: 6),
                            Expanded(
                              child: PixelButton(
                                height: 40,
                                color: _look.gender == g ? AppColors.yellow : AppColors.creamDark,
                                borderColor: _look.gender == g ? AppColors.brown : const Color(0xFFB8A67A),
                                onTap: () => _setGender(g),
                                child: Text(genderLabel[g]!, style: thai(15, bold: _look.gender == g)),
                              ),
                            ),
                          ],
                        ]),
                        const SizedBox(height: 10),
                        PixelButton(
                          height: 40,
                          borderColor: AppColors.brown,
                          onTap: () => _change(() {
                            final g = _look.gender;
                            _look = OwnerLook.random(_random)..gender = g;
                          }),
                          child: Text(tr('สุ่มหน้าตา', 'Random look'), style: thai(14)),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Parts
            Expanded(
              child: PixelPanel(
                padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      _styleRow(tr('ทรงผม', 'Hair'), ownerHair.map((h) => h.name).toList(), _look.hair,
                          (i) => _change(() => _look.hair = i)),
                      _colorRow(tr('สีผม', 'Hair colour'), ownerHairColors, _look.hairColor, (i) => _change(() => _look.hairColor = i)),
                      _colorRow(tr('สีผิว', 'Skin'), ownerSkins, _look.skin, (i) => _change(() => _look.skin = i)),
                      _styleRow(tr('เสื้อ', 'Top'), ownerTops.map((t) => t.name).toList(), _look.top,
                          (i) => _change(() => _look.top = i)),
                      _colorRow(tr('สีเสื้อ', 'Top colour'), ownerClothColors, _look.topColor, (i) => _change(() => _look.topColor = i)),
                      _styleRow(tr('กางเกง/กระโปรง', 'Bottoms'), ownerBottoms.map((b) => b.name).toList(), _look.bottom,
                          (i) => _change(() => _look.bottom = i)),
                      _colorRow(tr('สีกางเกง/กระโปรง', 'Bottoms colour'), ownerClothColors, _look.bottomColor,
                          (i) => _change(() => _look.bottomColor = i)),
                      _styleRow(tr('รองเท้า', 'Shoes'), ownerShoes.map((s) => s.name).toList(), _look.shoes,
                          (i) => _change(() => _look.shoes = i)),
                      _colorRow(tr('สีรองเท้า', 'Shoe colour'), ownerShoeColors, _look.shoeColor, (i) => _change(() => _look.shoeColor = i)),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(_error!, style: thai(14, color: AppColors.red, bold: true), textAlign: TextAlign.center),
              ),
            PixelButton(
              height: 58,
              color: AppColors.yellow,
              borderColor: AppColors.cream,
              onTap: _next,
              child: Text(tr('ถัดไป: ตั้งชื่อบริษัท', 'Next: name the company'), style: thai(20, bold: true)),
            ),
          ],
        ),
      ),
    );
  }

  /// Label, ◀ value ▶ — for picking a style.
  Widget _styleRow(String label, List<String> names, int index, ValueChanged<int> onPick) {
    final n = names.length;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        SizedBox(width: 118, child: Text(label, style: thai(14, bold: true))),
        _arrow('<', () => onPick((index - 1 + n) % n)),
        Expanded(
          child: Container(
            height: 40,
            alignment: Alignment.center,
            color: AppColors.creamDark,
            child: Text(names[index], style: thai(15)),
          ),
        ),
        _arrow('>', () => onPick((index + 1) % n)),
      ]),
    );
  }

  /// Label and a row of colour swatches.
  Widget _colorRow(String label, List<int> colors, int index, ValueChanged<int> onPick) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        SizedBox(width: 118, child: Text(label, style: thai(14, bold: true))),
        Expanded(
          child: Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              for (var i = 0; i < colors.length; i++)
                Semantics(
                  button: true,
                  selected: i == index,
                  label: '$label ${i + 1}',
                  child: GestureDetector(
                    onTap: () => onPick(i),
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: Color(colors[i]),
                        border: Border.all(
                          color: i == index ? AppColors.ink : const Color(0xFFB8A67A),
                          width: i == index ? 3 : 1,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ]),
    );
  }

  Widget _arrow(String symbol, VoidCallback onTap) => SizedBox(
        width: 44,
        height: 40,
        child: PixelButton(
          color: AppColors.slate,
          borderColor: AppColors.slateLine,
          padding: EdgeInsets.zero,
          onTap: onTap,
          child: Text(symbol, style: pixel(20, color: AppColors.cream)),
        ),
      );
}
