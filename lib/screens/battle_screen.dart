/// 战斗界面：事件驱动的演出动画（冲刺、闪白、抖动、伤害飘字、粒子、捕捉）
library;

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/game_data.dart';
import '../state/game_state.dart';
import '../render/actors.dart';
import '../battle/battle_engine.dart';

class BattleScreen extends StatefulWidget {
  final GameState g;
  final List<String> foeIds;
  final SceneId scene;
  final bool isBoss;
  const BattleScreen({super.key, required this.g, required this.foeIds, required this.scene, this.isBoss = false});
  @override
  State<BattleScreen> createState() => _BattleScreenState();
}

class _CmdMode { static const cmd = 0; static const skill = 1; static const item = 2; static const targetFoe = 3; static const targetAlly = 4; static const idle = 5; }

class _FloatNum {
  final Offset pos;
  final String text;
  final Color color;
  final double start;
  _FloatNum(this.pos, this.text, this.color, this.start);
}

class _UnitFx {
  double moveT = 0; // 0..1 冲刺进度
  Offset moveDir = Offset.zero;
  double shakeT = -1; // 抖动起始时间
  double flashT = -1; // 闪白起始
  double deathT = -1; // 死亡淡出起始
  Offset? burst; // 粒子爆心
  double burstT = -1;
  bool sealMark = false;
  double ropeT = -1; // 缚妖索动画
}

class _BattleScreenState extends State<BattleScreen> with SingleTickerProviderStateMixin {
  late final BattleEngine engine;
  late final AnimationController _ticker;
  double _elapsed = 0;
  int _mode = _CmdMode.idle;
  String? _pendingSkill;
  String? _pendingItem;
  final Map<String, _UnitFx> _fx = {};
  final List<_FloatNum> _floats = [];
  final List<String> _log = [];
  bool _busy = false;

  GameState get g => widget.g;

  @override
  void initState() {
    super.initState();
    engine = BattleEngine(g, widget.foeIds, widget.scene);
    _log.addAll(engine.log);
    _ticker = AnimationController(vsync: this, duration: const Duration(days: 1))
      ..addListener(() {
        _elapsed += 1 / 60;
        _floats.removeWhere((f) => _elapsed - f.start > 1.1);
        setState(() {});
      });
    _ticker.forward();
    for (final f in engine.foes) {
      _fx[_key(Side.foe, f.idx)] = _UnitFx();
    }
    for (final m in engine.my) {
      _fx[_key(Side.my, m.idx)] = _UnitFx();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _loop());
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  String _key(Side s, int i) => '${s.name}$i';

  Future<void> _loop() async {
    while (mounted && !engine.ended) {
      final ev = engine.step();
      if (engine.waitingPlayer && ev.isEmpty) {
        _busy = false;
        _setMode(_CmdMode.cmd);
        return;
      }
      if (ev.isEmpty) continue;
      await _play(ev);
    }
  }

  void _setMode(int m) {
    if (!mounted) return;
    setState(() => _mode = m);
  }

  Future<void> _play(List<BEvent> events) async {
    for (final e in events) {
      if (!mounted) return;
      switch (e.kind) {
        case BEventKind.msg:
          _pushLog(e.text ?? '');
          await _wait(500);
        case BEventKind.act:
          await _doAct(e);
        case BEventKind.dmg:
          _doDmg(e);
          await _wait(560);
        case BEventKind.heal:
          _doHeal(e);
          await _wait(500);
        case BEventKind.mp:
          _doHeal(e);
          await _wait(400);
        case BEventKind.seal:
          _fx[_key(e.targetSide!, e.targetIdx)]!.sealMark = true;
          _addFloat(_unitPos(e.targetSide!, e.targetIdx), '封印', const Color(0xFFD8B25A));
          HapticFeedback.lightImpact();
          _pushLog(e.text ?? '');
          await _wait(500);
        case BEventKind.debuff:
          _addFloat(_unitPos(e.targetSide!, e.targetIdx), '攻↓', const Color(0xFFB07AC0));
          _pushLog(e.text ?? '');
          await _wait(500);
        case BEventKind.death:
          _fx[_key(e.targetSide!, e.targetIdx)]!.deathT = _elapsed;
          _pushLog(e.text ?? '');
          await _wait(500);
        case BEventKind.enrage:
          _addFloat(_unitPos(Side.foe, e.targetIdx >= 0 ? e.targetIdx : 0), '妖气暴涨！', const Color(0xFFFF5C4A));
          _pushLog(e.text ?? '');
          await _wait(600);
        case BEventKind.capture:
          final f = _fx[_key(e.targetSide ?? Side.foe, e.targetIdx)]!;
          if (e.value == 1) {
            f.ropeT = _elapsed;
            HapticFeedback.mediumImpact();
            await _wait(800);
          } else {
            _addFloat(_unitPos(e.targetSide ?? Side.foe, e.targetIdx), '挣脱！', const Color(0xFF9A8F78));
            await _wait(600);
          }
          _pushLog(e.text ?? '');
          if (e.extra?['ok'] == true && mounted) {
            await _finishCapture(e.extra!);
          }
        case BEventKind.flee:
          _pushLog(e.text ?? '');
          await _wait(500);
          if (e.value == 1 && mounted) {
            Navigator.of(context).pop('flee');
          }
        case BEventKind.win:
          HapticFeedback.mediumImpact();
          await _wait(300);
          if (mounted) await _showWinPanel(e.extra!);
        case BEventKind.lose:
          await _wait(600);
          if (mounted) {
            engine.applyLose();
            g.save();
            await showDialog(
              context: context,
              barrierDismissible: false,
              builder: (_) => _ResultDialog(
                title: '你被击败了……',
                icon: '💤',
                lines: const ['醒来时你躺在清溪村客栈，', '是村人凑钱把你救了回来。', '（损失 10% 金钱）'],
                g: g,
              ),
            );
            if (mounted) Navigator.of(context).pop('lose');
          }
      }
    }
  }

  Future<void> _doAct(BEvent e) async {
    final f = _fx[_key(e.actorSide!, e.actorIdx)]!;
    final from = _unitPos(e.actorSide!, e.actorIdx);
    final to = _unitPos(e.targetSide!, e.targetIdx);
    f.moveDir = to - from;
    f.moveT = _elapsed;
    HapticFeedback.selectionClick();
    await _wait(260);
  }

  void _doDmg(BEvent e) {
    final f = _fx[_key(e.targetSide!, e.targetIdx)]!;
    f.shakeT = _elapsed;
    f.flashT = _elapsed;
    final isMagic = e.text != null && (e.text!.contains('『'));
    if (isMagic) {
      f.burst = _unitPos(e.targetSide!, e.targetIdx);
      f.burstT = _elapsed;
    }
    _addFloat(_unitPos(e.targetSide!, e.targetIdx) + const Offset(0, -10), '-${e.value}', const Color(0xFFFF6A4A));
    HapticFeedback.lightImpact();
    _pushLog(e.text ?? '');
  }

  void _doHeal(BEvent e) {
    final color = e.kind == BEventKind.heal ? const Color(0xFF7AC07A) : const Color(0xFF6FA8DC);
    _addFloat(_unitPos(e.targetSide!, e.targetIdx), '+${e.value}', color);
    _pushLog(e.text ?? '');
  }

  void _pushLog(String s) {
    if (s.isEmpty) return;
    _log.add(s);
    if (_log.length > 30) _log.removeAt(0);
    setState(() {});
  }

  void _addFloat(Offset pos, String text, Color color) {
    _floats.add(_FloatNum(pos, text, color, _elapsed));
  }

  Future<void> _wait(int ms) => Future.delayed(Duration(milliseconds: ms));

  Offset _unitPos(Side side, int idx) {
    final size = MediaQuery.of(context).size;
    if (side == Side.foe) {
      final n = engine.foes.length;
      final w = size.width;
      final span = math.min(w / (n + 0.4), 130.0);
      final startX = w / 2 - span * (n - 1) / 2;
      return Offset(startX + idx * span, size.height * .30);
    } else {
      return idx == 0 ? Offset(size.width * .38, size.height * .62) : Offset(size.width * .68, size.height * .57);
    }
  }

  Future<void> _finishCapture(Map<String, dynamic> extra) async {
    g.save();
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ResultDialog(
        title: '🪢 收服成功',
        icon: '🦊',
        lines: [
          extra['joined'] == true
              ? '『${extra['name']}』加入了你的队伍！'
              : '兽栏已满（最多 4 只），这只只好放归山林。',
          '经验 +${extra['exp']} · 金钱 +${extra['gold']}',
          if ((extra['ups'] as int) > 0) '潜能 +${(extra['ups'] as int) * 3}'
        ],
        g: g,
      ),
    );
    if (mounted) Navigator.of(context).pop('capture');
  }

  Future<void> _showWinPanel(Map<String, dynamic> extra) async {
    g.save();
    final drops = (extra['drops'] as List).cast<String>();
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ResultDialog(
        title: '🎉 大获全胜',
        icon: '⚔️',
        lines: [
          '经验 +${extra['exp']}${(extra['ups'] as int) > 0 ? '（升${extra['ups']}级 · 潜能+${(extra['ups'] as int) * 3}）' : ''}',
          if ((extra['petUps'] as int) >= 0 && engine.my.any((u) => u.isPet) && g.activePetObj() != null) '灵兽经验 +${((extra['exp'] as int) * .6).round()}',
          '金钱 +${extra['gold']}',
          if (drops.isNotEmpty) '拾获：${drops.join('、')}',
          if (extra['boss'] == true) '妖王已诛，威名远扬！回村向村长复命吧。',
        ],
        g: g,
      ),
    );
    if (mounted) Navigator.of(context).pop('win');
  }

  // ---------------- 玩家操作 ----------------
  void _playerAttack(int foeIdx) {
    if (_busy) return;
    _busy = true;
    final ev = engine.playerAttack(foeIdx);
    _setMode(_CmdMode.idle);
    _play(ev).then((_) async { await _loop(); });
  }

  void _playerSkill(String id, int foeIdx) {
    if (_busy) return;
    _busy = true;
    final ev = engine.playerSkill(id, foeIdx);
    _setMode(_CmdMode.idle);
    _play(ev).then((_) async { await _loop(); });
  }

  void _playerItem(String id, int allyIdx) {
    if (_busy) return;
    _busy = true;
    final ev = engine.playerItem(id, allyIdx);
    _setMode(_CmdMode.idle);
    _play(ev).then((_) async { await _loop(); });
  }

  void _playerCapture(int foeIdx) {
    if (_busy) return;
    _busy = true;
    final ev = engine.playerCapture(foeIdx);
    _setMode(_CmdMode.idle);
    _play(ev).then((_) async { await _loop(); });
  }

  void _playerDefend() {
    if (_busy) return;
    _busy = true;
    final ev = engine.playerDefend();
    _setMode(_CmdMode.idle);
    _play(ev).then((_) async { await _loop(); });
  }

  void _playerFlee() {
    if (_busy) return;
    _busy = true;
    final ev = engine.playerFlee();
    _setMode(_CmdMode.idle);
    _play(ev).then((_) async { await _loop(); });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: const Color(0xFF0E1220),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapUp: _onFieldTap,
                        child: CustomPaint(painter: _BattlePainter(this)),
                      ),
                    ),
                    // 战报
                    Positioned(
                      left: 12, right: 12, top: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(color: const Color(0x88141824), borderRadius: BorderRadius.circular(10)),
                        child: Text(
                          _log.length >= 2 ? '${_log[_log.length - 2]}\n${_log.last}' : (_log.isNotEmpty ? _log.first : ''),
                          style: const TextStyle(color: Color(0xFFB9AE95), fontSize: 12, height: 1.5),
                          maxLines: 2,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              _commandPanel(),
            ],
          ),
        ),
      ),
    );
  }

  void _onFieldTap(TapUpDetails d) {
    if (_mode != _CmdMode.targetFoe) return;
    for (var i = 0; i < engine.foes.length; i++) {
      final f = engine.foes[i];
      if (!f.alive) continue;
      final p = _unitPos(Side.foe, i);
      if ((p - d.localPosition).distance < 56) {
        if (_pendingSkill != null) {
          _playerSkill(_pendingSkill!, i);
        } else if (_pendingItem != null) {
          _playerCapture(i); // item cap
        } else {
          _playerAttack(i);
        }
        return;
      }
    }
  }

  Widget _commandPanel() {
    final theme = const Color(0xFF1A2033);
    Widget wrap(Widget w) => Container(
        color: theme,
        padding: EdgeInsets.only(left: 10, right: 10, top: 8, bottom: 10 + MediaQuery.of(context).padding.bottom),
        child: w);
    switch (_mode) {
      case _CmdMode.cmd:
        final hasRope = g.itemCount('fusuo') > 0;
        return wrap(_grid([
          _cmdBtn('攻击', Icons.flash_on, () => _setMode(_CmdMode.targetFoe)),
          _cmdBtn('法术', Icons.auto_awesome, () => _setMode(_CmdMode.skill)),
          _cmdBtn('行囊', Icons.inventory_2, () => _setMode(_CmdMode.item)),
          _cmdBtn('捕捉${hasRope ? '' : '(无索)'}', Icons.cable, hasRope ? () { _pendingSkill = null; _pendingItem = null; _setMode(_CmdMode.targetFoe); } : null),
          _cmdBtn('防御', Icons.shield, _playerDefend),
          _cmdBtn('逃跑', Icons.directions_run, _playerFlee),
        ]));
      case _CmdMode.skill:
        final skills = kRaces[g.p!.race]!.skills.map((id) => kSkills[id]!).toList();
        return wrap(Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ...skills.map((s) => ListTile(
                  dense: true,
                  title: Text(s.name, style: const TextStyle(color: Color(0xFFF5EDDC), fontSize: 15)),
                  subtitle: Text('${s.mp}法力 · ${s.desc}', style: const TextStyle(color: Color(0xFF9A8F78), fontSize: 11)),
                  trailing: engine.my[0].mp >= s.mp
                      ? FilledButton(
                          style: FilledButton.styleFrom(backgroundColor: const Color(0xFF26304A)),
                          onPressed: () => _onSkillPicked(s),
                          child: const Text('施放'))
                      : const Text('法力不足', style: TextStyle(color: Color(0xFF6A6155), fontSize: 12)),
                )),
            TextButton(onPressed: () => _setMode(_CmdMode.cmd), child: const Text('返回')),
          ],
        ));
      case _CmdMode.item:
        final usable = g.items.entries.where((en) {
          final it = kItems[en.key];
          return it != null && (it.kind == ItemKind.hp || it.kind == ItemKind.mp || it.kind == ItemKind.cap) && en.value > 0;
        }).toList();
        if (usable.isEmpty) {
          return wrap(Column(mainAxisSize: MainAxisSize.min, children: [
            const Padding(padding: EdgeInsets.all(10), child: Text('行囊空空如也', style: TextStyle(color: Color(0xFF9A8F78)))),
            TextButton(onPressed: () => _setMode(_CmdMode.cmd), child: const Text('返回')),
          ]));
        }
        return wrap(SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ...usable.map((en) {
                final it = kItems[en.key]!;
                return ListTile(
                    dense: true,
                    title: Text('${it.name} ×${en.value}', style: const TextStyle(color: Color(0xFFF5EDDC), fontSize: 15)),
                    subtitle: Text(it.desc, style: const TextStyle(color: Color(0xFF9A8F78), fontSize: 11)),
                    trailing: FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: const Color(0xFF26304A)),
                        onPressed: () => _onItemPicked(en.key),
                        child: const Text('使用')));
              }),
              TextButton(onPressed: () => _setMode(_CmdMode.cmd), child: const Text('返回')),
            ],
          ),
        ));
      case _CmdMode.targetFoe:
        return wrap(SizedBox(
          height: 52,
          child: Row(children: [
            Expanded(child: Center(child: Text(_pendingSkill != null ? '选择法术目标…' : '点击妖物下手…',
                style: const TextStyle(color: Color(0xFFD8B25A))))),
            TextButton(onPressed: () { _pendingSkill = null; _pendingItem = null; _setMode(_CmdMode.cmd); }, child: const Text('取消')),
          ]),
        ));
      case _CmdMode.targetAlly:
        return wrap(SizedBox(
          height: 52,
          child: Row(children: [
            Expanded(child: Center(child: Text('点击我方单位使用…', style: const TextStyle(color: Color(0xFFD8B25A))))),
            TextButton(onPressed: () { _pendingItem = null; _setMode(_CmdMode.cmd); }, child: const Text('取消')),
          ]),
        ));
      default:
        return wrap(const SizedBox(height: 52, child: Center(child: Text('……', style: TextStyle(color: Color(0xFF9A8F78))))));
    }
  }

  void _onSkillPicked(SkillDef s) {
    if (s.target == TargetKind.one) {
      _pendingSkill = s.id;
      _setMode(_CmdMode.targetFoe);
    } else {
      _playerSkill(s.id, -1);
    }
  }

  void _onItemPicked(String id) {
    final it = kItems[id]!;
    if (it.kind == ItemKind.cap) {
      _pendingSkill = null;
      _pendingItem = id;
      _setMode(_CmdMode.targetFoe);
    } else {
      _pendingItem = id;
      _setMode(_CmdMode.targetAlly);
    }
  }

  /// 我方单位点击（用药）
  void tapAlly(int idx) {
    if (_mode == _CmdMode.targetAlly && _pendingItem != null) {
      _playerItem(_pendingItem!, idx);
    }
  }

  Widget _grid(List<Widget> cells) {
    return SizedBox(
      height: 128,
      child: GridView.count(
        crossAxisCount: 3,
        childAspectRatio: 1.55,
        physics: const NeverScrollableScrollPhysics(),
        children: cells,
      ),
    );
  }

  Widget _cmdBtn(String label, IconData icon, VoidCallback? onTap) {
    return Padding(
      padding: const EdgeInsets.all(4),
      child: FilledButton.tonal(
        style: FilledButton.styleFrom(backgroundColor: const Color(0xFF26304A), foregroundColor: const Color(0xFFE8E0CC)),
        onPressed: onTap,
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, size: 20),
          Text(label, style: const TextStyle(fontSize: 12)),
        ]),
      ),
    );
  }
}

class _BattlePainter extends CustomPainter {
  final _BattleScreenState st;
  const _BattlePainter(this.st);

  @override
  void paint(Canvas c, Size size) {
    // 背景：夜幕 + 地面
    final bg = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter, end: Alignment.bottomCenter,
        colors: [Color(0xFF101830), Color(0xFF0E1220)],
      ).createShader(Offset.zero & size);
    c.drawRect(Offset.zero & size, bg);
    // 月
    c.drawCircle(Offset(size.width * .82, size.height * .10), 14, Paint()..color = const Color(0xFFF2E8C0).withValues(alpha: .9));
    c.drawCircle(Offset(size.width * .82, size.height * .10), 26, Paint()..color = const Color(0xFFF2E8C0).withValues(alpha: .08));
    // 地面
    c.drawRect(Rect.fromLTWH(0, size.height * .45, size.width, size.height * .55), Paint()..color = const Color(0xFF131A2C));
    final rnd = math.Random(5);
    for (var i = 0; i < 10; i++) {
      c.drawCircle(Offset(rnd.nextDouble() * size.width, size.height * .5 + rnd.nextDouble() * size.height * .45), 2, Paint()..color = const Color(0xFF1B2438));
    }

    st._drawFoes(c, size);
    st._drawMine(c, size);

    // 飘字
    for (final f in st._floats) {
      final t = (st._elapsed - f.start) / 1.1;
      final op = (1 - t).clamp(0.0, 1.0);
      final tp = TextPainter(
        text: TextSpan(text: f.text, style: TextStyle(color: f.color.withValues(alpha: op), fontSize: 22, fontWeight: FontWeight.bold)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(c, f.pos + Offset(-tp.width / 2, -t * 46));
    }
  }

  @override
  bool shouldRepaint(covariant _BattlePainter old) => true;
}

extension _Draw on _BattleScreenState {
  void _drawFoes(Canvas c, Size size) {
    for (var i = 0; i < engine.foes.length; i++) {
      final u = engine.foes[i];
      final base = _unitPos(Side.foe, i);
      final f = _fx[_key(Side.foe, i)]!;
      var pos = base;
      // 冲刺
      if (f.moveT >= 0) {
        final dt = _elapsed - f.moveT;
        if (dt < .45) {
          final k = math.sin((dt / .45) * math.pi);
          pos += f.moveDir * .35 * k;
        } else {
          f.moveT = -1;
        }
      }
      // 抖动
      if (f.shakeT >= 0) {
        final dt = _elapsed - f.shakeT;
        if (dt < .4) {
          pos += Offset(math.sin(dt * 60) * 5 * (1 - dt / .4), 0);
        } else {
          f.shakeT = -1;
        }
      }
      var alpha = 1.0;
      if (f.deathT >= 0) {
        final dt = (_elapsed - f.deathT) / .8;
        alpha = (1 - dt).clamp(0.0, 1.0);
        pos += Offset(0, dt * 18);
      }
      final sz = u.boss ? 120.0 : 78.0;
      if (alpha > 0) {
        c.saveLayer(Rect.fromCircle(center: pos, radius: sz), Paint()..color = Colors.white.withValues(alpha: alpha));
        drawMonster(c, u.monsterId, pos, sz, phase: _elapsed);
        // 闪白
        if (f.flashT >= 0) {
          final dt = _elapsed - f.flashT;
          if (dt < .25) {
            c.drawCircle(pos, sz * .42, Paint()..color = Colors.white.withValues(alpha: .55 * (1 - dt / .25)));
          } else {
            f.flashT = -1;
          }
        }
        c.restore();
      }
      // 粒子爆裂（法术）
      if (f.burstT >= 0) {
        final dt = _elapsed - f.burstT;
        if (dt < .6) {
          final k = dt / .6;
          final rnd = math.Random(u.idx * 7 + 3);
          for (var p = 0; p < 8; p++) {
            final ang = rnd.nextDouble() * math.pi * 2;
            final dist = k * 42 + 8;
            c.drawCircle(f.burst! + Offset(math.cos(ang), math.sin(ang)) * dist, 3 * (1 - k),
                Paint()..color = const Color(0xFFFFB04A).withValues(alpha: 1 - k));
          }
        } else {
          f.burstT = -1;
          f.burst = null;
        }
      }
      // 缚妖索
      if (f.ropeT >= 0) {
        final dt = (_elapsed - f.ropeT) / .8;
        if (dt < 1) {
          final r = (1 - dt) * sz * .75 + 14;
          c.drawCircle(pos, r, Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4
            ..color = const Color(0xFFD8B25A).withValues(alpha: .9 * (1 - dt * .3)));
        } else {
          f.ropeT = -1;
        }
      }
      // 封印符
      if (f.sealMark) {
        c.drawCircle(pos + Offset(0, -sz * .5), 7, Paint()..color = const Color(0xFFD8B25A));
      }
      // 目标选择高亮
      if (_mode == _CmdMode.targetFoe && u.alive) {
        c.drawCircle(pos, sz * .48, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0xFFD8B25A).withValues(alpha: .5 + .4 * math.sin(_elapsed * 5)));
      }
      // HP 条 + 名字
      if (u.alive || f.deathT < 0) _drawBar(c, pos + Offset(0, sz * .48), u, Colors.redAccent);
    }
  }

  void _drawMine(Canvas c, Size size) {
    for (final u in engine.my) {
      final base = _unitPos(Side.my, u.idx);
      final f = _fx[_key(Side.my, u.idx)]!;
      var pos = base;
      if (f.moveT >= 0) {
        final dt = _elapsed - f.moveT;
        if (dt < .45) {
          final k = math.sin((dt / .45) * math.pi);
          pos += f.moveDir * .38 * k;
        } else {
          f.moveT = -1;
        }
      }
      if (f.shakeT >= 0) {
        final dt = _elapsed - f.shakeT;
        if (dt < .4) {
          pos += Offset(math.sin(dt * 60) * 5 * (1 - dt / .4), 0);
        } else {
          f.shakeT = -1;
        }
      }
      var alpha = 1.0;
      if (f.deathT >= 0) {
        final dt = (_elapsed - f.deathT) / .8;
        alpha = (1 - dt).clamp(0.0, 1.0);
      }
      if (alpha > 0) {
        c.saveLayer(Rect.fromCircle(center: pos, radius: 80), Paint()..color = Colors.white.withValues(alpha: alpha));
        if (u.isPlayer) {
          drawHero(c, g.p!.race, pos, 84, phase: 0);
        } else {
          drawMonster(c, u.monsterId, pos, 56, phase: _elapsed);
        }
        if (f.flashT >= 0) {
          final dt = _elapsed - f.flashT;
          if (dt < .25) {
            c.drawCircle(pos, 36, Paint()..color = Colors.white.withValues(alpha: .55 * (1 - dt / .25)));
          } else {
            f.flashT = -1;
          }
        }
        c.restore();
      }
      // 治疗粒子
      if (f.burstT >= 0) {
        final dt = _elapsed - f.burstT;
        if (dt < .7) {
          final k = dt / .7;
          for (var p = 0; p < 6; p++) {
            c.drawCircle(pos + Offset(math.sin(p * 2.3 + k * 6) * 20, k * -34), 2.5 * (1 - k),
                Paint()..color = const Color(0xFF7AC07A).withValues(alpha: 1 - k));
          }
        } else {
          f.burstT = -1;
        }
      }
      _drawBar(c, pos + const Offset(0, 42), u, const Color(0xFF6FA8DC));
      // 行动指示
      if (engine.waitingPlayer && u.isPlayer) {
        c.drawCircle(pos + const Offset(0, -58), 5 + 2 * math.sin(_elapsed * 6), Paint()..color = const Color(0xFFD8B25A));
      }
      // 用药目标点击热区提示
      if (_mode == _CmdMode.targetAlly) {
        c.drawCircle(pos, 46, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0xFF6FA8DC).withValues(alpha: .8));
      }
    }
  }

  void _drawBar(Canvas c, Offset pos, BattleUnit u, Color col) {
    final w = 64.0, h = 6.0;
    final r = RRect.fromRectAndRadius(Rect.fromCenter(center: pos, width: w, height: h), const Radius.circular(3));
    c.drawRRect(r, Paint()..color = Colors.black54);
    final frac = (u.hp / u.maxHp).clamp(0.0, 1.0);
    if (frac > 0) {
      final r2 = RRect.fromRectAndRadius(Rect.fromCenter(center: pos - Offset(w / 2 * (1 - frac), 0), width: w * frac, height: h), const Radius.circular(3));
      c.drawRRect(r2, Paint()..color = col);
    }
    final tp = TextPainter(
      text: TextSpan(text: '${u.name} Lv.${u.lv}${u.sealed ? " 📜" : ""}', style: const TextStyle(color: Color(0xFFE8E0CC), fontSize: 10)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, pos + Offset(-tp.width / 2, -18));
  }
}

class _ResultDialog extends StatelessWidget {
  final String title, icon;
  final List<String> lines;
  final GameState g;
  const _ResultDialog({required this.title, required this.icon, required this.lines, required this.g});
  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF181D2E),
      title: Text('$icon $title', style: const TextStyle(color: Color(0xFFF5EDDC), fontSize: 18)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final l in lines)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Text(l, style: const TextStyle(color: Color(0xFFB9AE95), fontSize: 14, height: 1.5)),
            ),
        ],
      ),
      actions: [
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: const Color(0xFFB33A2B)),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('继续'),
        ),
      ],
    );
  }
}
