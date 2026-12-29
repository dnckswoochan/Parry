import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'duel.dart';

const ink = Color(0xff111d22),
    paper = Color(0xfff6e3bb),
    gold = Color(0xffffc262),
    red = Color(0xffbd4031);
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(),
      home: Game(prefs),
    ),
  );
}

class Game extends StatefulWidget {
  final SharedPreferences prefs;
  const Game(this.prefs, {super.key});
  @override
  State<Game> createState() => GameState();
}

class GameState extends State<Game>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late Ticker ticker;
  late Duel d;
  int stage = 0, body = 0, focus = 0;
  double time = 0;
  Duration? last;
  String mode = 'home';
  @override
  void initState() {
    super.initState();
    final save = widget.prefs.getStringList('path');
    if (save != null) {
      stage = int.parse(save[0]);
      body = int.parse(save[1]);
      focus = int.parse(save[2]);
    }
    d = Duel(stage, body, focus);
    WidgetsBinding.instance.addObserver(this);
    ticker = createTicker((now) {
      final dt = min(.1, (now - (last ?? now)).inMicroseconds / 1e6);
      last = now;
      if (mode == 'pause') return;
      setState(() {
        time += dt * (mode == 'fight' && d.rest > 0 && d.combo > 0 ? 0.18 : 1);
        if (mode == 'fight') {
          if (d.over) {
            d.rest -= dt;
            if (d.rest <= 0)
              mode =
                  d.hp == 0
                      ? 'lost'
                      : stage == 5
                      ? 'end'
                      : 'won';
          } else {
            d.tick(dt);
          }
        }
      });
    })..start();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && mode == 'fight')
      setState(() => mode = 'pause');
  }

  @override
  void dispose() {
    ticker.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void start() {
    d = Duel(stage, body, focus);
    mode = 'fight';
  }

  void advance(int choice) {
    if (choice == 0) {
      body++;
    } else {
      focus++;
    }
    stage++;
    save();
    start();
  }

  void save() =>
      widget.prefs.setStringList('path', ['$stage', '$body', '$focus']);
  Widget label(String s, double size, [Color color = paper]) => Text(
    s,
    textAlign: TextAlign.center,
    style: TextStyle(
      fontSize: size,
      color: color,
      fontWeight: FontWeight.bold,
      letterSpacing: 1.5,
      height: 1.4,
    ),
  );
  Widget button(String s, VoidCallback action) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: red,
        minimumSize: const Size(270, 52),
        shape: const BeveledRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(7)),
        ),
      ),
      onPressed: () => setState(action),
      child: label(s, 17),
    ),
  );
  @override
  Widget build(BuildContext context) {
    final fighting = mode == 'fight';
    return Scaffold(
      backgroundColor: ink,
      body: SafeArea(
        child: Center(
          child: FittedBox(
            child: SizedBox(
              width: 390,
              height: 760,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(painter: Valley(time, d, fighting)),
                  ),
                  Positioned(
                    top: 26,
                    left: 0,
                    right: 0,
                    child: Column(
                      children: [
                        label(
                          '第  ${stage + 1}  關    ◆    ${['청죽림', '월하교', '설령', '흑풍곡', '연화봉', '천마전'][stage]}',
                          14,
                          gold,
                        ),
                        if (mode == 'home') ...[
                          label('Parry!', 72),
                          label('一   무  검  강  호   一', 17),
                        ],
                        if (mode != 'home') ...[
                          label(foes[stage], 30),
                          SizedBox(
                            width: 230,
                            child: LinearProgressIndicator(
                              value: d.enemy / d.guard,
                              color: red,
                              backgroundColor: Colors.white24,
                              minHeight: 6,
                            ),
                          ),
                          label('${d.enemy} / ${d.guard}', 13),
                          if (fighting)
                            label(
                              d.rest > 0
                                  ? d.result
                                  : d.ready
                                  ? '지금 !'
                                  : '검기를 읽어라',
                              24,
                              d.ready || d.combo > 0 ? gold : paper,
                            ),
                        ],
                      ],
                    ),
                  ),
                  if (fighting)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: IconButton(
                        onPressed: () => setState(() => mode = 'pause'),
                        icon: const Icon(Icons.pause),
                      ),
                    ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 28,
                    child: Column(
                      children: [
                        if (fighting) ...[
                          label(
                            '체력  ${'◆' * d.hp}${'◇' * (d.life - d.hp)}    ·    ${d.combo} 연속',
                            16,
                          ),
                          const SizedBox(height: 14),
                          Listener(
                            onPointerDown: (_) {
                              if (d.rest > 0 || d.over) return;
                              setState(d.parry);
                              if (d.combo > 0) HapticFeedback.lightImpact();
                            },
                            child: Container(
                              width: 146,
                              height: 146,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: d.ready ? gold : red,
                                border: Border.all(color: paper, width: 3),
                              ),
                              child: label('패 링', 26, d.ready ? ink : paper),
                            ),
                          ),
                          label('금빛 원이 겹칠 때 한 번 누르세요', 13),
                        ] else if (mode == 'home') ...[
                          label('먼저 검을 뽑지 않는 자', 22, gold),
                          label(
                            '여섯 고수의 검을 되돌려 강호를 평정하라.\n원이 금빛으로 변할 때 패링하세요.\n너무 일찍 눌러도 체력을 잃습니다.',
                            15,
                          ),
                          button(
                            stage == 0 ? '출 사' : '이어하기  ·  ${foes[stage]}',
                            start,
                          ),
                        ] else if (mode == 'won') ...[
                          label('승리  ·  심법 선택', 23, gold),
                          label('다음 상대    ${foes[stage + 1]}', 16),
                          button('금강공    체력 +1', () => advance(0)),
                          button('명경심법    패링 +12ms', () => advance(1)),
                        ] else if (mode == 'end') ...[
                          label('천하제일', 32, gold),
                          label('천마의 검이 부러졌다.\n그대의 검은 끝내 칼집을 떠나지 않았다.', 16),
                          button('새 여정', () {
                            stage = body = focus = 0;
                            save();
                            mode = 'home';
                          }),
                        ] else ...[
                          label(mode == 'pause' ? '운기조식' : '패 배', 28, gold),
                          button(mode == 'pause' ? '계속하기' : '재도전', () {
                            if (mode == 'pause') {
                              mode = 'fight';
                            } else {
                              start();
                            }
                          }),
                          button('표제로', () => mode = 'home'),
                        ],
                        const SizedBox(height: 12),
                        label('금강공  $body    │    명경심법  $focus', 13, gold),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class Valley extends CustomPainter {
  final double t;
  final Duel d;
  final bool active;
  Valley(this.t, this.d, this.active);
  @override
  bool shouldRepaint(Valley old) => true;
  @override
  void paint(Canvas c, Size size) {
    c.clipRect(Offset.zero & size);
    final p = Paint();
    void line(double x, double y, double a, double b, double w, Color color) {
      c.drawLine(
        Offset(x, y),
        Offset(a, b),
        p
          ..color = color
          ..strokeWidth = w,
      );
    }

    void poly(List<double> q, Color color) {
      final path = Path()..moveTo(q[0], q[1]);
      for (int i = 2; i < q.length; i += 2) {
        path.lineTo(q[i], q[i + 1]);
      }
      c.drawPath(path..close(), p..color = color);
    }

    c.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            ink,
            const Color(0xff536f73),
            [
              paper,
              const Color(0xffffad82),
              Colors.white,
              const Color(0xff97a2b6),
              const Color(0xffebbcd0),
              gold,
            ][d.stage],
            ink,
            ink,
          ],
          stops: const [0, .26, .44, .67, 1],
        ).createShader(Offset.zero & size),
    );
    c.drawCircle(const Offset(270, 246), 54, p..color = paper);
    for (int n = 0; n < 3; n++) {
      final path = Path()..moveTo(0, 456);
      for (int x = 0; x <= 393; x += 3) {
        path.lineTo(
          x.toDouble(),
          316 +
              n * 43 +
              42 * sin(x * .018 + n * 4 + d.stage) +
              11 * sin(x * .074 + n) +
              4 * sin(x * 1.2),
        );
      }
      c.drawPath(
        path
          ..lineTo(393, 460)
          ..close(),
        p
          ..color =
              [
                const Color(0x55647c78),
                const Color(0x99516a68),
                const Color(0xff31474b),
              ][n],
      );
    }
    for (int j = 0; j < 2; j++) {
      c.save();
      if (j == 1) {
        c.translate(390, 0);
        c.scale(-1, 1);
      }
      for (int i = 0; i < 3; i++) {
        final x = 9.0 + i * 13;
        line(x, 439, x - 25, 105.0 + i * 38, 6, ink);
        for (int k = 0; k < 5; k++) {
          final y = 182.0 + k * 47 + i * 9;
          poly([x - 13, y, x + 27, y - 16, x + 54, y - 12, x + 22, y - 9], ink);
          poly([x - 7, y, x + 15, y + 7, x + 31, y + 29], ink);
        }
      }
      c.restore();
    }
    for (int i = 0; i < 23; i++) {
      final x = (i * 77 + t * 27) % 420 - 14, y = 185 + (i * 63 + t * 19) % 280;
      line(x, y, x + 6, y + 3 * sin(i + t), 2, red);
    }
    line(0, 443, 390, 443, 8, ink);
    line(0, 438, 390, 438, 1, paper);
    final hit = active && d.rest > 0;
    final lunge =
        hit
            ? 1.0
            : active
            ? pow(1 - (d.left / d.span).clamp(0, 1), 4).toDouble()
            : 0.0;
    for (int i = 0; i < 2; i++) {
      c.save();
      final recoil = hit ? sin(pi * d.rest / (d.combo > 0 ? .48 : .65)) : 0.0;
      c.translate(
        i == 0
            ? 101 - (d.combo == 0 ? 18 * recoil : 0)
            : 298 - 30 * lunge + (d.combo > 0 ? 24 * recoil : 0),
        439,
      );
      if (i == 1) c.scale(-1, 1);
      final cloth =
          i == 0
              ? const Color(0xff285c60)
              : const [
                red,
                Color(0xff922435),
                Color(0xffc9e8ec),
                Color(0xff8761ab),
                Color(0xffe785a5),
                gold,
              ][d.stage];
      line(-8, -30, -28, 0, 10, ink);
      line(0, -29, 18, 0, 10, ink);
      c.translate(0, 2 * sin(t * 3 + i));
      poly([
        -13,
        -69,
        -40,
        -76,
        -78,
        -64 + 6 * sin(t * 4),
        -38,
        -68,
        -8,
        -60,
      ], cloth);
      poly([-13, -68, 7, -69, 18, -39, 34, -15, -48, -12, -25, -40], ink);
      poly([-12, -66, 2, -48, -31, -18, -19, -45], cloth);
      c.drawCircle(const Offset(-2, -78), 12, p..color = ink);
      line(4, -78, 10, -78, 2, paper);
      poly([-31, -79, -6, -98, 27, -81], ink);
      line(-27, -79, 27, -81, 1, gold);
      line(-14, -56, 23, -48, 12, ink);
      c.translate(23, -48);
      c.rotate(
        i == 0 ? (hit && d.combo > 0 ? -.95 : -.32) : (-1.38 + lunge * 1.16),
      );
      line(-10, 0, 10, 0, 5, ink);
      line(6, -7, 6, 7, 3, gold);
      poly([8, -3, 87, -3, 98, 0, 8, 2], i == 0 ? paper : gold);
      c.restore();
    }
    if (active) {
      const center = Offset(195, 264);
      void ring(double radius, Color color, double width) => c.drawCircle(
        center,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..color = color,
      );
      if (!hit) {
        ring(36, gold, 3);
        ring(
          36 + 76 * max(0, d.left - d.window) / (d.span - d.window),
          d.ready ? gold : paper,
          d.ready ? 8 : 2,
        );
        if (d.ready) line(195, 251, 195, 270, 5, ink);
      } else {
        final color = d.combo > 0 ? gold : red;
        for (int i = 0; i < 18; i++) {
          final a = i * 2.4, r = 18 + (1 - d.rest) * ((i * 37) % 82);
          line(
            195 + cos(a) * 12,
            367 + sin(a) * 12,
            195 + r * cos(a),
            367 + r * sin(a),
            3,
            color,
          );
        }
        ring(36 + 80 * (.65 - d.rest), color, 2);
      }
    }
  }
}
