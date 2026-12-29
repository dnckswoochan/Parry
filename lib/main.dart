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
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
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
    if (state != AppLifecycleState.resumed && mode == 'fight') pause();
  }

  @override
  void dispose() {
    ticker.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void start() {
    release();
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
  int? pointer;
  Offset stick = Offset.zero;
  void release() {
    pointer = null;
    d.axis = 0;
    stick = Offset.zero;
  }

  void pause() => setState(() {
    release();
    mode = 'pause';
  });
  void move(PointerEvent e) {
    if (e.pointer != pointer) return;
    final v = e.localPosition - const Offset(76, 76);
    stick = v.distance > 45 ? v / v.distance * 45 : v;
    d.axis = stick.dx.abs() < 6 ? 0 : stick.dx / 45;
  }

  Widget control(
    String title,
    double radius,
    Color color,
    VoidCallback action,
  ) => Listener(
    onPointerDown: (_) => setState(action),
    child: Container(
      width: radius * 2,
      height: radius * 2,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        border: Border.all(color: paper, width: 2),
      ),
      child: label(title, 18, color == gold ? ink : paper),
    ),
  );
  @override
  Widget build(BuildContext context) {
    final fight = mode == 'fight';
    return Scaffold(
      backgroundColor: ink,
      body: SafeArea(
        child: Center(
          child: FittedBox(
            child: SizedBox(
              width: 800,
              height: 400,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(painter: Valley(time, d, fight)),
                  ),
                  if (fight) ...[
                    Positioned(
                      left: 25,
                      top: 14,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          label('◆' * d.hp, 20, gold),
                          label('금강 $body   명경 $focus   ·   ${d.combo} 연속', 13),
                        ],
                      ),
                    ),
                    Positioned(
                      top: 18,
                      left: 210,
                      right: 210,
                      child: label(
                        '제 ${stage + 1} 관  ／  ${foes[stage]}     ·     남은 적 ${d.enemies.length}',
                        16,
                      ),
                    ),
                    Positioned(
                      top: 8,
                      right: 15,
                      child: IconButton(
                        onPressed: pause,
                        icon: const Icon(Icons.pause, color: paper),
                      ),
                    ),
                    if (d.flash > 0)
                      Positioned(
                        top: 62,
                        left: 0,
                        right: 0,
                        child: label(d.result, 23, d.combo > 0 ? gold : paper),
                      ),
                    Positioned(
                      left: 15,
                      bottom: 0,
                      child: Listener(
                        behavior: HitTestBehavior.opaque,
                        onPointerDown: (e) {
                          pointer ??= e.pointer;
                          move(e);
                        },
                        onPointerMove: move,
                        onPointerCancel: (e) {
                          if (pointer == e.pointer) release();
                        },
                        onPointerUp: (e) {
                          if (pointer == e.pointer) release();
                        },
                        child: SizedBox(
                          key: const Key('stick'),
                          width: 152,
                          height: 152,
                          child: Center(
                            child: Container(
                              width: 116,
                              height: 116,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.black38,
                                border: Border.all(color: Colors.white54),
                              ),
                              alignment: Alignment.center,
                              child: Transform.translate(
                                offset: stick,
                                child: const CircleAvatar(
                                  radius: 24,
                                  backgroundColor: paper,
                                  child: Icon(Icons.swap_horiz, color: ink),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 143,
                      bottom: 22,
                      child: control('점프', 35, ink, d.jump),
                    ),
                    Positioned(
                      right: 23,
                      bottom: 35,
                      child: control(
                        '패링',
                        49,
                        d.ready
                            ? gold
                            : d.lock > 0
                            ? Colors.black54
                            : red,
                        () {
                          if (d.ready) HapticFeedback.lightImpact();
                          d.parry();
                        },
                      ),
                    ),
                  ] else ...[
                    const Positioned.fill(
                      child: ColoredBox(color: Color(0x88071318)),
                    ),
                    Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (mode == 'home') ...[
                            label('무  검  강  호', 16, gold),
                            label('Parry!', 60),
                            label(
                              '왼쪽 스틱으로 이동  ·  점프 두 번으로 공중 도약\n붉은 범위를 벗어나거나 금빛 섬광에 맞춰 패링하세요.',
                              16,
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
                            label('천마의 검이 부러졌다.', 16),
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
                        ],
                      ),
                    ),
                  ],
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

    final cam = d.camera;
    c.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            ink,
            const Color(0xff446773),
            [
              paper,
              const Color(0xffffad82),
              Colors.white,
              const Color(0xff97a2b6),
              const Color(0xffebbcd0),
              gold,
            ][d.stage],
          ],
          stops: const [0, .28, .67],
        ).createShader(Offset.zero & size),
    );
    c.drawCircle(Offset(623 - cam * .07, 121), 49, p..color = paper);
    for (int n = 0; n < 3; n++) {
      final path = Path()..moveTo(0, 300);
      for (int j = 0; j <= 802; j += 2) {
        final a = j + cam * (.12 + n * .15);
        path.lineTo(
          j.toDouble(),
          159 +
              39 * n +
              30 * sin(a * .021 + n) +
              9 * sin(a * .088) +
              3 * sin(a * .57),
        );
      }
      c.drawPath(
        path
          ..lineTo(802, 300)
          ..close(),
        p
          ..color =
              [
                const Color(0x55647c78),
                const Color(0x88516a68),
                const Color(0xff375459),
              ][n],
      );
    }
    for (int i = 0; i < 17; i++) {
      final x = i * 107.0 - cam * .76;
      line(x, 280, x, 240, 7, ink);
      line(x, 240, x + 107, 240, 4, ink);
      if (i % 4 == 1) {
        line(x, 265, x, 109, 9, ink);
        line(x - 31, 112, x + 42, 112, 7, ink);
        line(x + 27, 112, x + 27, 134, 2, ink);
        c.drawOval(
          Rect.fromCenter(center: Offset(x + 27, 145), width: 21, height: 29),
          p..color = red,
        );
        line(x + 27, 158, x + 27, 174, 3, gold);
      }
    }
    c.drawRect(const Rect.fromLTWH(0, 280, 800, 120), p..color = ink);
    line(0, 280, 800, 280, 2, paper);
    for (int i = 0; i < 48; i++) {
      final x = i * 41 - cam;
      line(x, 282, x - 7, 298, 2, Colors.white24);
      final a = (i * 97 + t * 42) % 820 - 10, b = 70 + (i * 63 + t * 22) % 215;
      line(a, b, a + 6, b + 3 * sin(t + i), 2, red);
    }
    for (int i = d.enemies.length; i >= 0; i--) {
      final e = i == 0 ? null : d.enemies[i - 1];
      final x = (e?.x ?? d.x) - cam;
      final dir = e?.dir ?? d.face;
      final hit = e != null && e.recover > .48;
      final lunge =
          hit
              ? 1.0
              : e != null && e.wind > 0
              ? 0.0
              : .48;
      if (e != null) {
        final col = d.open(e) ? gold : red;
        line(x - 15, 198, x + 15, 198, 4, ink);
        line(x - 15, 198, x - 15 + min(30.0, e.hp * 5.0), 198, 3, col);
        if (e.wind > 0) {
          line(x, 274, x + dir * e.reach, 274, 10, col);
          c.drawCircle(Offset(x, 178), d.open(e) ? 12 : 7, p..color = col);
          line(x, 172, x, 180, 2, ink);
        }
      }
      c.save();
      c.translate(x, 280 - (i == 0 ? d.y : 0));
      final scale = e?.boss == true ? 0.81 : .68;
      c.scale(dir * scale, scale);
      final stride =
          (e == null
              ? d.axis.abs()
              : e.wind > 0 || e.recover > 0
              ? 0.0
              : 1.0) *
          sin(t * 17) *
          22;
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
      line(-8, -30, -18 + stride, 0, 10, ink);
      line(0, -29, 18 - stride, 0, 10, ink);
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
      c.rotate(i == 0 ? (d.rest > 0 ? -.95 : -.32) : (-1.38 + lunge * 1.16));
      line(-10, 0, 10, 0, 5, ink);
      line(6, -7, 6, 7, 3, gold);
      poly(
        [8, -3, 87, -3, 98, 0, 8, 2],
        i == 0
            ? paper
            : d.open(e!)
            ? gold
            : ink,
      );
      c.restore();
    }
    if (d.rest > 0 && d.combo > 0) {
      for (int j = 0; j < 19; j++) {
        final a = j * 2.4, r = 15 + (1 - d.rest * 3) * ((j * 37) % 105);
        final x = d.x - cam + 39 * d.face, y = 244 - d.y;
        line(x, y, x + r * cos(a), y + r * sin(a), 2, gold);
      }
    }
  }
}
