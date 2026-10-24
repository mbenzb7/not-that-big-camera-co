import 'package:flutter/material.dart';

import 'catalog.dart';
import 'dialogs.dart';
import 'game_state.dart';
import 'sim.dart';
import 'lang.dart';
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

  static List<String> get _tabs =>
      isThai ? const ['ไอเดีย', 'ใช้เงิน', 'โฆษณา', 'ตกแต่ง'] : const ['Ideas', 'Money', 'Ads', 'Decor'];

  Future<void> _buyItem(Item item) async {
    final i = await _pickWorker(item);
    if (i == null || !mounted) return;
    setState(() {
      final error = useItem(_s, item, i);
      _message = error ?? tr('${_s.workers[i].name} ได้รับ${item.name}! (${item.note})', '${_s.workers[i].name} got the ${item.name}! (${item.note})');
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
              Text(tr('ให้${item.name}กับใคร?', 'Who gets the ${item.name}?'), style: thai(18, bold: true), textAlign: TextAlign.center),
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
                                FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text(_s.workers[i].name, style: thai(14, bold: true), maxLines: 1, softWrap: false)),
                                Text(
                                    _s.workers[i].present
                                        ? tr('พลังงาน ${_s.workers[i].energy.round()}% · หมอน ${_s.workers[i].stamina}/$maxStamina', 'Energy ${_s.workers[i].energy.round()}% · pillows ${_s.workers[i].stamina}/$maxStamina')
                                        : tr('พักที่บ้าน อีก ${_s.workers[i].awayDays} วัน', 'Resting at home, ${_s.workers[i].awayDays} more days'),
                                    style: thai(12, color: AppColors.muted)),
                              ]),
                            ),
                          ]),
                        ),
                      ),
                  ]),
                ),
              ),
              PixelButton(height: 44, onTap: () => Navigator.of(ctx).pop(), child: Text(tr('ยกเลิก', 'Cancel'), style: thai(15))),
            ]),
          ),
        ),
      );

  void _buyAd(Ad ad) => setState(() {
        final error = buyAd(_s, ad);
        _message = error ?? tr('ลง${ad.name}แล้ว! กระแส ${_s.project!.fullName} +${ad.hype}', '${ad.name} is out! ${_s.project!.fullName} hype +${ad.hype}');
      });

  Future<void> _buyDecor(Decor d) async {
    final ok = await confirmDialog(context, tr('ซื้อ${d.name}?', 'Buy the ${d.name}?'),
        tr('${baht(shopPrice(d.cost, _s.year))}\n${d.note}\nตั้งในออฟฟิศถาวร (ย้ายออฟฟิศก็ตามไปด้วย)', '${baht(shopPrice(d.cost, _s.year))}\n${d.note}\nStays in the office for good (and moves with you)'), tr('ซื้อเลย', 'Buy'));
    if (!ok || !mounted) return;
    setState(() {
      final error = buyDecor(_s, d);
      _message = error ?? tr('${d.name} มาตั้งในออฟฟิศแล้ว! ${d.note}', 'The ${d.name} is in the office! ${d.note}');
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = _s.project;
    return GameBoard(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ScreenHeader(tr('ร้านค้า', 'Shop'), trailing: Text(baht(_s.money), style: pixel(17, color: AppColors.yellow))),
          const SizedBox(height: 6),
          Row(children: [
            const PixelImage('idea', width: 16, height: 16),
            const SizedBox(width: 4),
            Text(tr('ไอเดียพอยต์ ${_s.ideaPoints}', 'Idea points ${_s.ideaPoints}'), style: thai(14, color: AppColors.yellow)),
            const Spacer(),
            if (p != null) ...[
              const PixelImage('hud_hype', width: 16, height: 16),
              const SizedBox(width: 4),
              Text(tr('กระแส ${p.hype}', 'Hype ${p.hype}'), style: thai(14, color: AppColors.cream)),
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
              [
                tr('ซื้อด้วยไอเดียพอยต์ (ได้จากการแก้บั๊ก) ให้พนักงาน 1 คน', 'Paid with idea points (from fixing bugs), for one staff member'),
                tr('ซื้อด้วยเงินบริษัท ให้พนักงาน 1 คน', 'Paid with company money, for one staff member'),
                tr('ลงโฆษณาสินค้าที่กำลังพัฒนา: กระแสยิ่งสูง เดือนแรกยิ่งขายดี', 'Advertise the product in development: more hype, better first month'),
                tr('ของตกแต่งออฟฟิศ ซื้อครั้งเดียว ได้ผลถาวร', 'Office decor: buy once, lasting effect'),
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
                  child: Text(tr('ยังไม่มีสินค้าที่กำลังพัฒนา\nเริ่มพัฒนาสินค้าก่อนแล้วค่อยลงโฆษณา', 'Nothing in development yet\nStart a product, then advertise it'),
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
              FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text(name, style: thai(15, bold: true), maxLines: 1, softWrap: false)),
              Text(note, style: thai(12, color: AppColors.muted)),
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
      tag: it.money ? null : tr('ไอเดีย', 'Idea'),
    );
  }

  Widget _adRow(Ad ad, Project? p) {
    final cost = shopPrice(ad.cost, _s.year);
    return _row(
      icon: PixelImage('shop_${ad.icon}', width: 32, height: 32),
      name: ad.name,
      note: tr('กระแส +${ad.hype} ให้สินค้าที่กำลังพัฒนา', 'Hype +${ad.hype} for the product in development'),
      price: baht(cost),
      priceColor: AppColors.brown,
      enabled: p != null && _s.money >= cost && p.hype < maxHype,
      onTap: () => _buyAd(ad),
    );
  }

  Widget _decorRow(Decor d) {
    final owned = _s.decor.contains(d.id);
    final cost = shopPrice(d.cost, _s.year);
    final noRoom = _s.officeLevel < d.minOffice; // needs a bigger office
    return _row(
      icon: Image.asset('assets/images/deco_${d.id}.png', filterQuality: FilterQuality.none, width: 36, height: 36,
          fit: BoxFit.contain),
      name: d.name,
      note: noRoom ? '${d.note}\n${tr('ต้องย้ายไป${offices[d.minOffice].name}ก่อน', 'Needs the ${offices[d.minOffice].name}')}' : d.note,
      price: owned ? tr('มีแล้ว', 'Owned') : baht(cost),
      priceColor: owned ? AppColors.durability : AppColors.brown,
      enabled: !owned && !noRoom && _s.money >= cost,
      onTap: () => _buyDecor(d),
    );
  }
}
