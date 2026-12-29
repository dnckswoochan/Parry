import 'package:flutter_test/flutter_test.dart';
import 'package:parry/duel.dart';

void main() {
  test('early, lockout and missed strike', () {
    final d = Duel(0, 0, 0);
    d.parry();
    d.parry();
    expect(d.hp, 2);
    expect(d.enemy, d.guard);
    d.tick(1);
    d.tick(2);
    expect(d.hp, 1);
  });
  test('perfect chain clears every duel', () {
    for (int i = 0; i < 6; i++) {
      final d = Duel(i, 0, 0);
      while (!d.over) {
        if (d.rest > 0) d.tick(0.7);
        d.tick(d.left - .04);
        d.parry();
      }
      expect(d.hp, 3);
    }
  });
}
