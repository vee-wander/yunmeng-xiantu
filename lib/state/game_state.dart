/// 全局游戏状态、存档、属性推导、升级
library;

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import '../data/game_data.dart';

/// 战斗属性快照
class Stats {
  final int hp, mp, patk, pdef, matk, mdef, spd;
  const Stats(this.hp, this.mp, this.patk, this.pdef, this.matk, this.mdef, this.spd);
}

/// 潜能分配
class Pot {
  int ti, li, ling, min;
  Pot({this.ti = 0, this.li = 0, this.ling = 0, this.min = 0});
  Map<String, dynamic> toJson() => {'ti': ti, 'li': li, 'ling': ling, 'min': min};
  static Pot fromJson(Map<String, dynamic> j) => Pot(
      ti: (j['ti'] as num?)?.toInt() ?? 0,
      li: (j['li'] as num?)?.toInt() ?? 0,
      ling: (j['ling'] as num?)?.toInt() ?? 0,
      min: (j['min'] as num?)?.toInt() ?? 0);
}

/// 召唤兽
class Pet {
  final String mid;
  String name;
  int lv, exp, hp;
  Pet({required this.mid, required this.name, required this.lv, required this.exp, required this.hp});
  Map<String, dynamic> toJson() => {'mid': mid, 'name': name, 'lv': lv, 'exp': exp, 'hp': hp};
  static Pet fromJson(Map<String, dynamic> j) => Pet(
      mid: j['mid'] as String,
      name: j['name'] as String,
      lv: (j['lv'] as num).toInt(),
      exp: (j['exp'] as num?)?.toInt() ?? 0,
      hp: (j['hp'] as num).toInt());
}

/// 任务进度
class Quest {
  bool metChief, metMaster, unlockYougu, unlockDong, bossDead, presented;
  int killXiao, killYou;
  Quest({
    this.metChief = false,
    this.metMaster = false,
    this.unlockYougu = false,
    this.unlockDong = false,
    this.bossDead = false,
    this.presented = false,
    this.killXiao = 0,
    this.killYou = 0,
  });
  Map<String, dynamic> toJson() => {
        'metChief': metChief, 'metMaster': metMaster, 'unlockYougu': unlockYougu,
        'unlockDong': unlockDong, 'bossDead': bossDead, 'presented': presented,
        'killXiao': killXiao, 'killYou': killYou,
      };
  static Quest fromJson(Map<String, dynamic> j) => Quest(
        metChief: j['metChief'] == true,
        metMaster: j['metMaster'] == true,
        unlockYougu: j['unlockYougu'] == true,
        unlockDong: j['unlockDong'] == true,
        bossDead: j['bossDead'] == true,
        presented: j['presented'] == true,
        killXiao: (j['killXiao'] as num?)?.toInt() ?? 0,
        killYou: (j['killYou'] as num?)?.toInt() ?? 0,
      );
}

/// 玩家
class PlayerChar {
  String name;
  RaceKind race;
  int lv, exp, potFree, hp, mp;
  Pot pot;
  PlayerChar({required this.name, required this.race, this.lv = 1, this.exp = 0, this.potFree = 0, required this.hp, required this.mp, Pot? pot}) : pot = pot ?? Pot();
  Map<String, dynamic> toJson() => {
        'name': name, 'race': race.index, 'lv': lv, 'exp': exp,
        'potFree': potFree, 'hp': hp, 'mp': mp, 'pot': pot.toJson(),
      };
  static PlayerChar fromJson(Map<String, dynamic> j, Stats s) => PlayerChar(
        name: j['name'] as String,
        race: RaceKind.values[(j['race'] as num).toInt()],
        lv: (j['lv'] as num).toInt(),
        exp: (j['exp'] as num?)?.toInt() ?? 0,
        potFree: (j['potFree'] as num?)?.toInt() ?? 0,
        hp: (j['hp'] as num).toInt(),
        mp: (j['mp'] as num).toInt(),
        pot: Pot.fromJson((j['pot'] as Map<String, dynamic>?) ?? {}),
      );
}

/// 全局存档
class GameState with ChangeNotifier {
  static const String key = 'ymxt_save_v1';
  PlayerChar? p;
  List<Pet> pets = [];
  int activePet = -1;
  int gold = 80;
  Map<String, int> items = {'yaox': 2, 'lings': 1};
  Map<EquipSlot, String?> equip = {EquipSlot.weapon: null, EquipSlot.armor: 'a1', EquipSlot.helm: null};
  SceneId scene = SceneId.village;
  Quest q = Quest();

  // ---------------- 生命周期 ----------------
  void newGame(RaceKind race, String name) {
    p = PlayerChar(
      name: name, race: race,
      hp: 0, mp: 0,
      pot: Pot(),
    );
    equip = {
      EquipSlot.weapon: race == RaceKind.xian ? 'r1' : 'w1',
      EquipSlot.armor: 'a1',
      EquipSlot.helm: null,
    };
    pets = [];
    activePet = -1;
    gold = 80;
    items = {'yaox': 2, 'lings': 1};
    scene = SceneId.village;
    q = Quest();
    final s = stats();
    p!.hp = s.hp;
    p!.mp = s.mp;
    save();
    notifyListeners();
  }

  Future<void> save() async {
    if (p == null) return;
    try {
      final sp = await SharedPreferences.getInstance();
      sp.setString(key, jsonEncode(toJson()));
    } catch (_) {}
  }

  static Future<GameState?> load() async {
    try {
      final sp = await SharedPreferences.getInstance();
      final raw = sp.getString(key);
      if (raw == null || raw.isEmpty) return null;
      final g = GameState.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      return g;
    } catch (_) {
      return null;
    }
  }

  Future<void> wipe() async {
    try {
      final sp = await SharedPreferences.getInstance();
      sp.remove(key);
    } catch (_) {}
    p = null;
    notifyListeners();
  }

  Map<String, dynamic> toJson() => {
        'p': p?.toJson(), 'pets': pets.map((e) => e.toJson()).toList(),
        'activePet': activePet, 'gold': gold, 'items': items,
        'weapon': equip[EquipSlot.weapon], 'armor': equip[EquipSlot.armor],
        'helm': equip[EquipSlot.helm], 'scene': scene.index, 'q': q.toJson(),
      };

  static GameState fromJson(Map<String, dynamic> j) {
    final g = GameState();
    final pj = j['p'] as Map<String, dynamic>?;
    if (pj != null) {
      g.p = PlayerChar.fromJson(pj, const Stats(0, 0, 0, 0, 0, 0, 0));
    }
    g.pets = ((j['pets'] as List?) ?? []).map((e) => Pet.fromJson(e as Map<String, dynamic>)).toList();
    g.activePet = (j['activePet'] as num?)?.toInt() ?? -1;
    if (g.activePet >= g.pets.length) g.activePet = -1;
    g.gold = (j['gold'] as num?)?.toInt() ?? 0;
    g.items = ((j['items'] as Map?) ?? {}).map((k, v) => MapEntry(k as String, (v as num).toInt()));
    g.equip = {
      EquipSlot.weapon: j['weapon'] as String?,
      EquipSlot.armor: j['armor'] as String?,
      EquipSlot.helm: j['helm'] as String?,
    };
    final si = (j['scene'] as num?)?.toInt() ?? 0;
    g.scene = SceneId.values[si.clamp(0, SceneId.values.length - 1)];
    g.q = Quest.fromJson((j['q'] as Map<String, dynamic>?) ?? {});
    return g;
  }

  // ---------------- 属性 ----------------
  Stats stats() {
    final pl = p!;
    final r = kRaces[pl.race]!;
    final l = pl.lv - 1;
    int hp = (r.hp + l * r.gHp * 3 + pl.pot.ti * 15).round();
    int mp = (r.mp + l * r.gMp * 2 + pl.pot.ling * 6).round();
    int patk = (r.patk + l * r.gPatk + pl.pot.li * 2).round();
    int pdef = (r.pdef + l * r.gPdef).round();
    int matk = (r.matk + l * r.gMatk + pl.pot.ling * 2).round();
    int mdef = (r.mdef + l * r.gMdef).round();
    int spd = (r.spd + l * r.gSpd + pl.pot.min * 2).round();
    for (final slot in EquipSlot.values) {
      final id = equip[slot];
      if (id == null) continue;
      final e = kEquips[id];
      if (e == null) continue;
      if (e.magic) {
        matk += e.atk;
      } else {
        patk += e.atk;
      }
      pdef += e.def;
      mdef += (e.def * .5).round();
      hp += e.hp;
    }
    return Stats(hp, mp, patk, pdef, matk, mdef, spd);
  }

  static Stats petStats(Pet pet) {
    final m = kMonsters[pet.mid]!;
    final l = pet.lv - 1;
    return Stats(
      (m.hp + l * m.hp * .22).round(),
      20 + l * 6,
      (m.patk + l * 2.6).round(),
      (m.pdef + l * 1.6).round(),
      (m.matk + l * 2.6).round(),
      (m.mdef + l * 1.5).round(),
      (m.spd + l * 1.1).round(),
    );
  }

  Pet? activePetObj() => (activePet >= 0 && activePet < pets.length) ? pets[activePet] : null;

  // ---------------- 经验升级 ----------------
  /// 返回升了几级
  int gainPlayerExp(int n) {
    final pl = p!;
    pl.exp += n;
    int ups = 0;
    while (pl.lv < kMaxLv && pl.exp >= expNeed(pl.lv)) {
      pl.exp -= expNeed(pl.lv);
      pl.lv++;
      ups++;
      pl.potFree += 3;
    }
    if (ups > 0) {
      final s = stats();
      pl.hp = s.hp;
      pl.mp = s.mp;
    }
    return ups;
  }

  int gainPetExp(Pet pet, int n) {
    pet.exp += n;
    int ups = 0;
    while (pet.lv < kMaxLv && pet.exp >= expNeed(pet.lv)) {
      pet.exp -= expNeed(pet.lv);
      pet.lv++;
      ups++;
    }
    if (ups > 0) pet.hp = petStats(pet).hp;
    return ups;
  }

  // ---------------- 潜能与物品 ----------------
  void addPot(String k) {
    if (p!.potFree <= 0) return;
    p!.potFree--;
    switch (k) {
      case 'ti': p!.pot.ti++; break;
      case 'li': p!.pot.li++; break;
      case 'ling': p!.pot.ling++; break;
      case 'min': p!.pot.min++; break;
    }
    final s = stats();
    if (p!.hp > s.hp) p!.hp = s.hp;
    if (p!.mp > s.mp) p!.mp = s.mp;
    save();
    notifyListeners();
  }

  void addItem(String id, [int n = 1]) {
    items[id] = (items[id] ?? 0) + n;
  }

  void takeItem(String id, [int n = 1]) {
    final have = items[id] ?? 0;
    if (have <= n) {
      items.remove(id);
    } else {
      items[id] = have - n;
    }
  }

  int itemCount(String id) => items[id] ?? 0;

  // ---------------- 任务提示 ----------------
  String questHint() {
    if (!q.metMaster) return '新途：去村中拜见「村长陈伯」与「云鹤真人」';
    if (q.killXiao < 3) return '师门试炼：云梦山道除妖 ${q.killXiao}/3';
    if (!q.unlockYougu) return '回村向云鹤真人复命';
    if (q.killYou < 5) return '出师试炼：落霞幽谷除妖 ${q.killYou}/5';
    if (!q.unlockDong) return '回村向云鹤真人复命';
    if (!q.bossDead) return '决战：深入黑风洞，讨伐黑山老祖！';
    if (!q.presented) return '凯旋：回村向村长陈伯复命';
    return '妖王已诛，天下太平。修仙路远，继续精进吧。';
  }
}
