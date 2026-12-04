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
          final lv = levels[level];
          return Stack(children: [
            Positioned(
                left: 0,
                right: 0,
                top: ground,
                bottom: 0,
                child: Container(color: const Color(0xFF7CB342))),
            Positioned(
              top: 50,
              left: 20,
              right: 20,
              child: Column(children: [
                Text('المرحلة ${level + 1}: ${lv.name}',
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                    value: (dist / goal).clamp(0.0, 1.0).toDouble(),
                    minHeight: 10),
                const SizedBox(height: 4),
                const Text('اضغط على الشاشة للقفز'),
              ]),
            ),
            Positioned(
                left: px,
                top: ground - pSize + y,
                child: const Text('🏃', style: TextStyle(fontSize: pSize))),
            for (final o in obs)
              Positioned(
                  left: o.x,
                  top: ground - oSize,
                  child: Text(lv.obstacle,
                      style: const TextStyle(fontSize: oSize))),
            if (state != 'playing') overlay(),
          ]);
        }),
      ),
    );
  }

  Widget overlay() {
    if (state == 'intro') {
      return Container(
        color: Colors.black54,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('🏃', style: TextStyle(fontSize: 80)),
          const SizedBox(height: 12),
          const Text(
            'مرحباً أنا مبشر!\nساعدني عشان أصل لحبيبي عادل\nوأقضي معه ليلة 🌙',
            textAlign: TextAlign.center,
            style: TextStyle(
                color: Colors.white,
                fontSize: 26,
                fontWeight: FontWeight.bold,
                height: 1.5),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () => setState(() => reset()),
            child: const Text('يلا نبدأ!'),
          ),
        ]),
      );
    }
    final won = state == 'won';
    return Container(
      color: Colors.black54,
      alignment: Alignment.center,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(won ? '🎉 وصل مبشر إلى عادل!' : levels[level].fail,
            textAlign: TextAlign.center,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 26,
                fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        ElevatedButton(
          onPressed: () => setState(() {
            if (won) level = 0;
            reset();
          }),
          child: Text(won ? 'العب من جديد' : 'حاول مرة ثانية'),
        ),
      ]),
    );
  }
}
