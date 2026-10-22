import 'package:flutter/material.dart';

import 'catalog.dart';
import 'dialogs.dart';
import 'game_state.dart';
import 'sim.dart';
import 'theme.dart';

/// The shop: items for one worker (idea points or money), ads for the product in development
/// (money → hype) and office decorations (money, lasting effects, shown in the office).
class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key, required this.state, this.tab = 0});

  final GameState state;
  final int tab;

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  late int _tab = widget.tab;
  String? _message;

  GameState get _s => widget.state;

  static const _tabs = ['ไอเดีย', 'ใช้เงิน', 'โฆษณา', 'ตกแต่ง'];

  Future<void> _buyItem(Item item) async {
    final i = await _pickWorker(item);
    if (i == null || !mounted) return;
    setState(() {
      final error = useItem(_s, item, i);
      _message = error ?? '${_s.workers[i].name} ได้รับ${item.name}! (${item.note})';
    });
  }

  Future<int?> _pickWorker(Item item) => showDialog<int>(
        context: context,
        builder: (ctx) => Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 40),
          child: PixelPanel(
            padding: const EdgeInsets.all(12),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('ให้${item.name}กับใคร?', style: thai(18, bold: true), textAlign: TextAlign.center),
              Text(item.note, style: thai(13, color: AppColors.muted), textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(children: [
                    for (var i = 0; i < _s.workers.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: PixelButton(
                          height: 52,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          onTap: () => Navigator.of(ctx).pop(i),
                          child: Row(children: [
                            staffFace(_s.workers[i], scale: 1.5),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                                Text(_s.workers[i].name, style: thai(14, bold: true), maxLines: 1, overflow: TextOverflow.ellipsis),
                                Text(
                                    _s.workers[i].present
                                        ? 'พลังงาน ${_s.workers[i].energy.round()}% · หมอน ${_s.workers[i].stamina}/$maxStamina'
                                        : 'พักที่บ้าน อีก ${_s.workers[i].awayDays} วัน',
                                    style: thai(12, color: AppColors.muted)),
                              ]),
                            ),
                          ]),
                        ),
                      ),
                  ]),
                ),
              ),
              PixelButton(height: 44, onTap: () => Navigator.of(ctx).pop(), child: Text('ยกเลิก', style: thai(15))),
            ]),
          ),
        ),
      );

  void _buyAd(Ad ad) => setState(() {
        final error = buyAd(_s, ad);
        _message = error ?? 'ลง${ad.name}แล้ว! กระแส ${_s.project!.fullName} +${ad.hype}';
      });

  Future<void> _buyDecor(Decor d) async {
    final ok = await confirmDialog(context, 'ซื้อ${d.name}?',
        '${baht(shopPrice(d.cost, _s.year))}\n${d.note}\nตั้งในออฟฟิศถาวร (ย้ายออฟฟิศก็ตามไปด้วย)', 'ซื้อเลย');
    if (!ok || !mounted) return;
    setState(() {
      final error = buyDecor(_s, d);
      _message = error ?? '${d.name} มาตั้งในออฟฟิศแล้ว! ${d.note}';
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = _s.project;
    return GameBoard(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ScreenHeader('ร้านค้า', trailing: Text(baht(_s.money), style: pixel(17, color: AppColors.yellow))),
          const SizedBox(height: 6),
          Row(children: [
            const PixelImage('idea', width: 16, height: 16),
            const SizedBox(width: 4),
            Text('ไอเดียพอยต์ ${_s.ideaPoints}', style: thai(14, color: AppColors.yellow)),
            const Spacer(),
            if (p != null) ...[
              const PixelImage('hud_hype', width: 16, height: 16),
              const SizedBox(width: 4),
              Text('กระแส ${p.hype}', style: thai(14, color: AppColors.cream)),
            ],
          ]),
          const SizedBox(height: 8),
          Row(children: [
            for (var k = 0; k < _tabs.length; k++)
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: k < _tabs.length - 1 ? 4 : 0),
                  child: PixelButton(
                    height: 40,
                    padding: EdgeInsets.zero,
                    color: k == _tab ? AppColors.yellow : AppColors.slate,
                    borderColor: k == _tab ? AppColors.cream : AppColors.slateLine,
                    onTap: () => setState(() => _tab = k),
                    child: Text(_tabs[k], style: thai(14, color: k == _tab ? AppColors.brown : AppColors.cream, bold: k == _tab)),
                  ),
                ),
              ),
          ]),
          const SizedBox(height: 8),
          Text(
              const [
                'ซื้อด้วยไอเดียพอยต์ (ได้จากการแก้บั๊ก) ให้พนักงาน 1 คน',
                'ซื้อด้วยเงินบริษัท ให้พนักงาน 1 คน',
                'ลงโฆษณาสินค้าที่กำลังพัฒนา: กระแสยิ่งสูง เดือนแรกยิ่งขายดี',
                'ของตกแต่งออฟฟิศ ซื้อครั้งเดียว ได้ผลถาวร',
              ][_tab],
              style: thai(13, color: AppColors.light)),
          const SizedBox(height: 6),
          Expanded(child: ListView(children: [
            if (_tab == 0) for (final it in items) _itemRow(it),
            if (_tab == 1) for (final it in moneyItems) _itemRow(it),
            if (_tab == 2) ...[
              if (p == null)
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text('ยังไม่มีสินค้าที่กำลังพัฒนา\nเริ่มพัฒนาสินค้าก่อนแล้วค่อยลงโฆษณา',
                      style: thai(15, color: AppColors.cream), textAlign: TextAlign.center),
                ),
              for (final ad in openAds(_s)) _adRow(ad, p),
            ],
            if (_tab == 3) for (final d in decorations) _decorRow(d),
          ])),
          if (_message != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              color: AppColors.brown,
              child: Text(_message!, style: thai(14, color: AppColors.cream), textAlign: TextAlign.center),
            ),
        ]),
      ),
    );
  }

  Widget _row({required Widget icon, required String name, required String note, required String price,
      required Color priceColor, required bool enabled, required VoidCallback onTap, String? tag}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: PixelButton(
        height: 58,
        color: enabled ? AppColors.cream : const Color(0xFFCFC6AE),
        borderColor: AppColors.brown,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        onTap: enabled ? onTap : null,
        child: Row(children: [
          Container(width: 40, height: 40, color: AppColors.creamDark, alignment: Alignment.center, child: icon),
          const SizedBox(width: 8),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(name, style: thai(15, bold: true), maxLines: 1, overflow: TextOverflow.ellipsis),
              Text(note, style: thai(12, color: AppColors.muted), maxLines: 2, overflow: TextOverflow.ellipsis),
            ]),
          ),
          const SizedBox(width: 6),
          Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(price, style: pixel(15, color: priceColor)),
            if (tag != null) Text(tag, style: thai(11, color: AppColors.durability, bold: true)),
          ]),
        ]),
      ),
    );
  }

  Widget _itemRow(Item it) {
    final cost = itemCost(_s, it);
    final afford = it.money ? _s.money >= cost : _s.ideaPoints >= cost;
    return _row(
      icon: PixelImage('shop_${it.icon}', width: 32, height: 32),
      name: it.name,
      note: it.note,
      price: it.money ? baht(cost) : '$cost',
      priceColor: it.money ? AppColors.brown : AppColors.optic,
      enabled: afford,
      onTap: () => _buyItem(it),
      tag: it.money ? null : 'ไอเดีย',
    );
  }

  Widget _adRow(Ad ad, Project? p) {
    final cost = shopPrice(ad.cost, _s.year);
    return _row(
      icon: PixelImage('shop_${ad.icon}', width: 32, height: 32),
      name: ad.name,
      note: 'กระแส +${ad.hype} ให้สินค้าที่กำลังพัฒนา',
      price: baht(cost),
      priceColor: AppColors.brown,
      enabled: p != null && _s.money >= cost && p.hype < maxHype,
      onTap: () => _buyAd(ad),
    );
  }

  Widget _decorRow(Decor d) {
    final owned = _s.decor.contains(d.id);
    final cost = shopPrice(d.cost, _s.year);
    return _row(
      icon: Image.asset('assets/images/deco_${d.id}.png', filterQuality: FilterQuality.none, width: 36, height: 36,
          fit: BoxFit.contain),
      name: d.name,
      note: d.note,
      price: owned ? 'มีแล้ว' : baht(cost),
      priceColor: owned ? AppColors.durability : AppColors.brown,
      enabled: !owned && _s.money >= cost,
      onTap: () => _buyDecor(d),
    );
  }
}
