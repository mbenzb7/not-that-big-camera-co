import 'lang.dart';
import 'dart:math';

import 'package:flutter/material.dart';

import 'game_state.dart';
import 'storage.dart';
import 'office_screen.dart';
import 'owner.dart';
import 'owner_screen.dart';
import 'office_layouts.dart';
import 'theme.dart';

const List<String> _nameStarts = ['Moonlight', 'Little Lens', 'Golden Hour', 'Bright Prism', 'Half Frame', 'Silver Grain',
  'Tiny Shutter', 'Northern Light', 'Blue Hour', 'Paper Moon'];
const List<String> _nameEnds = ['Camera Co.', 'Optics', 'Photo Works', 'Camera Works', 'Optical Co.'];

/// Step 2 of a new game: the player names the company. The owner was made on [OwnerScreen].
class NewGameScreen extends StatefulWidget {
  const NewGameScreen({super.key, required this.ownerName, required this.owner});

  final String ownerName;
  final OwnerLook owner;

  @override
  State<NewGameScreen> createState() => _NewGameScreenState();
}

class _NewGameScreenState extends State<NewGameScreen> {
  final _random = Random();
  late final TextEditingController _name = TextEditingController(text: _randomName());
  String? _error;

  String _randomName() =>
      '${_nameStarts[_random.nextInt(_nameStarts.length)]} ${_nameEnds[_random.nextInt(_nameEnds.length)]}';

  @override
  void initState() {
    super.initState();
    _name.addListener(() => setState(() => _error = null));
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = tr('ตั้งชื่อบริษัทก่อนนะ', 'Name the company first'));
      return;
    }
    final state = GameState.newGame(name, ownerName: widget.ownerName, owner: widget.owner);
    await saveGame(state);
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => OfficeScreen(state: state)),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return GameBoard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 300,
            child: Stack(
              clipBehavior: Clip.hardEdge,
              children: [
                Positioned(
                  left: boardSize(context).width / 2 - roomFocus[0].dx * worldScale,
                  top: 150 - roomFocus[0].dy * worldScale,
                  child: const PixelImage('office0', width: worldW * worldScale, height: worldH * worldScale),
                ),
                Positioned.fill(child: Container(color: const Color(0x590D1322))),
                Positioned(
                  left: 66,
                  top: 24,
                  width: 290,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
                    decoration: BoxDecoration(
                      color: AppColors.cream,
                      border: Border.all(color: AppColors.ink, width: 4),
                      boxShadow: const [BoxShadow(color: AppColors.ink, offset: Offset(6, 6))],
                    ),
                    child: Column(children: [
                      Text('NOT THAT BIG', style: pixel(18, color: AppColors.red)),
                      Text('CAMERA CO.', style: pixel(28)),
                    ]),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 64,
                  child: Container(
                    color: const Color(0xD91F2A44),
                    padding: const EdgeInsets.only(left: 14, right: 70),
                    alignment: Alignment.centerLeft,
                    child: FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text(tr('ยินดีต้อนรับ ${widget.ownerName}!', 'Welcome, ${widget.ownerName}!'),
                        style: thai(20, color: AppColors.cream, bold: true), maxLines: 1, softWrap: false)),
                  ),
                ),
                Positioned(right: 18, bottom: 8, child: OwnerSprite(widget.owner, scale: 4)),
                const Positioned(left: 10, top: 10, child: BackSquare()),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    Expanded(
                      child: Text(tr('ค.ศ. $startYear · ห้องแถวเล็กๆ ใจกลางเมือง · ทุน ${baht(startingMoney)} · พนักงาน 3 คน', '$startYear · a little shophouse downtown · ${baht(startingMoney)} · 3 staff'),
                          style: thai(14, color: AppColors.light)),
                    ),
                    Text(tr('ขั้น 2/2', 'Step 2/2'), style: thai(14, color: AppColors.light)),
                  ]),
                  const SizedBox(height: 12),
                  PixelPanel(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(tr('ตั้งชื่อบริษัทของคุณ', 'Name your company'), style: thai(16, bold: true)),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _name,
                          maxLength: 24,
                          style: pixel(20),
                          decoration: const InputDecoration(
                            counterText: '',
                            filled: true,
                            fillColor: Colors.white,
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.zero,
                              borderSide: BorderSide(color: AppColors.brown, width: 3),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.zero,
                              borderSide: BorderSide(color: AppColors.optic, width: 3),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(tr('ชื่อนี้จะอยู่กับบริษัทตลอดเกม', 'The company keeps this name all game'), style: thai(13, color: AppColors.muted)),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: PixelButton(
                            height: 44,
                            borderColor: AppColors.brown,
                            onTap: () => _name.text = _randomName(),
                            child: Text(tr('สุ่มชื่อให้หน่อย', 'Random name'), style: thai(14)),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(border: Border.all(color: AppColors.slateLine, width: 2)),
                    child: Text(
                      tr('ยี่ห้อกล้อง เลนส์ และอุปกรณ์เสริม ตั้งเองได้ตอนสร้างสินค้าแต่ละชิ้น\nระวังเงินติดลบ! ถ้าติดลบ $bankruptAfterMonths เดือนติดกัน บริษัทจะล้มละลาย',
                          'You name the brands of your cameras, lenses and accessories as you make them\nWatch your money! $bankruptAfterMonths months in a row below zero means bankruptcy'),
                      style: thai(14, color: AppColors.light),
                    ),
                  ),
                  const Spacer(),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(_error!,
                          style: thai(14, color: AppColors.red, bold: true), textAlign: TextAlign.center),
                    ),
                  PixelButton(
                    height: 60,
                    color: AppColors.yellow,
                    borderColor: AppColors.cream,
                    onTap: _start,
                    child: Text(tr('เปิดบริษัท!', 'Open the company!'), style: thai(22, bold: true)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Loads the save and opens the office, or the new-game screen when there is no save.
