import 'dart:math';

const foes = ['죽림객', '적월도', '설산검', '흑풍살', '백련사', '천마'];

class Hunter {
  double x, dir = -1, wind = 0, recover = 0;
  int hp;
  final bool boss;
  Hunter(this.x, this.hp, {this.boss = false});
  double get reach => boss ? 152 : 112;
}

class Duel {
  final int stage, body, focus;
  Duel(this.stage, this.body, this.focus) {
    hp = 3 + body;
    enemies.addAll([
      Hunter(570, 2),
      Hunter(38, 2),
      Hunter(1290, 2 + stage ~/ 2),
      Hunter(1640, 4 + stage, boss: true),
    ]);
  }
  final enemies = <Hunter>[];
  late int hp;
  int combo = 0, jumps = 0;
  double x = 250,
      y = 0,
      vy = 0,
      axis = 0,
      face = 1,
      rest = 0,
      lock = 0,
      grace = 0,
      gap = 0,
      flash = 0;
  String result = '';
  double get camera => (x - 400).clamp(0, 1100).toDouble();
  double get window => .32 - stage * .036 + focus * .012;
  bool get over => hp <= 0 || enemies.isEmpty;
  bool near(Hunter e) =>
      y < 65 && (x - e.x) * e.dir >= -12 && (x - e.x) * e.dir <= e.reach;
  bool open(Hunter e) => e.wind > 0 && e.wind <= window && near(e);
  bool get ready => lock <= 0 && enemies.any(open);
  void jump() {
    if (jumps >= 2 || over) return;
    jumps++;
    vy = 475;
  }

  void parry() {
    if (over || lock > 0) return;
    lock = .39;
    final targets = enemies.where(open).toList();
    if (targets.isEmpty) {
      flash = .22;
      result = '헛손질';
      return;
    }
    for (final e in targets) {
      face = -e.dir;
      combo++;
      final perfect = e.wind <= .075;
      e.hp -= (perfect ? 2 : 1) + (combo % 4 == 0 ? 1 : 0);
      e.wind = 0;
      e.recover = .6;
      e.x = (e.x + face * 72).clamp(38, 1862).toDouble();
      result = perfect ? '절묘' : '반격';
    }
    enemies.removeWhere((e) => e.hp <= 0);
    rest = .32;
    flash = .5;
    lock = .08;
    grace = .24;
  }

  void tick(double elapsed) {
    while (elapsed > 0 && !over) {
      final step = min(elapsed, 1 / 120);
      elapsed -= step;
      rest = max(0, rest - step);
      flash = max(0, flash - step);
      final dt = step * (rest > 0 ? 0.18 : 1.0);
      lock = max(0, lock - dt);
      gap -= dt;
      grace -= dt;
      x = (x + axis * 285 * dt).clamp(38, 1862).toDouble();
      if (axis != 0) face = axis.sign;
      vy -= 1140 * dt;
      y += vy * dt;
      if (y <= 0) {
        y = vy = 0;
        jumps = 0;
      }
      for (final e in enemies) {
        if (e.recover > 0) {
          e.recover -= dt;
          continue;
        }
        if (e.wind > 0) {
          e.wind -= dt;
          if (e.wind <= 0) {
            e.recover = .66;
            if (near(e) && grace <= 0) {
              hp--;
              combo = 0;
              grace = .7;
              flash = .4;
              result = '피격';
              x = (x + e.dir * 48).clamp(38, 1862).toDouble();
              if (hp == 0) {
                rest = .4;
                return;
              }
            }
          }
          continue;
        }
        final dist = x - e.x;
        e.dir = dist >= 0 ? 1 : -1;
        if (dist.abs() > e.reach * .72) {
          if (enemies.any(
            (other) =>
                other != e &&
                (other.x - e.x) * e.dir > 0 &&
                (other.x - e.x).abs() < 46 &&
                (other.x - x) * dist < 0,
          ))
            continue;
          e.x += e.dir * (98 + stage * 13 + (e.boss ? 26 : 0)) * dt;
        } else if (gap <= 0) {
          e.wind = .83 - stage * .062 - (e.boss && e.hp.isEven ? 0.1 : 0);
          gap = e.wind + .16;
        }
      }
    }
  }
}
