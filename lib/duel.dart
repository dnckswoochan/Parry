import 'dart:math';

const foes = ['죽림객', '적월도', '설산검', '흑풍살', '백련사', '천마'];

class Duel {
  final int stage, body, focus;
  Duel(this.stage, this.body, this.focus) {
    hp = life;
    enemy = guard;
  }
  late int hp, enemy;
  int turn = 0, combo = 0;
  double left = 1.8, span = 1.8, rest = 0;
  String result = '';
  int get life => 3 + body;
  int get guard => 5 + stage * 2;
  double get window => .36 - .044 * stage + .012 * focus;
  bool get over => hp <= 0 || enemy <= 0;
  bool get ready => rest <= 0 && !over && left <= window;
  void tick(double dt) {
    if (over) return;
    if (rest > 0) {
      rest = max(0, rest - dt);
      return;
    }
    left -= dt;
    if (left <= 0) resolve(false, '늦음');
  }

  void parry() {
    if (over || rest > 0) return;
    resolve(ready, ready ? (left <= .075 ? '절묘' : '반격') : '성급');
  }

  void resolve(bool hit, String label) {
    result = label;
    if (hit) {
      combo++;
      enemy = max(
        0,
        enemy - (label == '절묘' ? 2 : 1) - (combo % 4 == 0 ? 1 : 0),
      );
    } else {
      hp--;
      combo = 0;
    }
    rest = hit ? 0.48 : .65;
    turn++;
    span =
        left =
            1.55 -
            stage * .124 +
            [0.0, .23, -.16, .38, -.22][(turn * (stage % 3 + 1)) % 5];
  }
}
