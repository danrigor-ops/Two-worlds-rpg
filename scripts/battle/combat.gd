class_name Combat
extends RefCounted
## Turn-based combat rules, kept free of any visuals so they can be tested.
##
## Each round every living unit gets one action token. Units act in order of
## SPD (highest first), ties broken by id. Damage is deterministic:
##   physical base = max(1, 2*ATK - DEF), magical base = max(1, 2*MAG - RES)
##   base x skill multiplier x timing multiplier x guard/dodge, rounded once,
##   at least 1 when a hit lands.
## Timed hits: Perfect within 80 ms of the cue = 1.5x, Good within 180 ms = 1.2x.
## Prototype numbers from the handover, not balanced.

const PERFECT_MS := 80.0
const GOOD_MS := 180.0
const MULT := {"perfect": 1.5, "good": 1.2, "miss": 1.0}
const DODGE_MULT := {"perfect": 0.0, "good": 0.5, "miss": 1.0}
const GUARD_MULT := 0.5
const GUARD_MP := 2
## Statuses (04): slow = SPD x0.7, shielded = damage x0.7, fog = Skill sealed,
## soaked = DEF x0.7 against physical hits.
const SLOW_MULT := 0.7
const SHIELD_MULT := 0.7
const SOAK_MULT := 0.7   # Soaked (Chapter 2): DEF x0.7

var units: Array[Dictionary] = []
var round_number := 0
var _queue: Array[Dictionary] = []


## Perfect, good or miss, from how far (ms) the press was from the cue.
## scale > 1 widens both windows (accessibility setting).
static func judge(delta_ms: float, scale := 1.0) -> String:
	var d := absf(delta_ms)
	if d <= PERFECT_MS * scale:
		return "perfect"
	if d <= GOOD_MS * scale:
		return "good"
	return "miss"


static func base_damage(kind: String, attacker: Dictionary, defender: Dictionary) -> int:
	if kind == "magical":
		return maxi(1, 2 * int(attacker["mag"]) - int(defender["res"]))
	var def := float(defender["def"]) * (SOAK_MULT if defender.has("status") and has_status(defender, "soaked") else 1.0)
	return maxi(1, 2 * int(attacker["atk"]) - roundi(def))


## One rounding at the end. defense_mult covers guard and dodges.
static func final_damage(base: int, skill_mult: float, timing_mult: float, defense_mult: float) -> int:
	if defense_mult <= 0.0:
		return 0
	return maxi(1, roundi(base * skill_mult * timing_mult * defense_mult))


static func make_unit(id: String, name: String, side: String, stats: Dictionary) -> Dictionary:
	var u := {
		"id": id, "name": name, "side": side,
		"max_hp": int(stats["max_hp"]), "hp": int(stats.get("hp", stats["max_hp"])),
		"max_mp": int(stats.get("max_mp", 0)), "mp": int(stats.get("mp", stats.get("max_mp", 0))),
		"guarding": false, "token": false, "status": {}, "haste": false, "immune": [],
	}
	for k in ["atk", "def", "mag", "res", "spd"]:
		u[k] = int(stats[k])
	return u


func setup(heroes: Array, enemies: Array) -> void:
	units.clear()
	units.append_array(heroes)
	units.append_array(enemies)
	round_number = 0


func unit(id: String) -> Dictionary:
	for u in units:
		if u["id"] == id:
			return u
	return {}


func side(s: String, alive_only := true) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for u in units:
		if u["side"] == s and (not alive_only or u["hp"] > 0):
			out.append(u)
	return out


## Gives every living unit a token and fixes this round's order.
## first_side ("enemy" or "hero") acts before the other side this round,
## for ambushes and scripted tutorial openings.
func begin_round(first_side := "") -> Array[String]:
	round_number += 1
	_queue.clear()
	for u in units:
		u["token"] = u["hp"] > 0
		if u["token"]:
			_queue.append(u)
	_queue.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if first_side != "" and a["side"] != b["side"]:
			return a["side"] == first_side
		if a["haste"] != b["haste"]:
			return a["haste"]
		var sa := speed(a)
		var sb := speed(b)
		return sa > sb if sa != sb else a["id"] < b["id"])
	for u in units:
		u["haste"] = false
	var ids: Array[String] = []
	for u in _queue:
		ids.append(u["id"])
	return ids


## The next unit that still has a token, or {} when the round is over.
## Starting a turn ends that unit's guard.
func next_actor() -> Dictionary:
	while not _queue.is_empty():
		var u: Dictionary = _queue.pop_front()
		if u["token"] and u["hp"] > 0:
			u["guarding"] = false
			return u
	return {}


## Who still acts this round, in order.
func upcoming() -> Array[Dictionary]:
	return _queue.filter(func(u: Dictionary) -> bool: return u["token"] and u["hp"] > 0)


static func speed(u: Dictionary) -> float:
	return float(u["spd"]) * (SLOW_MULT if has_status(u, "slow") else 1.0)


static func has_status(u: Dictionary, name: String) -> bool:
	return int(u["status"].get(name, 0)) > 0


## Returns false if the unit is immune.
## self_applied: put on during the unit's own turn (Guardian Bloom), so the
## countdown at the end of that same turn skips it.
## Poison: 6% of max HP (at least 1) after each of the unit's own actions.
static func poison_damage(u: Dictionary) -> int:
	return maxi(1, int(u["max_hp"]) * 6 / 100)


static func add_status(u: Dictionary, name: String, turns: int, self_applied := false) -> bool:
	if name in u["immune"]:
		return false
	u["status"][name] = maxi(int(u["status"].get(name, 0)), turns)
	if self_applied:
		u.get_or_add("fresh", {})[name] = true
	return true


## Called after a unit's own turn: statuses count down.
static func tick_status(u: Dictionary) -> void:
	var fresh: Dictionary = u.get("fresh", {})
	for k: String in u["status"].keys():
		if fresh.has(k):
			continue
		u["status"][k] = int(u["status"][k]) - 1
		if int(u["status"][k]) <= 0:
			u["status"].erase(k)
	fresh.clear()


func spend_token(u: Dictionary) -> bool:
	if not u["token"]:
		return false
	u["token"] = false
	return true


func spend_mp(u: Dictionary, cost: int) -> bool:
	if u["mp"] < cost:
		return false
	u["mp"] -= cost
	return true


## Applies a hit. timing is the attacker's cue result; dodge is the
## defender's (for enemy attacks on heroes). Returns damage dealt.
func hit(attacker: Dictionary, target: Dictionary, kind: String, skill_mult: float, timing: String, dodge := "miss") -> int:
	var defense: float = DODGE_MULT[dodge]
	if target["guarding"]:
		defense *= GUARD_MULT
	if has_status(target, "shielded"):
		defense *= SHIELD_MULT
	var dmg := final_damage(base_damage(kind, attacker, target), skill_mult, MULT[timing], defense)
	target["hp"] = maxi(0, int(target["hp"]) - dmg)
	return dmg


func guard(u: Dictionary) -> void:
	u["guarding"] = true
	u["mp"] = mini(u["max_mp"], u["mp"] + GUARD_MP)


func heal(u: Dictionary, amount: int) -> int:
	var before: int = u["hp"]
	u["hp"] = mini(u["max_hp"], before + amount)
	return u["hp"] - before


func outcome() -> String:
	if side("enemy").is_empty():
		return "win"
	if side("hero").is_empty():
		return "lose"
	return ""


## A team skill can be used only if every user is alive, still has their
## action token this round, and has the MP.
func can_team(user_ids: Array, mp_each: int) -> bool:
	for id: String in user_ids:
		var u := unit(id)
		if u.is_empty() or u["hp"] <= 0 or not u["token"] or u["mp"] < mp_each:
			return false
	return true


## Pays for a team skill once: every user's token and MP.
func pay_team(user_ids: Array, mp_each: int) -> bool:
	if not can_team(user_ids, mp_each):
		return false
	for id: String in user_ids:
		var u := unit(id)
		u["token"] = false
		u["mp"] -= mp_each
	return true


## Team damage: each user's base (physical for the first, magical for the
## rest) added together, times the skill multiplier, times the average of the
## cue multipliers. Misses weaken it, but it always lands. One rounding.
static func team_damage(users: Array, target: Dictionary, mult: float, judgements: Array) -> int:
	var base := 0
	for i in users.size():
		base += base_damage("physical" if i == 0 else "magical", users[i], target)
	var timing := 0.0
	for j: String in judgements:
		timing += MULT[j]
	timing /= maxf(1.0, judgements.size())
	var defense := GUARD_MULT if target["guarding"] else 1.0
	return final_damage(base, mult, timing, defense)


func team_hit(user_ids: Array, target: Dictionary, mult: float, judgements: Array) -> int:
	var users: Array = user_ids.map(unit)
	var dmg := team_damage(users, target, mult, judgements)
	target["hp"] = maxi(0, int(target["hp"]) - dmg)
	return dmg
