class_name BattleFx
extends Node2D
## Sparks, leaves, rings and floating numbers over the battlefield.

const LOOKS := {
	"hit": ["#ffffff", "#ffe582", "#f0bc4c"],
	"leaf": ["#7fd858", "#3f9a3a", "#d8f59a"],
	"echo": ["#82e8ff", "#ffffff", "#4f8af0"],
	"spark": ["#fff27a", "#ffffff", "#8fd8ff"],
	"petal": ["#ff9ac8", "#ffe0f0", "#d85a9a"],
	"stone": ["#b8a890", "#7a6a58", "#e8dcc0"],
	"root": ["#8a5a34", "#5fae48", "#c89a5a"],
	"star": ["#ffe582", "#ff8a5c", "#ffffff"],
	"heal": ["#9ff0a0", "#ffffff", "#ffb8d8"],
	"dark": ["#b070e8", "#5a2a98", "#ffb0f0"],
	"poison": ["#a86fd0", "#d8a0ff", "#5f3a88"],
	"cyclone": ["#7fe8a0", "#82e8ff", "#ffffff"],
}

var _bits: Array[Dictionary] = []
var _rings: Array[Dictionary] = []
var _slashes: Array[Dictionary] = []
var _numbers: Array[Dictionary] = []


func burst(at: Vector2, look: String, power := 1.0) -> void:
	var colors: Array = LOOKS.get(look, LOOKS["hit"])
	var count := int(14 * power) + 6
	for i in count:
		var dir := Vector2.from_angle(randf() * TAU)
		var bit := {"at": at + dir * randf_range(0, 8), "v": dir * randf_range(50, 170) * (0.7 + 0.3 * power), "t": 0.0,
			"life": randf_range(0.3, 0.65), "color": Color(colors[i % colors.size()]), "size": randi_range(2, 4), "pull": 240.0, "spin": 0.0}
		match look:
			"leaf", "petal", "cyclone":
				bit["pull"] = 60.0
				bit["life"] = randf_range(0.5, 1.0)
				bit["spin"] = randf_range(6, 12)
			"heal":
				bit["at"] = at + Vector2(randf_range(-24, 24), randf_range(-10, 34))
				bit["v"] = Vector2(0, randf_range(-60, -25))
				bit["pull"] = 0.0
				bit["life"] = randf_range(0.5, 0.9)
			"stone", "root":
				bit["size"] = randi_range(3, 6)
				bit["pull"] = 420.0
			"echo", "dark", "poison":
				bit["pull"] = 0.0
		_bits.append(bit)
	if look in ["echo", "dark", "spark", "cyclone", "heal"]:
		for i in 2:
			_rings.append({"at": at, "t": -0.08 * i, "life": 0.35, "size": 34.0 + 18.0 * power, "color": Color(colors[0])})
	elif look != "poison":
		_slashes.append({"at": at, "t": 0.0, "life": 0.18, "size": 20.0 + 14.0 * power, "angle": randf_range(-0.9, -0.5), "color": Color(colors[0])})
	queue_redraw()


## Light drifting up from something that just fell.
func motes(at: Vector2, spread: float) -> void:
	for i in 26:
		_bits.append({"at": at + Vector2(randf_range(-spread, spread), randf_range(-spread, spread)), "v": Vector2(randf_range(-12, 12), randf_range(-70, -20)),
			"t": -randf() * 0.4, "life": randf_range(0.6, 1.1), "color": Color("#ffe582") if i % 2 else Color.WHITE, "size": 2, "pull": 0.0, "spin": 0.0})


func number(at: Vector2, text: String, color: Color, big := false) -> void:
	# Stack numbers that would land on each other.
	for n in _numbers:
		if n["t"] < 0.35 and absf(n["at"].x - at.x) < 24 and absf(n["at"].y - at.y) < 16:
			at.y -= 18
	_numbers.append({"at": at, "text": text, "color": color, "size": Assets.FONT_SIZE * (2 if big else 1), "t": 0.0})
	queue_redraw()


func _process(delta: float) -> void:
	if _bits.is_empty() and _rings.is_empty() and _slashes.is_empty() and _numbers.is_empty():
		return
	for b in _bits:
		b["t"] += delta
		if b["t"] > 0.0:
			b["v"].y += b["pull"] * delta
			b["at"] += b["v"] * delta
			if b["spin"] > 0.0:
				b["at"].x += sin(b["t"] * b["spin"]) * 40.0 * delta
	for list: Array in [_rings, _slashes, _numbers]:
		for e: Dictionary in list:
			e["t"] += delta
	_bits = _bits.filter(func(b: Dictionary) -> bool: return b["t"] < b["life"])
	_rings = _rings.filter(func(r: Dictionary) -> bool: return r["t"] < r["life"])
	_slashes = _slashes.filter(func(s: Dictionary) -> bool: return s["t"] < s["life"])
	_numbers = _numbers.filter(func(n: Dictionary) -> bool: return n["t"] < 1.0)
	queue_redraw()


func _draw() -> void:
	for r in _rings:
		if r["t"] > 0.0:
			var k: float = r["t"] / r["life"]
			draw_arc(r["at"], lerpf(6.0, r["size"], k), 0, TAU, 28, Color(r["color"], 1.0 - k), 3.0 * (1.0 - k) + 1.0)
	for s in _slashes:
		var k: float = s["t"] / s["life"]
		var d: Vector2 = Vector2.from_angle(s["angle"]) * s["size"]
		var from: Vector2 = s["at"] - d + d * 2.0 * maxf(0.0, k - 0.4)
		var to: Vector2 = s["at"] - d + d * 2.0 * minf(1.0, k * 2.5)
		draw_line(from, to, s["color"], 5.0)
		draw_line(from, to, Color.WHITE, 2.0)
	for b in _bits:
		if b["t"] > 0.0:
			var k: float = b["t"] / b["life"]
			var size := maxf(1.0, roundf(b["size"] * (1.0 - k * 0.6)))
			draw_rect(Rect2((b["at"] as Vector2).round(), Vector2(size, size)), Color(b["color"], 1.0 if k < 0.6 else (1.0 - k) / 0.4))
	for n in _numbers:
		var t: float = n["t"]
		var lift := 26.0 * sin(minf(t / 0.35, 1.0) * PI * 0.5) - 8.0 * clampf((t - 0.2) / 0.2, 0.0, 1.0)
		var fade := clampf((1.0 - t) / 0.25, 0.0, 1.0)
		var w := Assets.font.get_string_size(n["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, n["size"]).x
		var at: Vector2 = (n["at"] - Vector2(w / 2.0, lift)).round()
		at.x = clampf(at.x, 4.0, 476.0 - w)
		at.y = maxf(at.y, 44.0)
		draw_string_outline(Assets.font, at, n["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, n["size"], 6, Color(Assets.UI_INK, fade))
		draw_string(Assets.font, at, n["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, n["size"], Color(n["color"], fade))
