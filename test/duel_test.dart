import 'package:flutter_test/flutter_test.dart';
import 'package:parry/duel.dart';

void main() {
  Duel attack() {
    final d = Duel(0, 0, 0);
    d.enemies
      ..clear()
      ..add(Hunter(330, 2)..wind = .32);
    return d;
  }

  test('strike connects only within reach', () {
    final still = attack()..tick(.4);
    expect(still.hp, 2);
    final retreat =
        attack()
          ..axis = -1
          ..tick(.4);
    expect(retreat.hp, 3);
    final leap =
        attack()
          ..jump()
          ..tick(.4);
    expect(leap.hp, 3);
  });
  test('only counters hurt enemies and every stage can be cleared', () {
    for (int i = 0; i < 6; i++) {
      final d = Duel(i, 0, 0)..parry();
      expect(d.enemies.first.hp, 2);
      for (int j = 0; j < 9000 && !d.over; j++) {
        d.tick(.01);
        if (d.ready) d.parry();
      }
      expect(d.enemies, isEmpty);
      expect(d.hp, 3);
    }
  });
}
