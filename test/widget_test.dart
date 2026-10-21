import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notthatbigcamera/develop_screen.dart';
import 'package:notthatbigcamera/game_state.dart';
import 'package:notthatbigcamera/owner_screen.dart';

void main() {
  testWidgets('develop screen asks for a theme before going on', (tester) async {
    await tester.pumpWidget(MaterialApp(home: DevelopScreen(state: GameState.newGame('Test Co.'))));

    expect(find.text('พัฒนาสินค้าใหม่'), findsOneWidget);
    expect(find.text('เลือกธีมก่อน'), findsOneWidget);

    await tester.ensureVisible(find.text('ข่าว'));
    await tester.tap(find.text('ข่าว'));
    await tester.pump();
    expect(find.text('ถัดไป: เลือกสเปก'), findsOneWidget);
  });

  testWidgets('owner creator needs a name before going on', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: OwnerScreen()));
    expect(find.text('สร้างเจ้าของบริษัท'), findsOneWidget);

    await tester.tap(find.text('ถัดไป: ตั้งชื่อบริษัท'));
    await tester.pump();
    expect(find.text('ตั้งชื่อเจ้าของก่อนนะ'), findsOneWidget);

    await tester.tap(find.text('หญิง'));
    await tester.pump();
    expect(find.text('ยาว'), findsOneWidget); // untouched look switches to the female default hair
  });
}
