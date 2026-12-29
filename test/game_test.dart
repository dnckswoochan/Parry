import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parry/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('enter the valley, parry, pause and resume', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(MaterialApp(home: Game(prefs)));
    await tester.tap(find.text('출 사'));
    await tester.pump();
    for (int i = 0; i < 16; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('지금 !'), findsOneWidget);
    await tester.tap(find.text('패 링'));
    await tester.pump();
    expect(find.text('반격'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.pause));
    await tester.pump();
    await tester.pump(const Duration(seconds: 10));
    await tester.tap(find.text('계속하기'));
    await tester.pump();
    expect(find.text('4 / 5'), findsOneWidget);
  });
}
