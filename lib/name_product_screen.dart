import 'package:flutter/material.dart';

import 'catalog.dart';
import 'game_state.dart';
import 'product_icon.dart';
import 'sim.dart';
import 'specs.dart';
import 'lang.dart';
import 'theme.dart';

/// Step 2 of a new product: choose or create a brand and type the model name.
/// Pops with the new [Project] when the player starts development.
class NameProductScreen extends StatefulWidget {
  const NameProductScreen({
    super.key,
    required this.state,
    required this.type,
    required this.theme,
    this.sequel,
    this.specs = const {},
  });

  final GameState state;
  final ProductType type;
  final String theme;
  final Released? sequel; // follow-up to this Hall of Fame product: same brand, next model name
  final Specs specs; // chosen on the spec screen

  @override
  State<NameProductScreen> createState() => _NameProductScreenState();
}

class _NameProductScreenState extends State<NameProductScreen> {
  late final TextEditingController _model = TextEditingController(
      text: widget.sequel == null
          ? suggestedModelName(
              widget.state, widget.type, widget.state.brands.isEmpty ? '' : widget.state.brands.first.name,
              specs: widget.specs)
          : nextModelName(widget.sequel!.model));
  final TextEditingController _newBrand = TextEditingController();

  /// Name of an existing brand, or null when the player is creating a new one.
  late String? _brand = widget.sequel?.brand ?? (widget.state.brands.isEmpty ? null : widget.state.brands.first.name);
  String? _error;

  /// Film rolls: this film's box colours, picked at random (tap the box to pick again).
  late int _filmColor = widget.type.id == 'film' ? newFilmColor(widget.state) : -1;

  void _rerollFilm() {
    if (_filmColor < 0) return;
    var next = _filmColor;
    for (var k = 0; k < 20 && next == _filmColor; k++) {
      next = newFilmColor(widget.state);
    }
    setState(() => _filmColor = next);
  }

  @override
  void initState() {
    super.initState();
    _model.addListener(() => setState(() {}));
    _newBrand.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _model.dispose();
    _newBrand.dispose();
    super.dispose();
  }

  String get _brandName => (_brand ?? _newBrand.text).trim();
  int get _cost => projectCost(widget.type.id, widget.specs, year: widget.state.year);

  void _start() {
    final s = widget.state;
    final brand = _brandName;
    final model = _model.text.trim();
    String? error;
    if (brand.isEmpty) {
      error = tr('ตั้งชื่อยี่ห้อก่อน', 'Name the brand first');
    } else if (model.isEmpty) {
      error = tr('ตั้งชื่อรุ่นก่อน', 'Name the model first');
    } else if (_brand == null && s.brands.any((b) => b.name.toLowerCase() == brand.toLowerCase())) {
      error = tr('มียี่ห้อนี้อยู่แล้ว เลือกจากรายการด้านบนได้เลย', 'That brand already exists: pick it from the list above');
    } else if (s.money < _cost) {
      error = tr('เงินทุนไม่พอ (ต้องใช้ ฿${commas(_cost)})', 'Not enough money (need ฿${commas(_cost)})');
    }
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.of(context).pop(Project(
      typeId: widget.type.id,
      theme: widget.theme,
      brand: brand,
      model: uniqueModelName(s, brand, model), // a name already used gets " #2", " #3"…
      sequelOf: widget.sequel?.name,
      specs: {for (final e in widget.specs.entries) e.key: List.of(e.value)},
      filmColor: _filmColor,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final t = widget.type;

    return GameBoard(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              const BackSquare(),
              const SizedBox(width: 10),
              Text(tr('ตั้งชื่อสินค้า', 'Name the product'), style: thai(22, color: AppColors.cream, bold: true)),
            ]),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(border: Border.all(color: AppColors.slateLine, width: 2)),
              child: Row(children: [
                productIcon(t.id, 48, filmColor: _filmColor),
                const SizedBox(width: 12),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${t.name} × ${L(widget.theme)}', style: thai(16, color: AppColors.cream, bold: true)),
                  Text(tr('คอมโบ: ${comboFitLabel[comboFit(t.id, widget.theme)]}', 'Combo: ${L(comboFitLabel[comboFit(t.id, widget.theme)])}'), style: thai(13, color: AppColors.light)),
                  SizedBox(
                    width: 250,
                    child: Text(specSummary(t.id, widget.specs),
                        style: thai(12, color: AppColors.light), maxLines: 2, overflow: TextOverflow.ellipsis),
                  ),
                ]),
              ]),
            ),
            const SizedBox(height: 12),
            PixelPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(tr('ยี่ห้อ', 'Brand'), style: thai(16, bold: true)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final b in s.brands)
                        PixelButton(
                          height: 52,
                          color: _brand == b.name ? AppColors.yellow : AppColors.creamDark,
                          borderColor: _brand == b.name ? AppColors.brown : const Color(0xFFB8A67A),
                          onTap: widget.sequel != null
                              ? null
                              : () => setState(() {
                                    _brand = b.name;
                                    _error = null;
                                  }),
                          child: Column(mainAxisSize: MainAxisSize.min, children: [
                            Text(b.name, style: pixel(17)),
                            Text(tr('แฟน ${commas(b.fans)}', 'Fans ${commas(b.fans)}'), style: thai(12)),
                          ]),
                        ),
                      if (widget.sequel == null)
                      PixelButton(
                        height: 52,
                        color: _brand == null ? AppColors.yellow : Colors.white,
                        borderColor: AppColors.brown,
                        onTap: () => setState(() {
                          _brand = null;
                          _error = null;
                        }),
                        child: Text(tr('+ ยี่ห้อใหม่', '+ New brand'), style: thai(14, bold: true)),
                      ),
                    ],
                  ),
                  if (_brand == null) ...[
                    const SizedBox(height: 8),
                    _field(_newBrand, tr('ชื่อยี่ห้อใหม่ เช่น Saeng', 'New brand name, e.g. Saeng'), 14),
                  ],
                  const SizedBox(height: 6),
                  Text(
                      widget.sequel != null
                          ? tr('ภาคต่อของ ${widget.sequel!.name} ใช้ยี่ห้อเดิม', 'A sequel to ${widget.sequel!.name} keeps the brand')
                          : tr('ใช้ยี่ห้อเดิม แฟนเก่าจำได้ · ยี่ห้อใหม่เริ่มชื่อเสียงจากศูนย์', 'An old brand keeps its fans · a new brand starts from zero'),
                      style: thai(13, color: AppColors.muted)),
                  const SizedBox(height: 10),
                  Text(tr('ชื่อรุ่น', 'Model name'), style: thai(16, bold: true)),
                  const SizedBox(height: 6),
                  _field(_model, tr('ชื่อรุ่น', 'Model name'), 16),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Center(child: Text(tr('ตัวอย่างกล่องสินค้า', 'Box preview'), style: thai(14, color: AppColors.light))),
            const SizedBox(height: 6),
            Center(
              child: Container(
                width: 240,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.brown,
                  border: Border.all(color: AppColors.cream, width: 3),
                  boxShadow: const [BoxShadow(color: AppColors.ink, offset: Offset(6, 6))],
                ),
                child: Column(children: [
                  GestureDetector(
                    onTap: _rerollFilm,
                    child: Container(
                      color: AppColors.yellow,
                      padding: const EdgeInsets.all(4),
                      child: productIcon(t.id, 64, filmColor: _filmColor),
                    ),
                  ),
                  if (_filmColor >= 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(tr('แตะกล่องเพื่อสุ่มสีใหม่', 'Tap the box for new colours'), style: thai(11, color: AppColors.light)),
                    ),
                  const SizedBox(height: 6),
                  Text(
                    // shows the name it will really get ("Color 200 #2" when Color 200 exists)
                    '${_brandName.isEmpty ? tr('[ยี่ห้อ]', '[brand]') : _brandName} '
                    '${_brandName.isEmpty || _model.text.trim().isEmpty ? _model.text.trim() : uniqueModelName(s, _brandName, _model.text.trim())}',
                    style: pixel(22, color: AppColors.yellow),
                    textAlign: TextAlign.center,
                  ),
                  Text('${t.name} · ${s.companyName}', style: thai(12, color: AppColors.cream), textAlign: TextAlign.center),
                ]),
              ),
            ),
            const Spacer(),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(_error!, style: thai(14, color: AppColors.red, bold: true), textAlign: TextAlign.center),
              ),
            PixelButton(
              height: 60,
              color: AppColors.green,
              borderColor: AppColors.cream,
              onTap: _start,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(tr('เริ่มพัฒนา', 'Start developing'), style: thai(20, color: AppColors.ink, bold: true)),
                Text(tr('งบ ฿${commas(_cost)} · เงินทุน ฿${commas(s.money)}', 'Budget ฿${commas(_cost)} · money ฿${commas(s.money)}'), style: thai(13, color: AppColors.ink)),
              ]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(TextEditingController c, String hint, int maxLength) {
    return TextField(
      controller: c,
      maxLength: maxLength,
      onChanged: (_) => setState(() => _error = null),
      style: pixel(18),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: thai(15, color: AppColors.muted),
        counterText: '',
        filled: true,
        fillColor: Colors.white,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        enabledBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: AppColors.brown, width: 3),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: AppColors.optic, width: 3),
        ),
      ),
    );
  }
}
