extends Control
## Title screen: New Game, Continue, Settings, Quit.
## Uses assets/scenes/title.png as the picture when it exists.

const MAIN := [
	{"label": "New Game", "enabled": true, "note": "", "value": "new"},
	{"label": "Continue", "enabled": true, "note": "No saves yet.", "value": "continue"},
	{"label": "Settings", "enabled": true, "note": "", "value": "settings"},
	{"label": "Quit", "enabled": true, "note": "", "value": "quit"},
]

var ITEMS: Array = []

var menu: MenuList
var options: OptionsMenu
var _panel: Panel
var _note: Label
var _fireflies: Array[ColorRect] = []
var _heroes: Array[Node2D] = []
var _time := 0.0


func _ready() -> void:
	InputManager.set_base_mode(InputManager.Mode.TITLE)
	Audio.play_screen("title")
	var picture := Assets.find_art("scenes", "title")
	add_child(UI.backdrop(picture if picture else Assets.backdrop("KA-01"), 0.0 if picture else 0.15))
	if picture == null:
		_add_hero("reno", Vector2(84, 236))
		_add_hero("lumi", Vector2(176, 226))
	for i in 18:
		var dot := ColorRect.new()
		dot.color = Assets.UI_GOLD
		dot.size = Vector2(2, 2)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(dot)
		_fireflies.append(dot)
	var logo := TextureRect.new()
	logo.texture = Assets.ui("logo")
	logo.position = Vector2(18, 12)
	add_child(logo)

	_panel = UI.panel("panel_menu", Rect2(300, 100, 164, 136))
	add_child(_panel)
	menu = MenuList.new()
	menu.buttons = true
	menu.centered = true
	menu.gap = 5
	_panel.add_child(menu)
	_note = UI.outlined(UI.label(Rect2(270, 238, 206, 18), "", Assets.UI_SOFT, HORIZONTAL_ALIGNMENT_RIGHT))
	add_child(_note)
	add_child(UI.outlined(UI.label(Rect2(12, 246, 300, 20), "A 1960s Malaysian Fantasy RPG")))
	options = OptionsMenu.new()
	add_child(options)
	_show(MAIN)


func _add_hero(id: String, feet: Vector2) -> void:
	var art := Assets.battle_sprite(id, "enemy", false)   # facing right, toward the menu
	var s := Sprite2D.new()
	s.texture = art["texture"]
	s.region_enabled = true
	s.region_rect = art["region"]
	s.flip_h = art["flip"]
	s.scale = Vector2.ONE * (3 if art["scale"] > 1 else 1)
	s.position = feet - Vector2(0, art["region"].size.y * s.scale.y * 0.5)
	s.set_meta("home", s.position)
	add_child(s)
	_heroes.append(s)


func _process(delta: float) -> void:
	_time += delta
	for i in _fireflies.size():
		var f := _fireflies[i]
		f.position = Vector2(fposmod(i * 57.0 + _time * (6 + i % 4), 480.0), 130.0 + sin(_time * 0.8 + i) * 80.0 + (i % 4) * 10).round()
		f.modulate.a = 0.3 + 0.7 * absf(sin(_time * 1.5 + i * 1.7))
	for i in _heroes.size():
		_heroes[i].position = _heroes[i].get_meta("home") + Vector2(0, roundf(sin(_time * 2.0 + i * 1.3) * 2.0))
	var mode := InputManager.Mode.TITLE
	if InputManager.just_pressed("move_down", mode):
		_select((menu.index + 1) % ITEMS.size())
	elif InputManager.just_pressed("move_up", mode):
		_select(posmod(menu.index - 1, ITEMS.size()))
	elif InputManager.just_pressed("confirm", mode):
		_activate()
	elif InputManager.just_pressed("cancel", mode) and ITEMS[0]["value"] != "new":
		Audio.sfx("ui_cancel")
		_show(MAIN)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT \
			and InputManager.current_mode() == InputManager.Mode.TITLE:
		var i := menu.row_at(menu.get_global_transform().affine_inverse() * event.position)
		if i >= 0:
			_select(i)
			_activate()


func _select(i: int) -> void:
	Audio.sfx("ui_move")
	menu.select(i)
	_note.text = ""


func _show(items: Array) -> void:
	ITEMS = items.duplicate(true)
	if ITEMS[0]["value"] == "new":
		ITEMS[1]["enabled"] = Saves.any_save()
		if OS.has_feature("web") or OS.has_feature("mobile"):
			ITEMS.pop_back()
	var wide: bool = ITEMS[0]["value"] != "new"
	var h := ITEMS.size() * 27.0 + 23.0
	_panel.size = Vector2(290 if wide else 164, h)
	_panel.position = Vector2(464 - _panel.size.x, 236 - h)
	menu.setup(Rect2(18, 14, _panel.size.x - 34, h - 24), 22)
	menu.set_rows(ITEMS.map(func(it: Dictionary) -> Dictionary: return {"text": it["label"], "enabled": it["enabled"]}),
		1 if not wide and ITEMS[1]["enabled"] else 0)
	_note.text = ""


func _activate() -> void:
	var item: Dictionary = ITEMS[menu.index]
	if not item["enabled"]:
		_note.text = item["note"]
		Audio.sfx("ui_error")
		return
	Audio.sfx("ui_cancel" if item["value"] == "back" else "ui_confirm")
	match item["value"]:
		"new":
			GameState.new_game()
			get_tree().change_scene_to_file("res://scenes/exploration.tscn")
		"continue":
			var slots: Array = []
			for slot in Saves.SLOTS:
				if Saves.has_save(slot):
					slots.append({"label": "%s  %s" % ["Auto" if slot == "auto" else "Slot " + slot, Saves.summary(slot)], "enabled": true, "note": "", "value": "slot:" + slot})
			slots.append({"label": "Back", "enabled": true, "note": "", "value": "back"})
			_show(slots)
		"settings":
			options.open()
		"quit":
			get_tree().quit()
		"back":
			_show(MAIN)
		_:
			var errors := Saves.load_slot(item["value"].trim_prefix("slot:"))
			if not errors.is_empty():
				_note.text = "Can't load: " + errors[0]
				return
			get_tree().change_scene_to_file("res://scenes/exploration.tscn")
