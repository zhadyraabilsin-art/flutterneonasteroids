import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const NeonAsteroidsApp());
}

class NeonAsteroidsApp extends StatelessWidget {
  const NeonAsteroidsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Neon Asteroids Shooter',
      theme: ThemeData.dark(useMaterial3: true),
      home: const AsteroidsScreen(),
    );
  }
}

class _Bullet {
  double x;
  double y;
  _Bullet(this.x, this.y);
}

class _Asteroid {
  double x;
  double y;
  double radius;
  double speedY;
  double rotation;
  double rotSpeed;
  int hp;
  final int maxHp;

  _Asteroid({
    required this.x,
    required this.y,
    required this.radius,
    required this.speedY,
    required this.rotation,
    required this.rotSpeed,
    required this.hp,
  }) : maxHp = hp;
}

class AsteroidsScreen extends StatefulWidget {
  const AsteroidsScreen({super.key});

  @override
  State<AsteroidsScreen> createState() => _AsteroidsScreenState();
}

class _AsteroidsScreenState extends State<AsteroidsScreen> {
  double _shipX = 0.5;
  final double _shipY = 0.88;

  final List<_Bullet> _bullets = [];
  final List<_Asteroid> _asteroids = [];
  int _tickCount = 0;
  int _score = 0;
  int _bestScore = 0;
  int _lives = 3;
  bool _isPlaying = false;
  bool _isGameOver = false;
  Timer? _loop;
  final Random _rng = Random();

  @override
  void initState() {
    super.initState();
    _resetGame();
  }

  void _resetGame() {
    _loop?.cancel();
    setState(() {
      _shipX = 0.5;
      _bullets.clear();
      _asteroids.clear();
      _tickCount = 0;
      _score = 0;
      _lives = 3;
      _isPlaying = false;
      _isGameOver = false;
    });
  }

  void _startGame() {
    if (_isGameOver) {
      _resetGame();
    }
    if (_isPlaying) return;

    setState(() => _isPlaying = true);
    _loop = Timer.periodic(const Duration(milliseconds: 16), (_) {
      if (!mounted || !_isPlaying) return;
      _updateFrame();
    });
  }

  void _updateFrame() {
    _tickCount++;

    // Auto-fire laser every 11 ticks
    if (_tickCount % 11 == 0) {
      _bullets.add(_Bullet(_shipX, _shipY - 0.04));
    }

    // Spawn new asteroid periodically
    final spawnRate = max(22, 48 - (_score ~/ 150));
    if (_tickCount % spawnRate == 0) {
      final isBig = _rng.nextDouble() < 0.35;
      final radius = isBig ? 0.055 : 0.034;
      final hp = isBig ? 3 : 1;
      _asteroids.add(
        _Asteroid(
          x: 0.08 + _rng.nextDouble() * 0.84,
          y: -0.06,
          radius: radius,
          speedY: (isBig ? 0.0042 : 0.0068) + min(0.004, _score * 0.000003),
          rotation: _rng.nextDouble() * pi * 2,
          rotSpeed: (_rng.nextDouble() - 0.5) * 0.06,
          hp: hp,
        ),
      );
    }

    // Move bullets
    for (int i = _bullets.length - 1; i >= 0; i--) {
      _bullets[i].y -= 0.022;
      if (_bullets[i].y < -0.05) {
        _bullets.removeAt(i);
      }
    }

    // Move asteroids & check collisions
    for (int i = _asteroids.length - 1; i >= 0; i--) {
      final a = _asteroids[i];
      a.y += a.speedY;
      a.rotation += a.rotSpeed;

      // Bullet hit check
      bool destroyed = false;
      for (int b = _bullets.length - 1; b >= 0; b--) {
        final bullet = _bullets[b];
        final dx = bullet.x - a.x;
        final dy = bullet.y - a.y;
        if (dx * dx + dy * dy <= (a.radius + 0.015) * (a.radius + 0.015)) {
          _bullets.removeAt(b);
          a.hp -= 1;
          if (a.hp <= 0) {
            HapticFeedback.lightImpact();
            _score += a.maxHp * 25;
            if (_score > _bestScore) _bestScore = _score;
            _asteroids.removeAt(i);
            destroyed = true;
          } else {
            HapticFeedback.selectionClick();
          }
          break;
        }
      }
      if (destroyed) continue;

      // Ship collision or bottom pass
      final sdx = _shipX - a.x;
      final sdy = _shipY - a.y;
      final hitShip =
          sdx * sdx + sdy * sdy <= (a.radius + 0.028) * (a.radius + 0.028);

      if (hitShip || a.y - a.radius > 1.02) {
        HapticFeedback.heavyImpact();
        _asteroids.removeAt(i);
        _lives -= 1;
        if (_lives <= 0) {
          _loop?.cancel();
          setState(() {
            _isPlaying = false;
            _isGameOver = true;
          });
          return;
        }
      }
    }

    setState(() {});
  }

  @override
  void dispose() {
    _loop?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF060913),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text(
          'Neon Asteroids Shooter',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        centerTitle: true,
        actions: [
          IconButton(onPressed: _resetGame, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _hudPill('SCORE: $_score', const Color(0xFF38BDF8)),
                Row(
                  children: List.generate(3, (i) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Icon(
                        i < _lives ? Icons.shield : Icons.shield_outlined,
                        color: const Color(0xFF10B981),
                        size: 20,
                      ),
                    );
                  }),
                ),
                _hudPill('BEST: $_bestScore', const Color(0xFFFACC15)),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return GestureDetector(
                    onTap: _startGame,
                    onHorizontalDragUpdate: (d) {
                      if (!_isPlaying) _startGame();
                      setState(() {
                        _shipX = (_shipX + d.delta.dx / constraints.maxWidth)
                            .clamp(0.06, 0.94);
                      });
                    },
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: const Color(0xFF0B1120),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: Colors.white12, width: 1.5),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(22),
                        child: Stack(
                          children: [
                            CustomPaint(
                              painter: _SpaceShooterPainter(
                                shipX: _shipX,
                                shipY: _shipY,
                                bullets: _bullets,
                                asteroids: _asteroids,
                              ),
                              size: Size.infinite,
                            ),
                            if (!_isPlaying)
                              Center(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 22,
                                    vertical: 14,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.78),
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(color: Colors.white24),
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        _isGameOver
                                            ? 'SHIP DESTROYED! SCORE: $_score'
                                            : 'TAP OR DRAG TO LAUNCH',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w900,
                                          fontSize: 15,
                                          letterSpacing: 1.0,
                                          color: _isGameOver
                                              ? const Color(0xFFF43F5E)
                                              : const Color(0xFF38BDF8),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      const Text(
                                        'Drag left & right to steer • Auto-laser active',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.white70,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _hudPill(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontWeight: FontWeight.w900,
          fontSize: 13,
          color: color,
        ),
      ),
    );
  }
}

class _SpaceShooterPainter extends CustomPainter {
  final double shipX;
  final double shipY;
  final List<_Bullet> bullets;
  final List<_Asteroid> asteroids;

  _SpaceShooterPainter({
    required this.shipX,
    required this.shipY,
    required this.bullets,
    required this.asteroids,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Background stars
    final rng = Random(19);
    final starPaint = Paint()..color = Colors.white.withValues(alpha: 0.35);
    for (int i = 0; i < 45; i++) {
      canvas.drawCircle(
        Offset(rng.nextDouble() * size.width, rng.nextDouble() * size.height),
        rng.nextDouble() * 1.4 + 0.4,
        starPaint,
      );
    }

    // Draw laser bullets
    final bulletPaint = Paint()..color = const Color(0xFF38BDF8);
    for (final b in bullets) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(b.x * size.width, b.y * size.height),
            width: 4,
            height: 14,
          ),
          const Radius.circular(2),
        ),
        bulletPaint,
      );
    }

    // Draw polygon asteroids
    for (final a in asteroids) {
      final cx = a.x * size.width;
      final cy = a.y * size.height;
      final r = a.radius * size.width;
      final color = a.maxHp > 1
          ? (a.hp == 3
                ? const Color(0xFFF43F5E)
                : a.hp == 2
                ? const Color(0xFFF97316)
                : const Color(0xFFFACC15))
          : const Color(0xFFA855F7);

      final path = Path();
      const sides = 7;
      for (int s = 0; s < sides; s++) {
        final angle = a.rotation + (s * 2 * pi / sides);
        final jitter = (s % 2 == 0) ? 1.0 : 0.82;
        final px = cx + cos(angle) * r * jitter;
        final py = cy + sin(angle) * r * jitter;
        if (s == 0) {
          path.moveTo(px, py);
        } else {
          path.lineTo(px, py);
        }
      }
      path.close();

      canvas.drawPath(path, Paint()..color = color.withValues(alpha: 0.22));
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
    }

    // Draw player starfighter
    final sx = shipX * size.width;
    final sy = shipY * size.height;
    final shipPath = Path()
      ..moveTo(sx, sy - 18)
      ..lineTo(sx + 15, sy + 14)
      ..lineTo(sx, sy + 7)
      ..lineTo(sx - 15, sy + 14)
      ..close();

    canvas.drawPath(shipPath, Paint()..color = const Color(0xFF10B981));
    canvas.drawCircle(Offset(sx, sy - 2), 3.5, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _SpaceShooterPainter oldDelegate) => true;
}
