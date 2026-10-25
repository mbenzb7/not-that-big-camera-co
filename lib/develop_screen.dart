import 'package:flutter/material.dart';

import 'lang.dart';
import 'catalog.dart';
import 'game_state.dart';
import 'spec_screen.dart';
import 'product_icon.dart';
import 'theme.dart';

/// Step 1 of a new product: what to make and who it's for — or a follow-up to a Hall of Fame hit.
/// Staff are chosen later, phase by phase, while the product is being developed.
/// Pops with the new [Project] (after the naming step) or null if cancelled.
class DevelopScreen extends StatefulWidget {
  const DevelopScreen({super.key, required this.state});

  final GameState state;

  @override
  State<DevelopScreen> createState() => _DevelopScreenState();
}

class _DevelopScreenState extends State<DevelopScreen> {
  String _typeId = productTypes.first.id;
  String? _theme;
  Released? _sequel; // when set, type and theme come from this product

  GameState get _s => widget.state;
  ProductType get _type => productTypeById(_typeId);

  void _pickSequel(Released? r) => setState(() {
        _sequel = r;
        if (r != null) {
          _typeId = r.typeId;
          _theme = r.theme.isEmpty ? null : r.theme;
        }
      });

  Future<void> _next() async {
    final project = await Navigator.of(context).push<Project>(
      MaterialPageRoute(
        builder: (_) => SpecScreen(state: _s, type: _type, theme: _theme!, sequel: _sequel),
      ),
    );
    if (project != null && mounted) Navigator.of(context).pop(project);
  }

  @override
  Widget build(BuildContext context) {
    final fit = _theme == null ? 0 : comboFit(_typeId, _theme!);
    final sequels = _s.released.where((r) => r.canMakeSequel).toList();
    final locked = _sequel != null;

    return GameBoard(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ScreenHeader(tr('พัฒนาสินค้าใหม่', 'New product')),
            const SizedBox(height: 12),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (sequels.isNotEmpty) ...[
                      PixelPanel(
                        color: const Color(0xFFFBE7A8),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(tr('ภาคต่อจาก Hall of Fame', 'Hall of Fame sequel'), style: thai(14, bold: true)),
                          Text(tr('ได้คะแนนรีวิวเพิ่ม และแฟนเก่าตามมาซื้อ', 'Better reviews, and old fans come back to buy'), style: thai(12, color: AppColors.muted)),
                          const SizedBox(height: 6),
                          // a drop-down: the list of Hall of Fame products gets long
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              color: _sequel == null ? AppColors.creamDark : AppColors.yellow,
                              border: Border.all(color: AppColors.brown, width: 3),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<Released?>(
                                value: _sequel,
                                isExpanded: true,
                                dropdownColor: AppColors.cream,
                                iconEnabledColor: AppColors.brown,
                                menuMaxHeight: 420,
                                onChanged: _pickSequel,
                                items: [
                                  DropdownMenuItem<Released?>(
                                    value: null,
                                    child: Text(tr('— สินค้าใหม่ (ไม่ใช่ภาคต่อ) —', '— New product (not a sequel) —'), style: thai(14, bold: true)),
                                  ),
                                  for (final r in sequels.reversed)
                                    DropdownMenuItem<Released?>(
                                      value: r,
                                      child: Row(children: [
                                        productIcon(r.typeId, 20, filmColor: r.filmColor),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: FittedBox(
                                            fit: BoxFit.scaleDown,
                                            alignment: AlignmentDirectional.centerStart,
                                            child: Text('${r.name} (${r.score})', style: thai(14), maxLines: 1, softWrap: false),
                                          ),
                                        ),
                                      ]),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ]),
                      ),
                      const SizedBox(height: 12),
                    ],

                    // 1 · product type
                    PixelPanel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(locked ? tr('1 · ประเภทสินค้า (ตามภาคแรก)', '1 · Product type (same as the original)') : tr('1 · ประเภทสินค้า', '1 · Product type'),
                              style: thai(14, color: AppColors.muted)),
                          const SizedBox(height: 6),
                          GridView.count(
                            crossAxisCount: 4,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            mainAxisSpacing: 6,
                            crossAxisSpacing: 6,
                            childAspectRatio: 0.9,
                            children: [for (final t in productTypes) _typeButton(t, locked)],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // 2 · theme
                    PixelPanel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(tr('2 · กลุ่มเป้าหมาย / ธีม', '2 · Audience / theme'), style: thai(14, color: AppColors.muted)),
                          const SizedBox(height: 6),
                          // equal-width buttons in a 3 × 3 grid
                          GridView.count(
                            crossAxisCount: 3,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            mainAxisSpacing: 6,
                            crossAxisSpacing: 6,
                            childAspectRatio: 2.6,
                            children: [
                              for (final th in themes)
                                PixelButton(
                                  padding: const EdgeInsets.symmetric(horizontal: 2),
                                  color: _theme == th ? AppColors.optic : AppColors.creamDark,
                                  borderColor: _theme == th ? AppColors.brown : const Color(0xFFB8A67A),
                                  onTap: locked && _sequel!.theme.isNotEmpty ? null : () => setState(() => _theme = th),
                                  child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.center, child: Text(L(th),
                                      style: thai(13, color: _theme == th ? AppColors.cream : AppColors.brown),
                                      maxLines: 1, softWrap: false)),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            color: AppColors.brown,
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    fit == 0
                                        ? tr('เลือกธีมเพื่อดูคอมโบ', 'Pick a theme to see the combo')
                                        : tr('คอมโบนี้ · ${comboFitLabel[fit]} · Lv${_s.comboLevel(_typeId, _theme!)}', 'This combo · ${L(comboFitLabel[fit])} · Lv${_s.comboLevel(_typeId, _theme!)}'),
                                    style: thai(14, color: AppColors.cream),
                                  ),
                                ),
                                for (var i = 1; i <= 3; i++)
                                  Container(
                                    width: 12,
                                    height: 12,
                                    margin: const EdgeInsets.only(left: 3),
                                    color: i <= fit ? AppColors.yellow : AppColors.muted,
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(border: Border.all(color: AppColors.slateLine, width: 2)),
                      child: Text(
                        tr('ระหว่างพัฒนาจะได้เลือกหัวหน้าแต่ละขั้น (แนวคิด → ออกแบบ → วิศวกรรม → ทดสอบผลิต) คนที่ถนัดด้านนั้นจะได้แต้มมากกว่า',
                            'During development you pick a lead for each phase. Someone whose speciality it is earns more points'),
                        style: thai(13, color: AppColors.light),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            PixelButton(
              height: 60,
              color: _theme == null ? AppColors.slate : AppColors.green,
              borderColor: AppColors.cream,
              onTap: _theme == null ? null : _next,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_theme == null ? tr('เลือกธีมก่อน', 'Pick a theme first') : tr('ถัดไป: เลือกสเปก', 'Next: choose specs'),
                      style: thai(19, color: _theme == null ? AppColors.light : AppColors.ink, bold: true)),
                  Text(tr('งบเริ่มต้น ${baht((_type.cost * costInflation(_s.year) / 1000).round() * 1000)} · ใช้เวลา ${monthsLabel(_type.devMonths)}', 'Starting budget ${baht((_type.cost * costInflation(_s.year) / 1000).round() * 1000)} · takes ${monthsLabel(_type.devMonths)}'),
                      style: thai(13, color: _theme == null ? AppColors.light : AppColors.ink)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _typeButton(ProductType t, bool locked) {
    final open = isAvailable(_s, t) && !locked;
    final selected = t.id == _typeId;
    final usable = isAvailable(_s, t);
    return PixelButton(
      color: selected ? AppColors.yellow : (usable ? AppColors.creamDark : const Color(0xFFD9D0B5)),
      borderColor: selected ? AppColors.brown : const Color(0xFFB8A67A),
      padding: const EdgeInsets.all(2),
      onTap: open ? () => setState(() => _typeId = t.id) : null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Opacity(opacity: usable ? 1 : 0.4, child: PixelImage(t.icon, width: 32, height: 32)),
          FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text(usable ? t.name : tr('ต้องวิจัย', 'Research it'),
              style: thai(12, color: usable ? AppColors.brown : AppColors.muted, bold: selected),
              maxLines: 1, softWrap: false)),
          if (usable) Text(monthsLabel(t.devMonths), style: thai(11, color: AppColors.muted), maxLines: 1),
        ],
      ),
    );
  }
}
