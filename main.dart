import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

void main() => runApp(const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Directionality(textDirection: TextDirection.rtl, child: Game()),
    ));

class Level {
  final String name, obstacle, fail;
  final double speed;
  const Level(this.name, this.obstacle, this.fail, this.speed);
}

const levels = [
  Level('الحارة', '🐕', 'كلب الجيران لحق مبشر!', 260),
  Level('البيت', '👵', 'أمه سألته: وين رايح؟ 😅', 300),
  Level('الشارع', '🚕', 'التاكسي تعطّل في نص الطريق!', 340),
  Level('بيت عادل', '🌵', 'نسي المفتاح وطاح على الصبار!', 380),
];

class Obstacle {
  double x;
  Obstacle(this.x);
}

class Game extends StatefulWidget {
  const Game({super.key});
  @override
  State<Game> createState() => _GameState();
}

class _GameState extends State<Game> with SingleTickerProviderStateMixin {
  late final Ticker ticker;
  final rnd = Random();
  Duration last = Duration.zero;
  Size size = Size.zero;

  static const goal = 3000.0;
  static const px = 60.0, pSize = 48.0, oSize = 40.0;

  int level = 0;
  double y = 0, vy = 0, dist = 0, spawn = 1.5;
  List<Obstacle> obs = [];
  String state = 'intro'; // intro, playing, failed, won

  @override
  void initState() {
    super.initState();
    ticker = createTicker(tick)..start();
  }

  @override
  void dispose() {
    ticker.dispose();
    super.dispose();
  }

  void reset() {
    y = 0;
    vy = 0;
    dist = 0;
    spawn = 1.5;
    obs = [];
    state = 'playing';
  }

  void tick(Duration now) {
    final dt = min((now - last).inMicroseconds / 1e6, 0.05);
    last = now;
    if (state != 'playing' || size == Size.zero) return;
    final lv = levels[level];

    vy += 1800 * dt;
    y += vy * dt;
    if (y >= 0) {
      y = 0;
      vy = 0;
    }

    dist += lv.speed * dt;
    spawn -= dt;
    if (spawn <= 0) {
      obs.add(Obstacle(size.width));
      spawn = 1.2 + rnd.nextDouble();
    }
    for (final o in obs) {
      o.x -= lv.speed * dt;
    }
    obs.removeWhere((o) => o.x < -oSize);

    // collision (y is negative when jumping)
    for (final o in obs) {
      final hitX = o.x < px + pSize - 10 && o.x + oSize - 10 > px;
      final hitY = y > -oSize + 8;
      if (hitX && hitY) {
        state = 'failed';
      }
    }

    if (dist >= goal && state == 'playing') {
      if (level == levels.length - 1) {
        state = 'won';
      } else {
        level++;
        reset();
      }
    }
    setState(() {});
  }

  void jump() {
    if (state == 'playing' && y == 0) vy = -720;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF87CEEB),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: jump,
        child: LayoutBuilder(builder: (ctx, c) {
          size = Size(c.maxWidth, c.maxHeight);
          final ground = c.maxHeight * 0.72;
