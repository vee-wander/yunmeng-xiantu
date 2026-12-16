/// 标题屏 / 建角屏
library;

import 'package:flutter/material.dart';
import '../data/game_data.dart';
import '../state/game_state.dart';
import 'world_screen.dart';

class TitleScreen extends StatefulWidget {
  const TitleScreen({super.key});
  @override
  State<TitleScreen> createState() => _TitleScreenState();
}

class _TitleScreenState extends State<TitleScreen> with SingleTickerProviderStateMixin {
  GameState? _loaded;
  late final AnimationController _bg;

  @override
  void initState() {
    super.initState();
    _bg = AnimationController(vsync: this, duration: const Duration(days: 1))..forward();
    GameState.load().then((g) {
      if (mounted) setState(() => _loaded = g);
    });
  }

  @override
  void dispose() {
    _bg.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0E1220),
      body: AnimatedBuilder(
        animation: _bg,
        builder: (_, __) => CustomPaint(
          painter: _TitleBgPainter(_bg.value * 1000),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('⛰️', style: TextStyle(fontSize: 72)),
                const SizedBox(height: 6),
                const Text('云 梦 仙 途',
                    style: TextStyle(
                        color: Color(0xFFF5EDDC), fontSize: 42, letterSpacing: 10, fontWeight: FontWeight.w300)),
                const SizedBox(height: 2),
                const Text('回 合 修 仙 · 除 妖 证 道',
                    style: TextStyle(color: Color(0xFFD8B25A), fontSize: 13, letterSpacing: 6)),
                const SizedBox(height: 44),
                SizedBox(
                  width: 240,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_loaded != null)
                        FilledButton(
                          style: FilledButton.styleFrom(backgroundColor: const Color(0xFFB33A2B)),
                          onPressed: () => _enterWorld(_loaded!),
                          child: const Text('▶ 继续游戏'),
                        ),
                      const SizedBox(height: 10),
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Color(0xFF39415C)), foregroundColor: const Color(0xFFE8E0CC)),
                        onPressed: () => Navigator.of(context)
                            .push(MaterialPageRoute(builder: (_) => const CreateScreen())),
                        child: const Text('✨ 新的开始'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 30),
                const Text('v1.0 · 单机离线 · 无内购无广告',
                    style: TextStyle(color: Color(0xFF6A7189), fontSize: 11)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _enterWorld(GameState g) {
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => WorldScreen(g: g)));
  }
}

class _TitleBgPainter extends CustomPainter {
  final double t;
  const _TitleBgPainter(this.t);
  @override
  void paint(Canvas c, Size size) {
    final rect = Offset.zero & size;
    c.drawRect(rect, Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter, end: Alignment.bottomCenter,
        colors: [Color(0xFF182238), Color(0xFF0E1220)],
      ).createShader(rect));
    // 星
    final rnd = _DeterministicRandom(42);
    for (var i = 0; i < 40; i++) {
      final x = rnd.nextDouble() * size.width;
      final y = rnd.nextDouble() * size.height * .6;
      final tw = .5 + .5 * (1 + (t * .002 + i)).abs().toDouble();
      c.drawCircle(Offset(x, y), 1.2, Paint()..color = Color.fromRGBO(232, 224, 204, .3 * tw.clamp(0.0, 1.0)));
    }
    // 远山
    final path = Path()..moveTo(0, size.height * .72);
    for (var x = 0.0; x < size.width;) {
      final w = 60 + (x * 7 % 90);
      path.quadraticBezierTo(x + w / 2, size.height * .72 - (w * .45), x + w, size.height * .72);
      x += w;
    }
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();
    c.drawPath(path, Paint()..color = const Color(0xFF16203A));
    // 月
    c.drawCircle(Offset(size.width * .8, size.height * .16), 26, Paint()..color = const Color(0xFFF2E8C0).withValues(alpha: .12));
    c.drawCircle(Offset(size.width * .8, size.height * .16), 15, Paint()..color = const Color(0xFFF2E8C0).withValues(alpha: .9));
  }

  @override
  bool shouldRepaint(covariant _TitleBgPainter old) => true;
}

class _DeterministicRandom {
  double _seed;
  _DeterministicRandom(this._seed);
  double nextDouble() {
    _seed = (_seed * 9301 + 49297) % 233280;
    return _seed / 233280;
  }
}

// ---------------- 建角 ----------------
class CreateScreen extends StatefulWidget {
  const CreateScreen({super.key});
  @override
  State<CreateScreen> createState() => _CreateScreenState();
}

class _CreateScreenState extends State<CreateScreen> {
  RaceKind _race = RaceKind.ren;
  final _nameCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  void _start() {
    final name = _nameCtrl.text.trim().isEmpty ? kDefaultNames[_race.name]! : _nameCtrl.text.trim();
    final g = GameState();
    g.newGame(_race, name);
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => WorldScreen(g: g)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0E1220),
      appBar: AppBar(
        backgroundColor: const Color(0xFF141824),
        title: const Text('— 投身何族 —', style: TextStyle(color: Color(0xFFE8E0CC), fontSize: 17)),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final r in RaceKind.values)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _RaceCard(
                  def: kRaces[r]!,
                  selected: _race == r,
                  onTap: () => setState(() => _race = r),
                ),
              ),
            const SizedBox(height: 6),
            TextField(
              controller: _nameCtrl,
              maxLength: 8,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFFF5EDDC)),
              decoration: InputDecoration(
                hintText: '为你的角色取个名字（默认：${kDefaultNames[_race.name]!}）',
                hintStyle: const TextStyle(color: Color(0xFF6A7189), fontSize: 13),
                filled: true,
                fillColor: const Color(0xFF141824),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFF39415C)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFF39415C)),
                ),
                counterStyle: const TextStyle(color: Color(0xFF6A7189)),
              ),
            ),
            const SizedBox(height: 14),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFFB33A2B), minimumSize: const Size.fromHeight(48)),
              onPressed: _start,
              child: const Text('踏入仙途 ▶'),
            ),
          ],
        ),
      ),
    );
  }
}

class _RaceCard extends StatelessWidget {
  final RaceDef def;
  final bool selected;
  final VoidCallback onTap;
  const _RaceCard({required this.def, required this.selected, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF26304A) : const Color(0xFF181D2E),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? const Color(0xFFD8B25A) : const Color(0xFF39415C)),
        ),
        child: Row(
          children: [
            _raceIcon(def.kind),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(def.name, style: const TextStyle(color: Color(0xFFF5EDDC), fontSize: 15, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 2),
                  Text(def.desc, style: const TextStyle(color: Color(0xFF9A8F78), fontSize: 12)),
                  const SizedBox(height: 2),
                  Text('气血 ${def.hp} · 物攻 ${def.patk} · 法攻 ${def.matk} · 速度 ${def.spd}',
                      style: const TextStyle(color: Color(0xFF6A7189), fontSize: 11)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _raceIcon(RaceKind k) {
    final icon = switch (k) {
      RaceKind.ren => '🗡️',
      RaceKind.xian => '🌀',
      RaceKind.mo => '🔥',
    };
    return Container(
      width: 52, height: 52,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: const Color(0xFF141824), borderRadius: BorderRadius.circular(10)),
      child: Text(icon, style: const TextStyle(fontSize: 28)),
    );
  }
}
