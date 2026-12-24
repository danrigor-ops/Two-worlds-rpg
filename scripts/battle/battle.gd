class_name Battle
extends CanvasLayer
## Battle screen, shown over the field map. Owns input (BATTLE mode).
## The rules live in Combat; this script runs the turns, menus, timing cues
## and animation. A snapshot of GameState is taken first so a lost battle
## can be retried from exactly where it started.
## BattleHud draws the interface, BattleSprite the fighters, BattleFx the sparks.

signal ended(result: String)   # "win" or "escape"

const ENEMIES_PATH := "res://content/enemies.json"
const SKILLS_PATH := "res://content/skills.json"
const CUE_LEAD_MS := 650.0
const FEET_HEROES := {   # by party size, front fighter first; heroes stand on the right
	1: [Vector2(350, 176)],
	2: [Vector2(338, 172), Vector2(412, 188)],
	3: [Vector2(326, 162), Vector2(382, 178), Vector2(438, 192)],
}
const FEET_ENEMIES := {
	1: [Vector2(190, 180)],
	2: [Vector2(170, 158), Vector2(238, 184)],
	3: [Vector2(150, 156), Vector2(200, 186), Vector2(256, 160)],
}
const FEET_BOSS := Vector2(196, 190)
const FEET_SUMMON := Vector2(282, 190)
## Fought like bosses, but not marked as one in enemies.json.
const BIG := ["lost_luggage"]

var combat := Combat.new()
var encounter: Dictionary = {}
var encounter_id := ""
var snapshot: Dictionary = {}
var battle_log: Array[String] = []
## Test hooks: resolve every cue with this result instead of waiting for input,
## and play animations faster.
var auto_judge := ""
var speed := 1.0

var _enemy_defs: Dictionary = {}
var _skills: Dictionary = {}
var map_id := ""     # picks the backdrop

var _sprites := {}   # unit id -> BattleSprite
var _world: Node2D   # everything that shakes
var _field: Node2D
var _fx: BattleFx
var _hud: BattleHud
var _options: OptionsMenu
var _ring: Node2D
var _shake := 0.0
var _menu_items: Array = []   # [{"text", "enabled", "value"}]
var _menu_index := 0
var _menu_open := false
var _menu_title := ""
var _cue_active := false
var _cue_time_us := 0
var _cue_result := ""
var _hints_shown := {}
var _team: Dictionary = {}
var _phase := {}   # enemy uid -> phase index

signal _menu_done(value: Variant)
signal _cue_done(result: String)
signal _confirmed


func start(id: String) -> void:
	var data := JsonUtil.load_dict(ENEMIES_PATH)
	_enemy_defs = data.get("enemies", {})
	encounter = data.get("encounters", {}).get(id, {})
	encounter_id = id
	var sk := JsonUtil.load_dict(SKILLS_PATH)
	_skills = sk.get("skills", {})
	_team = sk.get("team", {})
	snapshot = GameState.to_dict()
	layer = 30
	InputManager.push_mode(InputManager.Mode.BATTLE)
	_build_ui()
	_run.call_deferred()


# --- Setup -------------------------------------------------------------------

func _build_ui() -> void:
	_world = Node2D.new()
	add_child(_world)
	var bg := Sprite2D.new()
	bg.texture = Assets.backdrop(map_id if map_id != "" else str(GameState.data["map_id"]))
	bg.centered = false
	# A mirrored margin, so shaking never shows the edge of the picture.
	bg.texture_repeat = CanvasItem.TEXTURE_REPEAT_MIRROR
	bg.region_enabled = true
	bg.region_rect = Rect2(-8, -8, 496, 286)
	bg.position = Vector2(-8, -8)
	_world.add_child(bg)
	_field = Node2D.new()
	_field.y_sort_enabled = true
	_world.add_child(_field)
	_fx = BattleFx.new()
	_world.add_child(_fx)
	_ring = preload("res://scripts/battle/cue_ring.gd").new()
	_ring.visible = false
	_ring.lead_ms = CUE_LEAD_MS
	add_child(_ring)
	_hud = BattleHud.new()
	add_child(_hud)
	_options = OptionsMenu.new()
	add_child(_options)
	_open_curtain()
	Audio.start_battle(encounter_id, encounter.get("boss", false))


## Black bars slide apart as the battle begins.
func _open_curtain() -> void:
	for i in 9:
		var bar := ColorRect.new()
		bar.color = Color("#0a0d1c")
		bar.position = Vector2(0, i * 30)
		bar.size = Vector2(480, 30)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bar)
		var t := bar.create_tween()
		t.tween_property(bar, "position:x", 480.0 if i % 2 else -480.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN).set_delay(i * 0.02)
		t.tween_callback(bar.queue_free)


func _setup_combat() -> void:
	for s in _sprites.values():
		s.queue_free()
	_sprites.clear()
	var heroes: Array = []
	var names: Dictionary = JsonUtil.load_dict(GameState.CHARACTERS_PATH).get("characters", {})
	var active := GameState.active_party()
	for id: String in active:
		var stats: Dictionary = GameState.data["members"][id].duplicate()
		var bonus := GameState.equip_bonus(id)
		for k: String in bonus:
			stats[k] = int(stats[k]) + int(bonus[k])
		var hu := Combat.make_unit(id, names.get(id, {}).get("name", id), "hero", stats)
		# Tanks (Galen): "draws_fire" takes every other single-target hit, "counter" hits back.
		hu["draws_fire"] = names.get(id, {}).get("draws_fire", false)
		hu["counter"] = names.get(id, {}).get("counter", false)
		heroes.append(hu)
		hu["char_id"] = id
		hu["level"] = int(stats.get("level", 1))
		_add_sprite(id, id, "hero", FEET_HEROES[clampi(active.size(), 1, 3)][active.find(id)])
	var enemies: Array = []
	var list: Array = encounter.get("enemies", [])
	for i in list.size():
		var def: Dictionary = _enemy_defs[list[i]]
		var uid := "%s_%d" % [list[i], i]
		var u := Combat.make_unit(uid, def["name"], "enemy", def["stats"])
		u["def_id"] = list[i]
		u["immune"] = def.get("immune", [])
		u["char_id"] = def.get("character", list[i])
		enemies.append(u)
		var spot: Vector2 = FEET_BOSS if _is_boss(u) else FEET_ENEMIES[clampi(list.size(), 1, 3)][i % 3]
		_add_sprite(uid, u["char_id"], "enemy", spot, _is_boss(u))
	combat.setup(heroes, enemies)
	_hud.set_heroes(heroes)
	_hud_enemies()
	_refresh_status()


func _is_boss(u: Dictionary) -> bool:
	return u["side"] == "enemy" and not u.has("summoner") and (encounter.get("boss", false) or u.get("def_id", "") in BIG)


func _add_sprite(uid: String, char_id: String, side: String, feet: Vector2, boss := false) -> void:
	var s := BattleSprite.new().setup(char_id, side, boss, feet)
	_field.add_child(s)
	_sprites[uid] = s


var _plates := {}   # enemy uid -> what the HUD shows for it


func _hud_enemies() -> void:
	var list: Array = []
	for u in combat.side("enemy", false):
		var plate: Dictionary = _plates.get(u["id"], {})
		if plate.is_empty() or plate["unit"] != u or plate["sprite"] != _sprites[u["id"]]:
			plate = {"unit": u, "sprite": _sprites[u["id"]], "boss": _is_boss(u)}
			_plates[u["id"]] = plate
		list.append(plate)
	_hud.set_enemies(list)


# --- Hits and effects (none of these are waited on) ---------------------------

## Shows one hit landing: number, sparks, recoil, shake and rumble.
func _show_hit(target: Dictionary, dmg: int, look: String, judgement := "miss") -> void:
	var s: BattleSprite = _sprites[target["id"]]
	var hero: bool = target["side"] == "hero"
	if dmg <= 0:
		s.dodge()
		Audio.sfx("dodge", 0.05)
		_fx.number(s.top() + Vector2(0, 14), "Dodge!", Color("#82e8ff"))
		return
	Audio.sfx("hurt" if hero else "hit", 0.08)
	if look != "hit":
		Audio.sfx(look, 0.05)
	var share := float(dmg) / float(target["max_hp"])
	var power := clampf(0.6 + share * 2.0 + (0.5 if judgement == "perfect" else 0.0), 0.6, 2.0)
	_fx.burst(s.middle(), look, power)
	var color := Color("#ff8a5c") if hero else (Color("#ffe582") if judgement == "perfect" else Color.WHITE)
	_fx.number(s.middle() - Vector2(0, 8), str(dmg), color, judgement == "perfect" or share > 0.3)
	s.hit(power)
	shake(2.0 + 4.0 * power if judgement == "perfect" or hero else 1.5 * power)
	if hero and _hud.cards.has(target["id"]):
		_hud.cards[target["id"]].shake()
	_refresh_status()
	if target["hp"] <= 0:
		_show_fall(target["id"])


func _show_heal(target: Dictionary, amount: int, mp := false) -> void:
	var s: BattleSprite = _sprites[target["id"]]
	_fx.burst(s.middle(), "heal")
	Audio.sfx("heal")
	_fx.number(s.middle(), "+%d%s" % [amount, " MP" if mp else ""], Color("#82e8ff") if mp else Color("#9ff0a0"))
	_refresh_status()


func _show_fall(uid: String) -> void:
	var s: BattleSprite = _sprites[uid]
	if not s.down:
		s.fall()
		Audio.sfx("enemy_fall" if s.side == "enemy" else "hero_fall")
		if s.side == "enemy":
			_fx.motes(s.middle(), s.height * 0.35)


func shake(power: float) -> void:
	_shake = maxf(_shake, power)
	if GameState.setting("rumble") and not Input.get_connected_joypads().is_empty():
		Input.start_joy_vibration(0, clampf(power / 14.0, 0.0, 1.0), clampf(power / 10.0, 0.0, 1.0), 0.15)


# --- Turn loop ---------------------------------------------------------------

func _run() -> void:
	_setup_combat()
	await _say("%s appeared!" % ", ".join(combat.side("enemy").map(func(u: Dictionary) -> String: return u["name"])))
	while true:
		var first := "enemy" if combat.round_number == 0 and encounter.get("enemy_first", false) else ""
		combat.begin_round(first)
		while true:
			var u := combat.next_actor()
			if u.is_empty():
				break
			_hud.actor_id = u["id"]
			_acting = u
			_refresh_status()
			if u["side"] == "hero":
				var escaped: bool = await _hero_turn(u)
				if escaped:
					_end("escape")
					return
			else:
				await _enemy_turn(u)
			if u["hp"] > 0 and Combat.has_status(u, "poison"):
				# Poison (Chapter 4): 6% of max HP after each of the unit's own actions.
				var pdmg := Combat.poison_damage(u)
				u["hp"] = maxi(0, int(u["hp"]) - pdmg)
				_log("%s poison %d" % [u["id"], pdmg])
				_show_hit(u, pdmg, "poison")
				await _say("%s takes %d poison damage." % [u["name"], pdmg])
			Combat.tick_status(u)
			_acting = {}
			_hud.actor_id = ""
			_refresh_status()
			for e in combat.side("enemy"):
				await _check_phase(e)
			for e in combat.side("enemy"):
				if e.has("summoner") and combat.unit(e["summoner"])["hp"] <= 0:
					e["hp"] = 0
					_show_fall(e["id"])
					await _say("The %s flutters away." % e["name"])
			var result := combat.outcome()
			if _story_end_reached():
				result = "win"
			if result == "win":
				await _win()
				return
			if result == "lose":
				await _lose()
				_phase.clear()
				_setup_combat()
				await _say("Try again!")
				break


func _hero_turn(u: Dictionary) -> bool:
	while true:
		_tutorial_hint(u["id"] + "_turn")
		var fogged := Combat.has_status(u, "fog")
		if fogged:
			_hud.hint("Memory Fog: %s can't remember any skills this turn." % u["name"])
		var items := [
			{"text": "Attack", "enabled": true, "value": "attack", "detail": "A plain hit. Press A as the ring closes for more damage."},
			{"text": "Skill", "enabled": not fogged and _can_afford_a_skill(u), "value": "skill", "detail": "Stronger moves that cost MP."},
			{"text": "Guard", "enabled": true, "value": "guard", "detail": "Halves damage until your next turn. +%d MP." % Combat.GUARD_MP},
			{"text": "Item", "enabled": true, "value": "item", "detail": "Use something from the bag."},
		]
		for tid: String in _team:
			var t: Dictionary = _team[tid]
			if t.has("requires_flag") and not GameState.get_flag(t["requires_flag"]):
				continue
			if u["id"] in t["users"] and t["users"].all(func(id: String) -> bool: return not combat.unit(id).is_empty()):
				var team_ok: bool = combat.can_team(t["users"], int(t["mp_each"])) and not (t["users"] as Array).any(func(id: String) -> bool: return Combat.has_status(combat.unit(id), "fog"))
				items.insert(2, {"text": t.get("short", "Team"), "enabled": team_ok, "value": "team:" + tid, "detail": "%s: both heroes act together. %d MP each." % [t["name"], int(t["mp_each"])]})
		if encounter.get("can_escape", true):
			items.append({"text": "Run", "enabled": true, "value": "run", "detail": "Leave the fight."})
		var cmd: Variant = await _choose("%s's turn" % u["name"], items, false)
		if str(cmd).begins_with("team:"):
			var tdef: Dictionary = _team[str(cmd).trim_prefix("team:")]
			if tdef.get("kind", "") == "support":
				await _team_support(tdef)
			else:
				await _team_attack(tdef)
			return false
		match cmd:
			"attack":
				await _attack(u, "physical", 1.0, "%s attacks!" % u["name"])
				return false
			"skill":
				var opts := []
				for sid: String in _skills:
					var sk: Dictionary = _skills[sid]
					if sk["user"] == u["id"] and (not sk.has("requires_flag") or GameState.get_flag(sk["requires_flag"])):
						opts.append({"text": sk["name"], "right": "%d MP" % int(sk["mp"]), "enabled": u["mp"] >= int(sk["mp"]), "value": sid, "detail": sk.get("text", "")})
				var sid: Variant = await _choose("Skill", opts, true)
				if sid == null:
					continue
				var sk: Dictionary = _skills[sid]
				combat.spend_mp(u, int(sk["mp"]))
				if sk["kind"] == "heal":
					await _heal(u, sk)
				elif sk.get("target", "one") == "all":
					await _attack_all(u, sk["kind"], float(sk["mult"]), "%s uses %s!" % [u["name"], sk["name"]], sk.get("fx", "hit"))
				else:
					await _attack(u, sk["kind"], float(sk["mult"]), "%s uses %s!" % [u["name"], sk["name"]], sk.get("fx", "hit"))
				return false
			"guard":
				combat.spend_token(u)
				combat.guard(u)
				Audio.sfx("guard")
				await _say("%s guards. (+%d MP)" % [u["name"], Combat.GUARD_MP])
				return false
			"item":
				var defs := GameState.item_defs()
				var opts := []
				for iid: String in GameState.data["inventory"]:
					if defs.get(iid, {}).has("heal_hp") or defs.get(iid, {}).has("heal_mp"):
						opts.append({"text": defs[iid]["name"], "right": "x%d" % GameState.item_count(iid), "icon": Assets.item_icon(iid), "enabled": true, "value": iid, "detail": defs[iid].get("text", "")})
				if opts.is_empty():
					await _say("No items to use.")
					continue
				var iid: Variant = await _choose("Item", opts, true)
				if iid == null:
					continue
				var hp := int(defs[iid].get("heal_hp", 0))
				var mp := int(defs[iid].get("heal_mp", 0))
				var target := _lowest_hp_hero() if hp > 0 else _lowest_mp_hero()
				if not GameState.add_item(iid, -1):
					continue
				combat.spend_token(u)
				var healed := combat.heal(target, hp)
				var before: int = target["mp"]
				target["mp"] = mini(target["max_mp"], before + mp)
				var parts: Array[String] = []
				if hp > 0:
					_show_heal(target, healed)
					parts.append("%d HP" % healed)
				if mp > 0:
					_show_heal(target, target["mp"] - before, true)
					parts.append("%d MP" % (target["mp"] - before))
				await _say("%s recovers %s!" % [target["name"], " and ".join(parts)])
				return false
			"run":
				combat.spend_token(u)
				Audio.sfx("run")
				await _say("Reno and Lumi ran away!")
				return true
	return false


## With more than one enemy standing, the player picks who to hit.
func _pick_target() -> Dictionary:
	var foes := combat.side("enemy")
	if foes.size() == 1:
		return foes[0]
	var opts := []
	for e in foes:
		opts.append({"text": e["name"], "right": "%d/%d" % [e["hp"], e["max_hp"]], "enabled": true, "value": e["id"]})
	var id: Variant = await _choose("Target", opts, false)
	return combat.unit(str(id))


func _attack(u: Dictionary, kind: String, mult: float, text: String, look := "hit") -> void:
	var target: Dictionary = await _pick_target()
	combat.spend_token(u)
	_hud.message(text)
	_tutorial_hint("cue_attack")
	var judgement: String = await _cue(target["id"], u["id"], kind == "physical")
	var dmg := combat.hit(u, target, kind, mult, judgement)
	_show_hit(target, dmg, look, judgement)
	_log("%s -> %s %s %d" % [u["id"], target["id"], judgement, dmg])
	await _say("%s takes %d damage.%s" % [target["name"], dmg, " (It's guarding.)" if target["guarding"] else ""])


## Healing skills (Maris): MAG x mult HP to the weakest ally, or to everyone
## standing with target "all". No timing cue: healing always lands in full.
func _heal(u: Dictionary, sk: Dictionary) -> void:
	combat.spend_token(u)
	var allies := combat.side("hero")
	var targets: Array = allies
	if sk.get("target", "one") != "all":
		allies.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["hp"]) / a["max_hp"] < float(b["hp"]) / b["max_hp"])
		targets = [allies[0]]
	var amount := roundi(float(u["mag"]) * float(sk["mult"]))
	var parts: PackedStringArray = []
	for t: Dictionary in targets:
		var before := int(t["hp"])
		t["hp"] = mini(int(t["max_hp"]), before + amount)
		parts.append("%s +%d" % [t["name"], int(t["hp"]) - before])
		_log("%s heal %s %d" % [u["id"], t["id"], int(t["hp"]) - before])
		_show_heal(t, int(t["hp"]) - before)
	await _say("%s uses %s! %s HP." % [u["name"], sk["name"], ", ".join(parts)])


## Area skills (Ripple Echo): one cue, every standing enemy is hit.
func _attack_all(u: Dictionary, kind: String, mult: float, text: String, look := "hit") -> void:
	combat.spend_token(u)
	var foes := combat.side("enemy")
	_hud.message(text)
	var judgement: String = await _cue(foes[foes.size() / 2]["id"], u["id"], false)
	var parts: PackedStringArray = []
	for t in foes:
		var dmg := combat.hit(u, t, kind, mult, judgement)
		_log("%s -> %s %s %d (all)" % [u["id"], t["id"], judgement, dmg])
		_show_hit(t, dmg, look, judgement)
		parts.append("%s takes %d" % [t["name"], dmg])
	await _say("%s." % ", ".join(parts))


func _team_attack(t: Dictionary) -> void:
	var users: Array = t["users"]
	var target: Dictionary = await _pick_target()
	combat.pay_team(users, int(t["mp_each"]))
	_refresh_status()
	await _cut_in(t)
	var judgements: Array[String] = []
	for i in int(t["cues"]):
		_hud.message("%s! (%d/%d)" % [t["name"], i + 1, int(t["cues"])])
		judgements.append(await _cue(target["id"], users[i % users.size()], true))
		_fx.burst(_sprites[target["id"]].middle(), "cyclone", 1.0 if judgements[-1] == "miss" else 1.6)
		Audio.sfx("cyclone", 0.05, 0.9 + 0.12 * i)
		_sprites[target["id"]].hit(0.6)
		shake(4.0)
	var dmg := combat.team_hit(users, target, float(t["mult"]), judgements)
	_log("team %s %s %d" % [",".join(users), ",".join(judgements), dmg])
	_show_hit(target, dmg, "cyclone", "perfect" if not "miss" in judgements else "good")
	await _say("%s! %d damage!" % [t["name"], dmg])


## Guardian Bloom: both heroes' turns, two cues. Shielded always applies;
## the heal is 15% of each hero's max HP, or 10% if a cue was missed.
func _team_support(t: Dictionary) -> void:
	var users: Array = t["users"]
	combat.pay_team(users, int(t["mp_each"]))
	_refresh_status()
	await _cut_in(t)
	var judgements: Array[String] = []
	for i in int(t["cues"]):
		_hud.message("%s! (%d/%d)" % [t["name"], i + 1, int(t["cues"])])
		var who: String = users[i % users.size()]
		judgements.append(await _cue(who, who, false))
	Audio.sfx("shield")
	var pct := float(t.get("heal_pct_miss", 10)) if "miss" in judgements else float(t.get("heal_pct", 15))
	var parts: PackedStringArray = []
	for h in combat.side("hero"):
		Combat.add_status(h, t.get("applies", "shielded"), int(t.get("turns", 2)), true)
		var healed := combat.heal(h, roundi(h["max_hp"] * pct / 100.0))
		_show_heal(h, healed)
		parts.append("%s +%d HP" % [h["name"], healed])
	_log("bloom %s %d%%" % [",".join(judgements), int(pct)])
	await _say("%s! Shielded. %s" % [t["name"], ", ".join(parts)])


func _cut_in(t: Dictionary) -> void:
	Audio.sfx("cut_in")
	var cut := CutIn.new()
	add_child(cut)
	await cut.play(_team.find_key(t), t["name"], t["users"], 1.3 / speed)


## Story bosses end at a threshold instead of being knocked out.
func _story_end_reached() -> bool:
	for e in combat.side("enemy"):
		var def: Dictionary = _enemy_defs.get(e.get("def_id", ""), {})
		if def.has("end_below") and float(e["hp"]) / e["max_hp"] <= float(def["end_below"]):
			return true
	return false


## Bosses change attacks as their HP drops (phases in enemies.json).
func _current_attacks(u: Dictionary) -> Array:
	var def: Dictionary = _enemy_defs[u["def_id"]]
	if not def.has("phases"):
		return def["attacks"]
	var share := float(u["hp"]) / float(u["max_hp"])
	var phases: Array = def["phases"]
	var idx := phases.size() - 1
	for i in phases.size():
		if share > float(phases[i]["above"]):
			idx = i
			break
	return phases[idx]["attacks"]


func _current_phase(u: Dictionary) -> Dictionary:
	var def: Dictionary = _enemy_defs[u["def_id"]]
	if not def.has("phases"):
		return {}
	var share := float(u["hp"]) / float(u["max_hp"])
	var phases: Array = def["phases"]
	for i in phases.size():
		if share > float(phases[i]["above"]):
			return phases[i]
	return phases[phases.size() - 1]


func _check_phase(u: Dictionary) -> void:
	var def: Dictionary = _enemy_defs.get(u.get("def_id", ""), {})
	if not def.has("phases") or u["hp"] <= 0:
		return
	var share := float(u["hp"]) / float(u["max_hp"])
	var phases: Array = def["phases"]
	var idx := phases.size() - 1
	for i in phases.size():
		if share > float(phases[i]["above"]):
			idx = i
			break
	if idx <= int(_phase.get(u["id"], 0)):
		return
	_phase[u["id"]] = idx
	u["turn_in_phase"] = 0
	u.erase("charging")
	var ph: Dictionary = phases[idx]
	_log("phase %d" % idx)
	Audio.sfx("phase")
	_sprites[u["id"]].stop_charging()
	_sprites[u["id"]].flash(Color("#e43636"), 0.5)
	_fx.burst(_sprites[u["id"]].middle(), "dark", 2.0)
	shake(7.0)
	if ph.has("enter_text"):
		await _say(ph["enter_text"])
	if ph.has("teach_flag"):
		GameState.set_flag(ph["teach_flag"])
	if ph.has("ensure_mp"):
		# The first team skill must be possible: top both heroes up to its cost.
		for h in combat.side("hero"):
			h["mp"] = maxi(int(h["mp"]), int(ph["ensure_mp"]))
		_refresh_status()
	if ph.get("hint", "") == "cyclone":
		_hud.hint("Choose Team: Spirit Cyclone uses both heroes' turns. Press A on all three rings!")


func _enemy_turn(u: Dictionary) -> void:
	combat.spend_token(u)
	var ph := _current_phase(u)
	if ph.has("summon") and not _has_summon(u):
		await _summon(u, ph["summon"])
		return
	var atk: Dictionary
	if u.has("charging"):
		atk = u["charging"]
		u.erase("charging")
		_sprites[u["id"]].stop_charging()
	else:
		var attacks := _current_attacks(u)
		# Moves cycle in order, starting again whenever a new phase begins,
		# so a phase's opening move (Final Stop's warning) always comes first.
		var n := int(u.get("turn_in_phase", 0))
		u["turn_in_phase"] = n + 1
		atk = attacks[(n + int(u.get("offset", 0))) % attacks.size()]
		if atk.get("telegraph", false):
			# Telegraphed: announced now, lands on its next turn. Guard or dodge it.
			u["charging"] = atk
			_sprites[u["id"]].charging = true
			Audio.sfx("charge")
			_log("%s telegraph %s" % [u["id"], atk["name"]])
			await _say(atk.get("telegraph_text", "%s is getting ready to use %s!" % [u["name"], atk["name"]]))
			return
	if atk.get("guard", false):
		combat.guard(u)
		Audio.sfx("guard", 0.0, 0.8)
		_refresh_status()
		_log("%s guard" % u["id"])
		await _say("%s uses %s! It braces itself." % [u["name"], atk["name"]])
		return
	if atk.get("support", "") == "haste":
		for e in combat.side("enemy"):
			if e != u:
				e["haste"] = true
		Audio.sfx("status", 0.0, 1.3)
		_log("%s haste" % u["id"])
		await _say("%s uses %s! Its friends will move first next round." % [u["name"], atk["name"]])
		return
	var heroes := combat.side("hero")
	var targets: Array = heroes if atk.get("target", "one") == "all" else [heroes[(combat.round_number - 1) % heroes.size()]]
	if targets.size() == 1 and combat.round_number % 2 == 0:
		for h: Dictionary in heroes:
			if h.get("draws_fire", false):
				targets = [h]
	var aim: Dictionary = targets[0]
	_hud.message("%s uses %s%s!" % [u["name"], atk["name"], "" if targets.size() > 1 else " on " + aim["name"]])
	if atk.get("kind", "") == "status":
		var landed := Combat.add_status(aim, atk["applies"], int(atk.get("turns", 1)))
		Audio.sfx("status")
		_fx.burst(_sprites[aim["id"]].middle(), "dark")
		_refresh_status()
		_log("%s -> %s status %s" % [u["id"], aim["id"], atk["applies"]])
		await _say("%s %s" % [aim["name"], STATUS_TEXT.get(atk["applies"], "is affected!") if landed else "isn't affected."])
		return
	_tutorial_hint("cue_dodge")
	var judgement: String = await _cue(aim["id"], u["id"], atk["kind"] == "physical" and targets.size() == 1)
	var parts: PackedStringArray = []
	for target: Dictionary in targets:
		var dmg := combat.hit(u, target, atk["kind"], float(atk["mult"]), "miss", judgement)
		_log("%s -> %s dodge:%s %d" % [u["id"], target["id"], judgement, dmg])
		parts.append("%s dodged" % target["name"] if dmg == 0 else "%s takes %d" % [target["name"], dmg])
		_show_hit(target, dmg, "hit" if atk["kind"] == "physical" else "dark")
		if target["hp"] > 0 and dmg > 0 and atk.has("applies") and Combat.add_status(target, atk["applies"], int(atk.get("turns", 1))):
			parts.append("%s %s" % [target["name"], STATUS_TEXT.get(atk["applies"], "")])
		if target["hp"] > 0 and target.get("counter", false) and atk["kind"] == "physical" and u["hp"] > 0:
			var cdmg := combat.hit(target, u, "physical", COUNTER_MULT, "miss")
			_log("%s counter %s %d" % [target["id"], u["id"], cdmg])
			parts.append("%s counters for %d" % [target["name"], cdmg])
			_show_hit(u, cdmg, "stone")
			if u["hp"] <= 0:
				break
	await _say(("Half dodged! " if judgement == "good" else "") + ", ".join(parts) + ".")


## Skill is greyed out when every skill costs more MP than the unit has.
func _can_afford_a_skill(u: Dictionary) -> bool:
	for sid: String in _skills:
		var sk: Dictionary = _skills[sid]
		if sk["user"] == u["id"] and (not sk.has("requires_flag") or GameState.get_flag(sk["requires_flag"])) and u["mp"] >= int(sk["mp"]):
			return true
	return false


## Galen hits back at physical attackers for this much of a normal hit.
const COUNTER_MULT := 0.6

const STATUS_TEXT := {
	"poison": "is poisoned!",
	"slow": "is slowed!",
	"fog": "forgets their skills for a turn!",
	"shielded": "is shielded!",
	"soaked": "is soaked! (DEF down)",
}


func _has_summon(u: Dictionary) -> bool:
	for e in combat.side("enemy"):
		if e.get("summoner", "") == u["id"]:
			return true
	return false


## Boss phase summons: one at a time, worth no XP (no farming).
func _summon(u: Dictionary, def_id: String) -> void:
	var def: Dictionary = _enemy_defs[def_id]
	var uid := "%s_s%d" % [def_id, combat.round_number]
	var m := Combat.make_unit(uid, def["name"], "enemy", def["stats"])
	m["def_id"] = def_id
	m["char_id"] = def.get("character", def_id)
	m["summoner"] = u["id"]
	m["no_xp"] = true
	m["token"] = false
	m["offset"] = 1
	combat.units.append(m)
	if _sprites.has(uid):
		_sprites[uid].queue_free()
	_add_sprite(uid, m["char_id"], "enemy", FEET_SUMMON)
	_sprites[uid].appear()
	Audio.sfx("summon")
	_fx.burst(_sprites[uid].middle(), "dark")
	_hud_enemies()
	_log("%s summon %s" % [u["id"], def_id])
	await _say("%s calls a %s!" % [u["name"], def["name"]])
	_refresh_status()


func _lowest_hp_hero() -> Dictionary:
	var best: Dictionary = {}
	for h in combat.side("hero"):
		if best.is_empty() or float(h["hp"]) / h["max_hp"] < float(best["hp"]) / best["max_hp"]:
			best = h
	return best


func _lowest_mp_hero() -> Dictionary:
	var best: Dictionary = {}
	for h in combat.side("hero"):
		if best.is_empty() or float(h["mp"]) / max(1, h["max_mp"]) < float(best["mp"]) / max(1, best["max_mp"]):
			best = h
	return best


func _win() -> void:
	Audio.battle_result("victory")
	for h in combat.side("hero"):
		_sprites[h["id"]].hop()
	var xp := 0
	for e in combat.side("enemy", false):
		if not e.get("no_xp", false):
			xp += int(_enemy_defs[e["def_id"]].get("xp", 0))
	await _say("Victory! Gained %d XP." % xp, true)
	var ups: Array[String] = []
	for id: String in GameState.party():
		var m: Dictionary = GameState.data["members"][id]
		ups.append_array(GameState.gain_xp(id, xp))
		# Prologue rule (working proposal): HP and MP refill after each battle.
		m["hp"] = m["max_hp"]
		m["mp"] = m["max_mp"]
	for line in ups:
		Audio.sfx("level_up")
		await _say(line, true)
	for k: String in encounter.get("win_key_items", []):
		GameState.add_key_item(k)
	for f: String in encounter.get("win_flags", []):
		GameState.set_flag(f)
	_end("win")


func _lose() -> void:
	Audio.battle_result("defeat")
	await _say("Reno and Lumi are worn out...", true)
	GameState.load_from_dict(snapshot)
	_log("retry")
	Audio.start_battle(encounter_id, encounter.get("boss", false))


func _end(result: String) -> void:
	InputManager.pop_mode(InputManager.Mode.BATTLE)
	Audio.end_battle()
	ended.emit(result)
	queue_free()


# --- Timing cues -------------------------------------------------------------

## Moves the attacker toward the target and shows the ring over it. Resolves on
## the first press (one input per cue) or when the window has passed.
## close: run in for a physical hit; otherwise step forward and cast.
func _cue(target_id: String, attacker_id: String, close: bool) -> String:
	var attacker: BattleSprite = _sprites[attacker_id]
	var target: BattleSprite = _sprites[target_id]
	var t := attacker.lunge(target.home, close, 0.3 / speed) if attacker != target else null
	Audio.sfx("swing" if close else "cast", 0.06)
	if auto_judge != "":
		if t:
			await t.finished
		else:
			await get_tree().create_timer(0.2 / speed).timeout
		_cue_result = auto_judge
	else:
		_ring.position = target.middle().round()
		_ring.window = float(GameState.setting("timing_window_scale"))
		_ring.progress = 0.0
		_ring.visible = true
		_cue_time_us = Time.get_ticks_usec() + int(CUE_LEAD_MS * 1000.0)
		_cue_active = true
		Audio.sfx("cue")
		_cue_result = await _cue_done
		_ring.visible = false
	_hud.banner(_cue_result)
	if _cue_result in ["perfect", "good"]:
		Audio.sfx(_cue_result)
	attacker.go_home(0.2 / speed)
	return _cue_result


func _resolve_cue(press_us: int) -> void:
	if not _cue_active:
		return
	_cue_active = false
	var scale := float(GameState.setting("timing_window_scale"))
	_cue_done.emit(Combat.judge((press_us - _cue_time_us) / 1000.0, scale))


# --- Menus and messages ------------------------------------------------------

func _choose(title: String, items: Array, can_back: bool) -> Variant:
	_menu_items = items
	_menu_index = 0
	while _menu_index < items.size() and not items[_menu_index]["enabled"]:
		_menu_index += 1
	if _menu_index >= items.size():
		_menu_index = 0
	_menu_title = title
	_menu_open = true
	_menu_back_allowed = can_back
	_refresh_menu()
	var v: Variant = await _menu_done
	_menu_open = false
	_hud.close_menu()
	return v


var _menu_back_allowed := false
var _acting: Dictionary = {}   # whose turn it is


func _refresh_menu() -> void:
	_hud.open_menu(_menu_items, _menu_index)
	var it: Dictionary = _menu_items[_menu_index]
	_hud.message("%s   %s" % [_menu_title, it.get("detail", "")])
	_hud.target_id = it["value"] if _menu_title == "Target" else ""


func _say(text: String, wait_confirm := false) -> void:
	_hud.message(text)
	if wait_confirm and auto_judge == "":
		await _confirmed
	else:
		await get_tree().create_timer(0.7 / speed).timeout


func _tutorial_hint(key: String) -> void:
	if not encounter.get("tutorial", false):
		_hud.hint("")
		return
	var hints := {
		"reno_turn": "Tutorial: choose Attack.",
		"cue_attack": "Press A just as the ring closes for a stronger hit!",
		"cue_dodge": "Watch out! Press A as the ring closes to dodge.",
		"lumi_turn": "Tutorial: try Lumi's Echo Spark under Skill.",
	}
	_hud.hint(hints.get(key, "") if not _hints_shown.has(key) else "")
	_hints_shown[key] = true


func _refresh_status() -> void:
	var order: Array = combat.upcoming()
	if not _acting.is_empty() and _acting["hp"] > 0:
		order.push_front(_acting)
	_hud.refresh(combat.side("hero", false), order)


func _log(s: String) -> void:
	battle_log.append(s)


func _process(delta: float) -> void:
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 24.0)
		var k := _shake * float(GameState.setting("screen_shake"))
		_world.position = (Vector2(randf_range(-k, k), randf_range(-k, k)) * 0.7).clampf(-8.0, 8.0).round()
	var mode := InputManager.Mode.BATTLE
	if _cue_active:
		_ring.progress = 1.0 - (_cue_time_us - Time.get_ticks_usec()) / (CUE_LEAD_MS * 1000.0)
		if GameState.setting("auto_timing"):
			if Time.get_ticks_usec() >= _cue_time_us:
				_cue_active = false
				_cue_done.emit("good")
		elif InputManager.just_pressed("confirm", mode):
			_resolve_cue(Time.get_ticks_usec())
		elif Time.get_ticks_usec() > _cue_time_us + int(Combat.GOOD_MS * 1000.0 * float(GameState.setting("timing_window_scale"))):
			_resolve_cue(Time.get_ticks_usec())
		return
	if _menu_open:
		if InputManager.just_pressed("menu", mode):
			_options.open()
		elif InputManager.just_pressed("move_down", mode) or _menu_title == "Target" and InputManager.just_pressed("move_right", mode):
			_move_menu(1)
		elif InputManager.just_pressed("move_up", mode) or _menu_title == "Target" and InputManager.just_pressed("move_left", mode):
			_move_menu(-1)
		elif InputManager.just_pressed("confirm", mode):
			var it: Dictionary = _menu_items[_menu_index]
			if it["enabled"]:
				Audio.sfx("ui_confirm")
				_menu_done.emit(it["value"])
			else:
				Audio.sfx("ui_error")
		elif _menu_back_allowed and InputManager.just_pressed("cancel", mode):
			Audio.sfx("ui_cancel")
			_menu_done.emit(null)
		return
	if InputManager.just_pressed("confirm", mode):
		_confirmed.emit()


func _move_menu(step: int) -> void:
	Audio.sfx("ui_move")
	for i in _menu_items.size():
		_menu_index = (_menu_index + step + _menu_items.size()) % _menu_items.size()
		if _menu_items[_menu_index]["enabled"]:
			break
	_refresh_menu()
