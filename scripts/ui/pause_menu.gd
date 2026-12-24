class_name PauseMenu
extends CanvasLayer
## Pause menu: a column of tabs on the left, the open tab on the right.
## Up/down picks a tab, right or A steps into it, left or B steps back out.
## B on the tabs, or the menu button anywhere, closes. Owns input (MENU mode).

const TABS := ["Party", "Items", "Equipment", "Skills", "Journal", "Map", "System"]
const PAGE := Rect2(134, 8, 338, 254)

signal load_requested

var tab := 0
var row := 0
var inside := false     # the cursor is in the page, not on the tabs
var tab_list: MenuList
var title_label: Label
var list: MenuList
var detail_label: Label
var map_view: MapView
var options: OptionsMenu
var _cards: Control
var _rows: Array = []   # [{"text", "detail", "icon", "right", "action": Callable -> String}]
var _feedback := ""


func _ready() -> void:
	layer = 15
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.04, 0.1, 0.55)
	shade.size = UI.SCREEN
	add_child(shade)
	add_child(UI.panel("panel_menu", Rect2(6, 8, 128, 254)))
	tab_list = MenuList.new().setup(Rect2(15, 20, 113, 234), 32)
	tab_list.set_rows(TABS.map(func(t: String) -> Dictionary: return {"text": t, "icon": Assets.ui("icon_" + t.to_lower())}))
	add_child(tab_list)
	add_child(UI.panel("panel_menu", PAGE))
	title_label = UI.label(Rect2(152, 15, 200, 20), "", Assets.UI_GOLD)
	add_child(title_label)
	list = MenuList.new()
	add_child(list)
	_cards = Control.new()
	add_child(_cards)
	map_view = MapView.new().setup(Rect2(146, 38, 314, 170))
	add_child(map_view)
	detail_label = UI.wrapped(Rect2(152, 200, 304, 54), Assets.UI_SOFT)
	add_child(detail_label)
	options = OptionsMenu.new()
	add_child(options)
	visible = false


func open() -> void:
	tab = 0
	row = 0
	inside = false
	visible = true
	Audio.sfx("ui_open")
	InputManager.push_mode(InputManager.Mode.MENU)
	_refresh()


func close() -> void:
	visible = false
	Audio.sfx("ui_close")
	InputManager.pop_mode(InputManager.Mode.MENU)


func _process(_delta: float) -> void:
	if not visible:
		return
	var m := InputManager.Mode.MENU
	if InputManager.just_pressed("menu", m):
		close()
	elif InputManager.just_pressed("cancel", m):
		if inside:
			_step_out()
		else:
			close()
	elif InputManager.just_pressed("move_down", m):
		_move(1)
	elif InputManager.just_pressed("move_up", m):
		_move(-1)
	elif inside and InputManager.just_pressed("move_left", m):
		_step_out()
	elif not inside:
		if (InputManager.just_pressed("confirm", m) or InputManager.just_pressed("move_right", m)) and not _rows.is_empty():
			inside = true
			Audio.sfx("ui_confirm")
			_refresh()
	elif InputManager.just_pressed("confirm", m) and _rows[row].has("action"):
		Audio.sfx("ui_confirm")
		_feedback = _rows[row]["action"].call()
		if visible:
			_refresh()


func _step_out() -> void:
	Audio.sfx("ui_cancel")
	inside = false
	row = 0
	_refresh()


func _move(dir: int) -> void:
	Audio.sfx("ui_move")
	if inside:
		row = posmod(row + dir, maxi(1, _rows.size()))
	else:
		tab = posmod(tab + dir, TABS.size())
		row = 0
	_refresh()


func _refresh() -> void:
	tab_list.select(tab)
	tab_list.active = not inside
	tab_list.queue_redraw()
	var name: String = TABS[tab]
	title_label.text = name
	match name:
		"Party":
			_rows = party_rows()
		"Items":
			_rows = item_rows()
		"Equipment":
			_rows = equipment_rows()
		"Skills":
			_rows = skill_rows()
		"Journal":
			_rows = journal_rows()
		"Map":
			_rows = map_rows()
		_:
			_rows = system_rows()
	row = clampi(row, 0, maxi(0, _rows.size() - 1))
	map_view.visible = name == "Map"
	_cards.visible = name == "Party"
	list.visible = not (map_view.visible or _cards.visible)
	var two_lines := map_view.visible or _cards.visible
	detail_label.position.y = 212 if two_lines else 184
	detail_label.size.y = 42 if two_lines else 70
	if _cards.visible:
		_show_cards()
	elif map_view.visible:
		if not inside:   # start on the place the party is in
			for i in MapView.known().size():
				if MapView.is_here(MapView.known()[i]):
					row = i
		map_view.select(row)
	else:
		list.setup(Rect2(162, 38, 296, 144), 18 if name in ["Journal", "System"] else 20)
		list.active = inside
		list.set_rows(_rows, row)
	if _feedback != "":
		detail_label.text = _feedback
		_feedback = ""
	elif _rows.is_empty():
		detail_label.text = "Nothing here yet."
	else:
		detail_label.text = _rows[row]["detail"]


## Two columns of cards. All six heroes fit.
func _show_cards() -> void:
	for c in _cards.get_children():
		c.queue_free()
	var party := GameState.party()
	for i in party.size():
		var id: String = party[i]
		var tall := 70 if party.size() <= 4 else 60
		var rect := Rect2(145 + (i % 2) * 158, 36 + (i / 2) * (tall + 1) - 2, 157, tall)
		var card := PartyCard.new().setup(id, member_name(id), rect)
		card.set_stats(GameState.data["members"][id])
		if not (id in GameState.active_party()):
			card.note = "Away" if GameState.in_mission() else "Reserve"
		card.active = inside and i == row
		_cards.add_child(card)


static func member_name(id: String) -> String:
	return JsonUtil.load_dict(GameState.CHARACTERS_PATH).get("characters", {}).get(id, {}).get("name", id)


static func equipment_rows() -> Array:
	var rows: Array = []
	var defs := GameState.item_defs()
	for k: String in GameState.data["key_items"]:
		var d: Dictionary = defs.get(k, {})
		if d.get("kind", "") == "charm":
			rows.append({"text": d["name"], "right": member_name(d.get("equip_to", "")), "icon": Assets.item_icon(k),
				"detail": d.get("text", "")})
	return rows


static func skill_rows() -> Array:
	var rows: Array = []
	var data := JsonUtil.load_dict(Battle.SKILLS_PATH)
	var known := func(s: Dictionary) -> bool: return not s.has("requires_flag") or GameState.get_flag(s["requires_flag"])
	for id: String in GameState.party():
		for sid: String in data.get("skills", {}):
			var s: Dictionary = data["skills"][sid]
			if s["user"] == id and known.call(s):
				rows.append({"text": "%s: %s" % [member_name(id), s["name"]], "right": "%d MP" % int(s["mp"]), "detail": s.get("text", "")})
	for tid: String in data.get("team", {}):
		var t: Dictionary = data["team"][tid]
		if known.call(t) and (t["users"] as Array).all(GameState.has_member):
			rows.append({"text": "Team: %s" % t["name"], "right": "%d MP each" % int(t["mp_each"]), "detail": t.get("text", "")})
	return rows


static func map_rows() -> Array:
	return MapView.known().map(func(p: Array) -> Dictionary: return {"text": p[1], "detail": p[4]})


static func journal_rows() -> Array:
	var rows: Array = []
	for q: Dictionary in Quests.visible_quests():
		var state := GameState.quest_state(q["id"])
		var mark := "Done" if state in ["completed", "rewarded"] else "Now "
		rows.append({"text": q["name"], "right": mark.strip_edges(), "detail": Quests.journal_text(q["id"])})
	return rows


## Money is integer cents; 1963 display is dollars and cents.
static func format_cents(cents: int) -> String:
	return "$%d.%02d" % [cents / 100, cents % 100]


static func item_rows() -> Array:
	var defs := GameState.item_defs()
	var w: Dictionary = GameState.data["wallet"]
	var rows: Array = [{"text": "Money %s" % format_cents(int(w["human_cents"])), "right": "Dewdrops %d" % int(w["dewdrops"]),
		"detail": "Human money in dollars and cents. Dewdrops are spirit money."}]
	for k: String in GameState.data["key_items"]:
		if defs.get(k, {}).get("kind", "") == "charm":
			continue   # listed under Equipment
		rows.append({"icon": Assets.item_icon(k), "right": "Key", "text": defs.get(k, {}).get("name", k), "detail": defs.get(k, {}).get("text", "")})
	for i: String in GameState.data["inventory"]:
		var row := {"text": defs.get(i, {}).get("name", i), "right": "x%d" % GameState.item_count(i), "icon": Assets.item_icon(i), "detail": defs.get(i, {}).get("text", "")}
		if defs.get(i, {}).has("heal_hp") or defs.get(i, {}).has("heal_mp"):
			row["detail"] += " Press A to use."
			row["action"] = func() -> String:
				var why := GameState.use_heal_item(i)
				return why if why != "" else "Used one. Someone feels better!"
		rows.append(row)
	return rows


static func party_rows() -> Array:
	var rows: Array = []
	var names: Dictionary = JsonUtil.load_dict(GameState.CHARACTERS_PATH).get("characters", {})
	# No formation changes while the party is split up for a mission.
	var many := GameState.party().size() > GameState.ACTIVE_SIZE and not GameState.in_mission()
	for id: String in GameState.party():
		var s: Dictionary = GameState.data["members"][id]
		var reserve := not (id in GameState.active_party())
		var row := {
			"text": "%s%s Lv%d  HP %d/%d  MP %d/%d" % [("(away) " if GameState.in_mission() else "(R) ") if reserve else "", names.get(id, {}).get("name", id), s["level"], s["hp"], s["max_hp"], s["mp"], s["max_mp"]],
			"detail": "ATK %d  DEF %d  MAG %d  RES %d  SPD %d" % [s["atk"], s["def"], s["mag"], s["res"], s["spd"]],
		}
		if many:
			# Formation: the first three fight. A moves this member to the front.
			row["detail"] += "\nA: move to the front. The first three fight."
			row["action"] = func() -> String:
				GameState.move_to_front(id)
				return "%s moves to the front." % names.get(id, {}).get("name", id)
		rows.append(row)
	return rows


func system_rows() -> Array:
	var rows: Array = []
	for slot in ["1", "2", "3"]:
		rows.append({"text": "Save to slot %s  %s" % [slot, Saves.summary(slot)], "detail": "Save your progress here.",
			"action": func() -> String:
				var e := Saves.save(slot)
				return "Saved to slot %s." % slot if e.is_empty() else "Couldn't save: " + e[0]})
	for slot in ["auto", "1", "2", "3"]:
		var label: String = "Auto" if slot == "auto" else slot
		rows.append({"text": "Load %s  %s" % [label, Saves.summary(slot)], "detail": "Load this save. Unsaved progress is lost.",
			"action": func() -> String:
				var e := Saves.load_slot(slot)
				if not e.is_empty():
					return "Couldn't load: " + e[0]
				close()
				load_requested.emit()
				return ""})
	for slot in ["auto", "1", "2", "3"]:
		if Saves.has_save(slot):
			rows.append({"text": "Export %s" % ("Auto" if slot == "auto" else "slot " + slot), "detail": "Copy this save to a file you can back up.",
				"action": func() -> String:
					var r := Saves.export_slot(slot)
					return "Exported to " + r[1] if (r[0] as Array).is_empty() else "Couldn't export: " + r[0][0]})
	rows.append({"text": "Import into slot 3", "detail": "Reads %s. Slot 3 is only replaced if the file is a valid save." % ProjectSettings.globalize_path(Saves.import_path),
		"action": func() -> String:
			if not FileAccess.file_exists(Saves.import_path):
				return "No file at " + ProjectSettings.globalize_path(Saves.import_path)
			var e := Saves.import_into("3", FileAccess.get_file_as_string(Saves.import_path))
			return "Imported into slot 3." if e.is_empty() else "Not imported: " + e[0]})
	rows.insert(3, {"text": "Options", "detail": "Text and battle speed, timing help, screen shake and more.",
		"action": func() -> String:
			options.open()
			return ""})
	rows.append({"text": "Quit to title", "detail": "Unsaved progress is lost.",
		"action": func() -> String:
			close()
			get_tree().change_scene_to_file.call_deferred("res://scenes/title.tscn")
			return ""})
	return rows
