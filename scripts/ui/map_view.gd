class_name MapView
extends Control
## The Malaya 1963 map in the pause menu. Shows the places reached so far and
## slides to the selected one.

## [map id prefix, name, spot on world_map.png, flag that reveals it, what to say]
const PLACES := [
	["KA", "Kampung Akar", Vector2(115, 156), "", "Home. The spirit village in the roots of the great tree."],
	["SM", "Sungai Melor", Vector2(248, 172), "chapter_01_unlocked", "The first human village, just past the Forbidden Gate."],
	["BS", "Bandar Senja", Vector2(381, 107), "ch01_arrived_bandar_senja", "The railway town. The Veil train leaves from here."],
	["RV", "Senja River", Vector2(222, 128), "chapter_02_unlocked", "The river remembers every tide."],
	["BK", "Bandar Kencana", Vector2(318, 98), "chapter_03_unlocked", "The town that forgot its name."],
	["GT", "Bukit Getah", Vector2(168, 98), "chapter_04_unlocked", "Rubber trees in long, dark rows."],
	["SB", "Seribu Bunga", Vector2(205, 88), "chapter_05_unlocked", "The sanctuary of a thousand flowers."],
	["PM", "Pasar Malam Impian", Vector2(345, 117), "chapter_06_unlocked", "A night market that only opens in dreams."],
	["EH", "Banjaran Awan", Vector2(252, 62), "chapter_07_unlocked", "Highlands above the clouds, where the Oath Stone stands."],
	["AR", "The Archive", Vector2(205, 38), "chapter_09_unlocked", "Between the worlds, where forgotten years are kept."],
]

var selected := 0
var _view := Vector2.ZERO
var _time := 0.0


static func known() -> Array:
	return PLACES.filter(func(p: Array) -> bool: return p[3] == "" or GameState.get_flag(p[3]))


static func is_here(place: Array) -> bool:
	return str(GameState.data["map_id"]).begins_with(place[0])


func setup(rect: Rect2) -> MapView:
	position = rect.position
	size = rect.size
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	return self


func select(i: int, jump := false) -> void:
	selected = i
	if jump:
		_view = _target()


func _target() -> Vector2:
	var places := known()
	var spot: Vector2 = places[clampi(selected, 0, places.size() - 1)][2]
	return (spot - size / 2.0).clamp(Vector2.ZERO, UI.SCREEN - size)


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_time += delta
		_view = _view.lerp(_target(), minf(1.0, delta * 8.0))
		queue_redraw()


func _draw() -> void:
	var off := -_view.round()
	draw_texture(Assets.find_art("scenes", "world_map"), off)
	var places := known()
	for i in places.size():
		var at: Vector2 = places[i][2] + off
		var node := Assets.ui("node_active" if is_here(places[i]) else "node_open")
		draw_texture(node, (at - node.get_size() / 2.0).round())
	if places.is_empty():
		return
	var here: Array = places[clampi(selected, 0, places.size() - 1)]
	var spot: Vector2 = here[2] + off
	var w := UI.text_width(here[1]) + 20.0
	var tag := Rect2(Vector2(clampf(spot.x - w / 2.0, 2, size.x - w - 2), spot.y - 36 if spot.y > 40 else spot.y + 14), Vector2(w, 20)).abs()
	tag.position = tag.position.round()
	draw_style_box(Assets.frame("map_plaque"), tag)
	UI.draw_text(self, tag.position + Vector2(0, 15), here[1], Color("#3a2412"), w, HORIZONTAL_ALIGNMENT_CENTER)
	var cur := Assets.ui("cursor_small")
	draw_texture(cur, (spot + Vector2(-26 + sin(_time * 5.0) * 2.0, -cur.get_height() / 2.0)).round())
