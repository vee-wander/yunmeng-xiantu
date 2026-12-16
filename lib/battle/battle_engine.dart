/// 回合制战斗引擎（纯逻辑、事件驱动，UI 按事件播放演出动画）
library;

import 'dart:math';
import '../data/game_data.dart';
import '../state/game_state.dart';

enum Side { my, foe }

enum BEventKind {
  msg,    // 文本
  act,    // 攻击者冲向目标的演出
  dmg,    // 造成伤害
  heal,   // 治疗
  mp,     // 法力恢复
  seal,   // 封印
  debuff, // 削弱
  death,  // 单位倒下
  win,    // 战斗胜利（携带奖励）
  lose,   // 战斗失败
  capture,// 捕捉（extra: joined / ok）
  flee,   // 逃跑（value: 1成功 0失败）
  enrage, // 妖王狂暴
}

class BEvent {
  final BEventKind kind;
  final Side? actorSide;
  final int actorIdx;
  final Side? targetSide;
  final int targetIdx;
  final int value;
  final String? text;
  final Map<String, dynamic>? extra;
  const BEvent(this.kind, {this.actorSide, this.actorIdx = -1, this.targetSide, this.targetIdx = -1, this.value = 0, this.text, this.extra});
}

class BattleUnit {
  final Side side;
  final int idx;
  final String name;
  final String monsterId; // 玩家为 ''
  final bool isPlayer;
  final bool isPet;
  final int lv;
  int hp, maxHp, mp, maxMp;
  int patk, pdef, matk, mdef, spd;
  double atkMod = 1, defMod = 1;
  bool sealed = false, enraged = false;
  final String? skillId;
  final double capt;
  final bool boss;
  BattleUnit({
    required this.side, required this.idx, required this.name, required this.monsterId,
    required this.isPlayer, required this.isPet, required this.lv,
    required this.hp, required this.maxHp, required this.mp, required this.maxMp,
    required this.patk, required this.pdef, required this.matk, required this.mdef, required this.spd,
    this.skillId, this.capt = 0, this.boss = false,
  });
  bool get alive => hp > 0;
}

class BattleEngine {
  final GameState g;
  final SceneId scene;
  final Random rng;
  final List<BattleUnit> my = [];
  final List<BattleUnit> foes = [];
  final List<String> log = [];
  List<BattleUnit> queue = [];
  bool ended = false;
  bool waitingPlayer = false;
  BattleUnit? actor;

  BattleEngine(this.g, List<String> foeIds, this.scene, {Random? random})
      : rng = random ?? Random() {
    final s = g.stats();
    final pl = g.p!;
    my.add(BattleUnit(
      side: Side.my, idx: 0, name: pl.name, monsterId: '', isPlayer: true, isPet: false,
      lv: pl.lv, hp: max(1, pl.hp), maxHp: s.hp, mp: pl.mp, maxMp: s.mp,
      patk: s.patk, pdef: s.pdef, matk: s.matk, mdef: s.mdef, spd: s.spd,
    ));
    final pet = g.activePetObj();
    if (pet != null && pet.hp > 0) {
      final ps = GameState.petStats(pet);
      my.add(BattleUnit(
        side: Side.my, idx: 1, name: pet.name, monsterId: pet.mid, isPlayer: false, isPet: true,
        lv: pet.lv, hp: pet.hp, maxHp: ps.hp, mp: 40, maxMp: 40,
        patk: ps.patk, pdef: ps.pdef, matk: ps.matk, mdef: ps.mdef, spd: ps.spd,
        skillId: kMonsters[pet.mid]?.skillId,
      ));
    }
    for (var i = 0; i < foeIds.length; i++) {
      final m = kMonsters[foeIds[i]]!;
      final v = .9 + rng.nextDouble() * .2;
      foes.add(BattleUnit(
        side: Side.foe, idx: i, name: m.name, monsterId: m.id, isPlayer: false, isPet: false,
        lv: m.lv, hp: (m.hp * v).round(), maxHp: (m.hp * v).round(), mp: 99, maxMp: 99,
        patk: (m.patk * v).round(), pdef: m.pdef, matk: (m.matk * v).round(),
        mdef: m.mdef, spd: m.spd, skillId: m.skillId, capt: m.capt, boss: m.boss,
      ));
    }
    _log('遭遇了 ${foes.map((f) => '${f.name}（Lv.${f.lv}）').join('、')}！');
  }

  void _log(String s) => log.add(s);

  int _dmg(BattleUnit a, BattleUnit d, double mult, bool magic) {
    final atk = (magic ? a.matk : a.patk) * (a.atkMod);
    final df = magic ? d.mdef * .6 : d.pdef * d.defMod * .7;
    var v = atk * mult * (0.9 + rng.nextDouble() * 0.2) - df;
    return max((atk * mult * .15 + 1).round(), v.round());
  }

  List<BEvent> _strike(BattleUnit a, List<BattleUnit> ds, double mult, bool magic, String? skillName) {
    ds = ds.where((u) => u.alive).toList();
    if (ds.isEmpty) return const [];
    final ev = <BEvent>[];
    ev.add(BEvent(BEventKind.act,
        actorSide: a.side, actorIdx: a.idx,
        targetSide: ds.first.side, targetIdx: ds.first.idx,
        text: skillName));
    for (final d in ds) {
      final v = _dmg(a, d, mult, magic);
      d.hp = max(0, d.hp - v);
      _syncHp();
      ev.add(BEvent(BEventKind.dmg, targetSide: d.side, targetIdx: d.idx, value: v,
          text: '${a.name}${skillName != null ? " 使出『$skillName』" : " 的攻击"} → ${d.name}（-$v）'));
      if (!d.alive) {
        ev.add(BEvent(BEventKind.death, targetSide: d.side, targetIdx: d.idx, text: '${d.name} 被击倒了！'));
      }
    }
    return ev;
  }

  void _syncHp() {
    for (final u in my) {
      if (u.isPlayer) {
        g.p!.hp = max(0, u.hp);
      } else if (u.isPet) {
        final pet = g.activePetObj();
        if (pet != null) pet.hp = max(0, u.hp);
      }
    }
  }

  // ---------------- 回合推进 ----------------
  void _newRound() {
    for (final u in [...my, ...foes]) {
      u.atkMod = 1;
      u.defMod = 1;
      u.sealed = false;
    }
    queue = [...my.where((u) => u.alive), ...foes.where((u) => u.alive)]..sort((a, b) => b.spd.compareTo(a.spd));
  }

  /// 推进到下一个行动。若轮到玩家则置 waitingPlayer 并返回空表。
  List<BEvent> step() {
    if (ended) return const [];
    if (queue.isEmpty) _newRound();
    if (queue.isEmpty) return const [];
    final u = queue.removeAt(0);
    if (!u.alive) return step();
    if (u.sealed) {
      _log('${u.name} 被封印，动弹不得！');
      final ev = [BEvent(BEventKind.msg, text: '${u.name} 被封印，动弹不得！')];
      return ev;
    }
    actor = u;
    if (u.isPlayer) {
      waitingPlayer = true;
      return const [];
    }
    return u.isPet ? _petAct(u) : _foeAct(u);
  }

  List<BEvent> _after(List<BEvent> ev) {
    final end = _checkEnd();
    if (end != null) ev.addAll(end);
    return ev;
  }

  List<BEvent>? _checkEnd() {
    if (ended) return null;
    if (!my[0].alive) {
      ended = true;
      _log('你被击败了……');
      _syncHp();
      return [const BEvent(BEventKind.lose, text: '你被击败了……')];
    }
    if (foes.every((f) => !f.alive)) {
      ended = true;
      return [_win()];
    }
    return null;
  }

  // ---------------- AI ----------------
  List<BEvent> _petAct(BattleUnit u) {
    final alive = foes.where((f) => f.alive).toList();
    if (alive.isEmpty) return const [];
    final sk = (u.skillId != null && u.mp >= 8 && rng.nextDouble() < .5) ? kSkills[u.skillId] : null;
    if (sk != null) {
      u.mp -= 8;
      return _after(_strike(u, [alive[rng.nextInt(alive.length)]], sk.mult, sk.type == SkillType.mag, sk.name));
    }
    return _after(_strike(u, [alive[rng.nextInt(alive.length)]], 1, false, null));
  }

  List<BEvent> _foeAct(BattleUnit u) {
    final ev = <BEvent>[];
    if (u.boss && !u.enraged && u.hp < u.maxHp * .4) {
      u.enraged = true;
      u.atkMod = 1.4;
      _log('黑山老祖目露凶光，妖气暴涨！');
      ev.add(const BEvent(BEventKind.enrage, text: '黑山老祖目露凶光，妖气暴涨！'));
    }
    final alive = my.where((m) => m.alive).toList();
    if (alive.isEmpty) return ev;
    final sk = (u.skillId != null && rng.nextDouble() < .55) ? kSkills[u.skillId] : null;
    if (sk != null) {
      final targets = sk.target == TargetKind.all ? alive : [alive[rng.nextInt(alive.length)]];
      ev.addAll(_strike(u, targets, sk.mult, true, sk.name));
    } else {
      ev.addAll(_strike(u, [alive[rng.nextInt(alive.length)]], 1, false, null));
    }
    return _after(ev);
  }

  // ---------------- 玩家指令 ----------------
  List<BEvent> playerAttack(int foeIdx) {
    final f = foes[foeIdx];
    if (!f.alive) return const [];
    waitingPlayer = false;
    return _after(_strike(my[0], [f], 1, false, null));
  }

  List<BEvent> playerDefend() {
    waitingPlayer = false;
    my[0].defMod = 2;
    _log('${my[0].name} 凝神戒备，防御提升。');
    return [BEvent(BEventKind.msg, text: '${my[0].name} 凝神戒备，防御提升。')];
  }

  List<BEvent> playerSkill(String skillId, int foeIdx) {
    final sk = kSkills[skillId]!;
    final u = my[0];
    waitingPlayer = false;
    u.mp = max(0, u.mp - sk.mp);
    switch (sk.type) {
      case SkillType.phys:
        return _after(_strike(u, [foes[foeIdx]], sk.mult, false, sk.name));
      case SkillType.mag:
        final ts = sk.target == TargetKind.all ? foes.where((f) => f.alive).toList() : [foes[foeIdx]];
        return _after(_strike(u, ts, sk.mult, true, sk.name));
      case SkillType.drain:
        final f = foes[foeIdx];
        final before = f.hp;
        final ev = _strike(u, [f], sk.mult, false, sk.name);
        final dealt = before - f.hp;
        if (dealt > 0) {
          final gain = (dealt * .6).round();
          u.hp = min(u.maxHp, u.hp + gain);
          _syncHp();
          ev.add(BEvent(BEventKind.heal, targetSide: Side.my, targetIdx: 0, value: gain,
              text: '${u.name} 汲取了 $gain 点气血。'));
        }
        return _after(ev);
      case SkillType.debuff:
        final f = foes[foeIdx];
        final ev = _strike(u, [f], sk.mult, false, sk.name);
        f.atkMod = .6;
        ev.add(BEvent(BEventKind.debuff, targetSide: Side.foe, targetIdx: f.idx, text: '${f.name} 被魔威震慑，攻击减弱了！'));
        return _after(ev);
      case SkillType.seal:
        final f = foes[foeIdx];
        f.sealed = true;
        _log('${u.name} 施展『封印符』，${f.name} 无法动弹！');
        return _after([BEvent(BEventKind.seal, actorSide: Side.my, actorIdx: 0, targetSide: Side.foe, targetIdx: f.idx, text: '${u.name} 施展『封印符』，${f.name} 无法动弹！')]);
      case SkillType.heal:
        final v = ((u.matk + g.p!.lv * 4) * sk.mult).round();
        u.hp = min(u.maxHp, u.hp + v);
        _syncHp();
        _log('${u.name} 施展『${sk.name}』，恢复 $v 点气血。');
        return [BEvent(BEventKind.heal, actorSide: Side.my, actorIdx: 0, targetSide: Side.my, targetIdx: 0, value: v, text: '${u.name} 施展『${sk.name}』，恢复 $v 点气血。')];
      case SkillType.mpheal:
        u.mp = min(u.maxMp, u.mp + 35);
        return [BEvent(BEventKind.mp, targetSide: Side.my, targetIdx: 0, value: 35, text: '${u.name} 凝神静气，恢复法力。')];
    }
  }

  List<BEvent> playerItem(String itemId, int allyIdx) {
    final it = kItems[itemId]!;
    final u = my[allyIdx];
    waitingPlayer = false;
    g.takeItem(itemId);
    final ev = <BEvent>[];
    if (it.kind == ItemKind.hp) {
      u.hp = min(u.maxHp, u.hp + it.val);
      _syncHp();
      ev.add(BEvent(BEventKind.heal, targetSide: Side.my, targetIdx: allyIdx, value: it.val,
          text: '${u.name} 服下${it.name}，恢复 ${it.val} 气血。'));
    } else if (it.kind == ItemKind.mp) {
      u.mp = min(u.maxMp, u.mp + it.val);
      ev.add(BEvent(BEventKind.mp, targetSide: Side.my, targetIdx: allyIdx, value: it.val,
          text: '${u.name} 服下${it.name}，灵台清明。'));
    }
    return ev;
  }

  List<BEvent> playerCapture(int foeIdx) {
    final f = foes[foeIdx];
    final u = my[0];
    waitingPlayer = false;
    g.takeItem('fusuo');
    _log('${u.name} 掷出缚妖索！');
    final ev = <BEvent>[];
    ev.add(BEvent(BEventKind.act, actorSide: Side.my, actorIdx: 0, targetSide: Side.foe, targetIdx: f.idx, text: '缚妖索'));
    if (f.boss) {
      _log('缚妖索在妖王身上寸寸碎裂——妖王无法收服！');
      ev.add(const BEvent(BEventKind.capture, value: 0, extra: {'ok': false}, text: '缚妖索在妖王身上寸寸碎裂——妖王无法收服！'));
      return _after(ev);
    }
    final rate = (f.capt * (1.25 - f.hp / f.maxHp)).clamp(.05, .95);
    if (rng.nextDouble() < rate) {
      _log('${f.name} 伏首，被收服了！');
      var joined = false;
      if (g.pets.length < kPetMax) {
        g.pets.add(Pet(mid: f.monsterId, name: f.name, lv: f.lv, exp: 0, hp: max(1, (f.maxHp * .5).round())));
        joined = true;
        if (g.activePet < 0) g.activePet = g.pets.length - 1;
      }
      final ups = g.gainPlayerExp((kMonsters[f.monsterId]!.exp * .6).round());
      g.gold += (kMonsters[f.monsterId]!.gold * .6).round();
      _countQuest(1);
      _syncHp();
      ended = true;
      ev.add(BEvent(BEventKind.capture,
          value: 1,
          extra: {
            'ok': true, 'joined': joined, 'name': f.name,
            'exp': (kMonsters[f.monsterId]!.exp * .6).round(),
            'gold': (kMonsters[f.monsterId]!.gold * .6).round(),
            'ups': ups,
          },
          text: '${f.name} 伏首，被收服了！'));
      return ev;
    } else {
      _log('${f.name} 挣脱了缚妖索！');
      ev.add(BEvent(BEventKind.capture, value: 0, extra: {'ok': false}, text: '${f.name} 挣脱了缚妖索！'));
      return _after(ev);
    }
  }

  List<BEvent> playerFlee() {
    waitingPlayer = false;
    final alive = foes.where((f) => f.alive).toList();
    final top = alive.fold(0, (m, f) => max(m, f.spd));
    var p = .35 + (my[0].spd - top) * .03;
    if (alive.any((f) => f.boss)) p = .08;
    p = p.clamp(.08, .85);
    final ok = rng.nextDouble() < p;
    _log(ok ? '你带着灵兽遁走，逃出了战斗。' : '没能逃掉！');
    if (ok) {
      ended = true;
      _syncHp();
    }
    return [BEvent(BEventKind.flee, value: ok ? 1 : 0, text: ok ? '你带着灵兽遁走，逃出了战斗。' : '没能逃掉！')];
  }

  // ---------------- 结算 ----------------
  void _countQuest(int n) {
    switch (scene) {
      case SceneId.shandao: g.q.killXiao += n;
      case SceneId.yougu: g.q.killYou += n;
      default: break;
    }
  }

  BEvent _win() {
    int exp = 0, gold = 0;
    int killed = 0;
    var bossKill = false;
    for (final f in foes) {
      if (!f.alive) {
        exp += kMonsters[f.monsterId]!.exp;
        gold += kMonsters[f.monsterId]!.gold;
        killed++;
        if (f.boss) bossKill = true;
      }
    }
    final drops = <String>[];
    if (rng.nextDouble() < .35) {
      g.addItem('yaox');
      drops.add('金创药×1');
    }
    if (rng.nextDouble() < .18) {
      g.addItem('fusuo');
      drops.add('缚妖索×1');
    }
    if (bossKill) {
      final wid = g.p!.race == RaceKind.xian ? 'r3' : 'w4';
      g.equip[EquipSlot.weapon] = wid;
      drops.add(kEquips[wid]!.name);
      g.addItem('yaoz', 2);
      drops.add('上等金创药×2');
      g.q.bossDead = true;
    }
    _countQuest(killed);
    g.gold += gold;
    _syncHp();
    final ups = g.gainPlayerExp(exp);
    int petUps = 0;
    final pet = g.activePetObj();
    final petUnit = my.where((u) => u.isPet).toList();
    if (pet != null && petUnit.isNotEmpty) {
      if (petUnit[0].alive) petUps = g.gainPetExp(pet, (exp * .6).round());
    }
    _log('战斗胜利！经验 +$exp，金钱 +$gold。');
    return BEvent(BEventKind.win,
        extra: {'exp': exp, 'gold': gold, 'drops': drops, 'ups': ups, 'petUps': petUps, 'boss': bossKill},
        text: '大获全胜！');
  }

  /// 失败后由 UI 调用：回村、扣钱、恢复
  void applyLose() {
    final s = g.stats();
    g.p!.hp = max(1, (s.hp * .3).round());
    g.gold = (g.gold * .9).floor();
    final pet = g.activePetObj();
    if (pet != null) pet.hp = max(1, (GameState.petStats(pet).hp * .3).round());
    g.scene = SceneId.village;
  }
}
