import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parry/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('move and jump simultaneously then pause', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(MaterialApp(home: Game(prefs)));
    await tester.tap(find.text('출 사'));
    await tester.pump();
    final d = tester.state<GameState>(find.byType(Game)).d;
    final stick = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('stick'))) + const Offset(40, 0),
    );
    await tester.tap(find.text('점프'));
    await tester.pump(const Duration(milliseconds: 90));
    expect(d.x, greaterThan(250));
    expect(d.y, greaterThan(0));
    await stick.up();
    await tester.tap(find.byIcon(Icons.pause));
    await tester.pump();
    final x = d.x;
    await tester.pump(const Duration(seconds: 2));
    expect(d.x, x);
    expect(d.axis, 0);
  });
}
