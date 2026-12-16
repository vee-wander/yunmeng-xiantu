/// 世界场景：点击移动、NPC 交互、采集、遇敌、出口切换
library;

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/game_data.dart';
import '../state/game_state.dart';
import '../render/actors.dart';
import '../render/scenes.dart';
import 'panels.dart';
import 'battle_screen.dart';

class NpcDef {
  final String id, label, kind;
  final Offset pos; // 虚拟坐标
  const NpcDef(this.id, this.label, this.kind, this.pos);
}

const Map<SceneId, List<NpcDef>> kNpcs = {
  SceneId.village: [
    NpcDef('chief', '村长 · 陈伯', 'chief', Offset(105, 300)),
    NpcDef('master', '云鹤真人', 'master', Offset(300, 275)),
    NpcDef('aunt', '杂货铺 · 王婆', 'aunt', Offset(70, 430)),
    NpcDef('smith', '铁匠铺 · 老周', 'smith', Offset(250, 430)),
    NpcDef('waiter', '客栈 · 休息', 'waiter', Offset(335, 360)),
    NpcDef('exit_shandao', '云梦山道 →', 'waiter', Offset(200, 110)),
  ],
  SceneId.shandao: [
    NpcDef('gather', '采集药草', 'aunt', Offset(90, 560)),
    NpcDef('exit_village', '← 回清溪村', 'waiter', Offset(180, 620)),
    NpcDef('exit_yougu', '落霞幽谷 →', 'waiter', Offset(305, 90)),
  ],
  SceneId.yougu: [
    NpcDef('gather', '采集药草', 'aunt', Offset(320, 560)),
    NpcDef('exit_shandao', '← 回云梦山道', 'waiter', Offset(200, 620)),
    NpcDef('exit_dong', '黑风洞 →', 'waiter', Offset(205, 95)),
  ],
  SceneId.dong: [
    NpcDef('boss', '深入洞底 · 妖王', 'master', Offset(200, 150)),
    NpcDef('exit_yougu', '← 回落霞幽谷', 'waiter', Offset(200, 620)),
  ],
};

class WorldScreen extends StatefulWidget {
  final GameState g;
  const WorldScreen({super.key, required this.g});
  @override
  State<WorldScreen> createState() => _WorldScreenState();
}

class _WorldScreenState extends State<WorldScreen> with SingleTickerProviderStateMixin {
  Offset _player = const Offset(200, 500);
  Offset _target = const Offset(200, 500);
  double _walked = 0; // 本段移动距离（遇敌计数）
  double _nextEncounter = 300;
  double _phase = 0;
  double _elapsed = 0;
  late final AnimationController _ticker;

  GameState get g => widget.g;

  @override
  void initState() {
    super.initState();
    _ticker = AnimationController(vsync: this, duration: const Duration(days: 1))..addListener(_tick);
    _ticker.forward();
    switch (g.scene) {
      case SceneId.village: _player = const Offset(200, 500);
      case SceneId.shandao: _player = const Offset(200, 560);
      case SceneId.yougu: _player = const Offset(200, 560);
      case SceneId.dong: _player = const Offset(200, 560);
    }
    _target = _player;
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _tick() {
    if (!mounted) return;
    _elapsed += 1 / 60;
    final dt = 1 / 60;
    final d = _target - _player;
    final dist = d.distance;
    if (dist > 2) {
      final step = math.min(dist, 95.0 * dt); // 每秒 95 虚拟单位
      _player += Offset(d.dx / dist, d.dy / dist) * step;
      _walked += step;
      _phase = (_walked / 40) % 1;
      if (g.scene != SceneId.village && _walked >= _nextEncounter) {
        _walked = 0;
        _nextEncounter = 260 + math.Random().nextDouble() * 180;
        _encounter();
        return;
      }
    } else {
      _phase = 0;
    }
    setState(() {});
  }

  void _encounter() {
    _ticker.stop();
    final set = kMobSets[g.scene]!;
    final mobs = set[math.Random().nextInt(set.length)];
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => BattleScreen(g: g, foeIds: mobs, scene: g.scene)))
        .then((_) {
      if (mounted) {
        g.save();
        _target = _player;
        setState(() {});
        _ticker.forward();
      }
    });
  }

  void _bossEncounter() {
    _ticker.stop();
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => BattleScreen(g: g, foeIds: const ['heishan'], scene: g.scene, isBoss: true)))
        .then((_) {
      if (mounted) {
        g.save();
        setState(() {});
        _ticker.forward();
      }
    });
  }

  void _onTapWorld(TapDownDetails d, Size mapSize) {
    final vx = d.localPosition.dx / mapSize.width * kMapW;
    final vy = d.localPosition.dy / mapSize.height * kMapH;
    _target = Offset(vx.clamp(12.0, kMapW - 12), vy.clamp(60.0, kMapH - 24));
    setState(() {});
  }

  NpcDef? _nearby() {
    for (final n in kNpcs[g.scene]!) {
      if (n.id == 'exit_yougu' && !g.q.unlockYougu) continue;
      if (n.id == 'exit_dong' && !g.q.unlockDong) continue;
      if ((n.pos - _player).distance < 62) return n;
    }
    return null;
  }

  Future<void> _interact(NpcDef n) async {
    switch (n.id) {
      case 'chief': await showStoryDialog(context, g, '村长 · 陈伯', _chiefText());
      case 'master': await _talkMaster();
      case 'aunt': await openDrugShop(context, g);
      case 'smith': await openForgeShop(context, g);
      case 'waiter': await _restInn(n);
      case 'gather': await _gather();
      case 'exit_shandao': _go(SceneId.shandao);
      case 'exit_village': _go(SceneId.village);
      case 'exit_yougu': _go(SceneId.yougu);
      case 'exit_dong': _go(SceneId.dong);
      case 'boss': _bossEncounter();
    }
    if (mounted) setState(() {});
  }

  String _chiefText() {
    if (!g.q.bossDead) {
      return '黑山老祖盘踞黑风洞，山下妖物愈发猖獗，村里夜夜不安生……\n后山腰上的云鹤真人道行高深，少侠若要除妖，先去拜会他吧。';
    }
    if (!g.q.presented) {
      g.q.presented = true;
      g.gold += 500;
      g.save();
      return '妖王已诛！清溪村上下，感恩戴德！\n这 500 两酬谢，请务必收下。江湖路远，后会有期。';
    }
    return '多亏少侠，村里又见炊烟如常。';
  }

  Future<void> _talkMaster() async {
    if (!g.q.metMaster) {
      g.q.metMaster = true;
      if (g.pets.isEmpty) {
        g.pets.add(Pet(mid: 'linghu', name: '小灵狐', lv: 1, exp: 0, hp: 55));
        g.activePet = 0;
      }
      g.addItem('fusuo', 2);
      g.save();
      await showStoryDialog(context, g, '云鹤真人',
          '你来了。妖王乱世，苍生涂炭，老道在山间救下的这只小灵狐，便赠你同行。\n另有缚妖索两根——记住：妖物气血将尽时掷出缚妖索，方可将其收服为召唤兽。\n先去云梦山道，替为师除了三只小妖，练练手。');
    } else if (g.q.killXiao < 3) {
      await showStoryDialog(context, g, '云鹤真人', '山道上的小妖还未除尽（已除 ${g.q.killXiao}/3），切莫轻敌。');
    } else if (!g.q.unlockYougu) {
      g.q.unlockYougu = true;
      final wid = g.p!.race == RaceKind.xian ? 'r2' : 'w2';
      g.equip[EquipSlot.weapon] = wid;
      g.addItem('yaoz', 2);
      g.save();
      await showStoryDialog(context, g, '云鹤真人',
          '好俊的身手！这把${kEquips[wid]!.name}你拿去，再带上两瓶好药。\n落霞幽谷妖气更盛，替为师再除五只妖物，便算出师。');
    } else if (g.q.killYou < 5) {
      await showStoryDialog(context, g, '云鹤真人', '幽谷妖物凶悍（已除 ${g.q.killYou}/5），气血法力皆要打理周全。');
    } else if (!g.q.unlockDong) {
      g.q.unlockDong = true;
      g.addItem('yaoz', 3);
      g.addItem('lings', 2);
      g.save();
      await showStoryDialog(context, g, '云鹤真人',
          '你的修为，已足以面对黑山老祖了。这几瓶丹药带上。\n黑风洞就在山道尽头——洞底，便是妖王。');
    } else if (!g.q.bossDead) {
      await showStoryDialog(context, g, '云鹤真人', '妖王气焰滔天，若不敌可先退回洞外休整。切记，稳扎稳打。');
    } else {
      await showStoryDialog(context, g, '云鹤真人', '妖王已诛，天下暂安。\n修仙之路，才刚刚开始。');
    }
  }

  Future<void> _restInn(NpcDef n) async {
    if (g.gold < 20) {
      await showStoryDialog(context, g, '店小二', '客官，住店 20 两，您这钱……不够呀。');
      return;
    }
    g.gold -= 20;
    final s = g.stats();
    g.p!.hp = s.hp;
    g.p!.mp = s.mp;
    final pet = g.activePetObj();
    if (pet != null) pet.hp = GameState.petStats(pet).hp;
    g.save();
    HapticFeedback.lightImpact();
    await showStoryDialog(context, g, '店小二', '一夜好眠，客官精神百倍！');
  }

  Future<void> _gather() async {
    final r = math.Random().nextDouble();
    String msg;
    if (r < .4) {
      g.addItem('yaox');
      msg = '你采得一把药草，得「金创药」×1。';
    } else if (r < .62) {
      g.addItem('lings');
      msg = '你寻得几株灯心草，得「回灵散」×1。';
    } else if (r < .74) {
      g.addItem('fusuo');
      msg = '你在灌木丛中拾得坚韧麻绳，得「缚妖索」×1。';
    } else if (r < .86) {
      final got = 8 + math.Random().nextInt(18);
      g.gold += got;
      msg = '你捡到一只钱袋，得 $got 两银钱。';
    } else {
      msg = '你翻山越岭，却一无所获。';
    }
    g.save();
    await showStoryDialog(context, g, '采集', msg);
  }

  void _go(SceneId to) {
    _ticker.stop();
    g.scene = to;
    g.save();
    switch (to) {
      case SceneId.village: _player = const Offset(200, 560);
      case SceneId.shandao: _player = const Offset(200, 560);
      case SceneId.yougu: _player = const Offset(200, 560);
      case SceneId.dong: _player = const Offset(200, 560);
    }
    _target = _player;
    _walked = 0;
    _nextEncounter = 260 + math.Random().nextDouble() * 180;
    _ticker.forward();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final nearby = _nearby();
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _hud(),
            Container(
              height: 4,
              color: const Color(0xFF1A2033),
              child: LinearProgressIndicator(
                value: g.p!.exp / expNeed(g.p!.lv),
                backgroundColor: Colors.transparent,
                color: const Color(0xFFD8B25A),
                minHeight: 4,
              ),
            ),
            Expanded(
              child: LayoutBuilder(builder: (ctx, cons) {
                final mapSize = cons.biggest;
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (d) => _onTapWorld(d, mapSize),
                  child: ClipRect(
                    child: CustomPaint(
                      size: mapSize,
                      painter: _WorldPainter(g, g.scene, _player, _target, _phase, _elapsed, nearby),
                    ),
                  ),
                );
              }),
            ),
            // 交互条
            Container(
              color: const Color(0xFF141824),
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('📜 ${g.questHint()}',
                      style: const TextStyle(color: Color(0xFF9A8F78), fontSize: 12)),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 44,
                    child: Row(
                      children: [
                        Expanded(
                          child: FilledButton.tonal(
                            onPressed: nearby != null ? () => _interact(nearby) : null,
                            style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFF26304A),
                                foregroundColor: const Color(0xFFE8E0CC)),
                            child: Text(nearby != null ? '▶ ${nearby.label}' : '走到标记处互动',
                                maxLines: 1, overflow: TextOverflow.ellipsis),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 56,
                          child: FilledButton.tonal(
                            onPressed: () => openMenu(context, g, worldTicker: _ticker),
                            style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFF26304A),
                                foregroundColor: const Color(0xFFE8E0CC)),
                            child: const Icon(Icons.menu, size: 22),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _hud() {
    final s = g.stats();
    final sc = kScenes[g.scene]!;
    final raceName = kRaces[g.p!.race]!.name.split(' · ').last;
    return Container(
      color: const Color(0xFF1A2033),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${g.p!.name} · $raceName · Lv.${g.p!.lv}',
                    style: const TextStyle(color: Color(0xFFF5EDDC), fontSize: 14, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    _bar((g.p!.hp / s.hp).clamp(0.0, 1.0), const Color(0xFFB8493A), '血 ${g.p!.hp}/${s.hp}'),
                    const SizedBox(width: 8),
                    _bar((g.p!.mp / s.mp).clamp(0.0, 1.0), const Color(0xFF4F86C0), '法 ${g.p!.mp}/${s.mp}'),
                  ],
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('💰 ${g.gold}', style: const TextStyle(color: Color(0xFFD8B25A), fontSize: 14)),
              const SizedBox(height: 4),
              Text(sc.name, style: const TextStyle(color: Color(0xFF9A8F78), fontSize: 12)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _bar(double v, Color c, String label) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: SizedBox(
              height: 6,
              child: Stack(children: [
                Container(color: Colors.black45),
                FractionallySizedBox(
                    widthFactor: v,
                    child: Container(color: c)),
              ]),
            ),
          ),
          Text(label, style: const TextStyle(color: Color(0xFF9A8F78), fontSize: 10)),
        ],
      ),
    );
  }
}

class _WorldPainter extends CustomPainter {
  final GameState g;
  final SceneId scene;
  final Offset player;
  final Offset target;
  final double phase, elapsed;
  final NpcDef? nearby;
  const _WorldPainter(this.g, this.scene, this.player, this.target, this.phase, this.elapsed, this.nearby);

  @override
  void paint(Canvas c, Size size) {
    final sx = size.width / kMapW;
    final sy = size.height / kMapH;
    // 背景
    c.save();
    c.scale(sx, sy);
    // 用与虚拟坐标一致的缩放画背景（SceneBgPainter 内部再按 size 适配）
    c.restore();
    final bg = SceneBgPainter(scene, elapsed);
    bg.paint(c, size);

    Offset toReal(Offset v) => Offset(v.dx * sx, v.dy * sy);

    // NPC 与出口
    for (final n in kNpcs[scene]!) {
      if (n.id == 'exit_yougu' && !g.q.unlockYougu) continue;
      if (n.id == 'exit_dong' && !g.q.unlockDong) continue;
      final pos = toReal(n.pos);
      drawNpc(c, n.kind, pos, 42);
      // 名牌
      final tp = TextPainter(
          text: TextSpan(text: n.label, style: const TextStyle(color: Color(0xFFE8E0CC), fontSize: 10)),
          textDirection: TextDirection.ltr)
        ..layout();
      final tagR = RRect.fromRectAndRadius(
          Rect.fromCenter(center: pos + Offset(0, -46), width: tp.width + 14, height: 16),
          const Radius.circular(8));
      c.drawRRect(tagR, Paint()..color = const Color(0xCC141824));
      tp.paint(c, pos + Offset(-tp.width / 2, -54));
      // 靠近高亮圈
      if (nearby != null && nearby!.id == n.id) {
        final glow = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0xFFD8B25A);
        c.drawCircle(pos, 26, glow);
      }
    }

    // 出战灵兽跟随
    final pet = g.activePetObj();
    if (pet != null && pet.hp > 0) {
      drawMonster(c, pet.mid, toReal(player) + const Offset(-24, 6), 26);
    }
    // 玩家
    drawHero(c, g.p!.race, toReal(player), 44, phase: phase);
    // 目的地标记
    if ((target - player).distance > 4) {
      final tp = toReal(target);
      c.drawCircle(tp, 3, Paint()..color = const Color(0x88D8B25A));
      c.drawCircle(tp, 6, Paint()..style = PaintingStyle.stroke..strokeWidth = 1..color = const Color(0x66D8B25A));
    }
  }

  @override
  bool shouldRepaint(covariant _WorldPainter old) => true;
}
