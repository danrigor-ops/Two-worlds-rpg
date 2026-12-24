extends Node2D
## Exploration mode: the map, the party, the camera, doors and interaction.

const SPEED := 72.0
const RUN_SPEED := 126.0
const FADE_TIME := 0.25
const INTERACT_REACH := 12.0
const CAMERA_LIFT := Vector2(0, -16)
const MAX_LEAP := 2        # Leaf Leap clears up to this many pit tiles
const MAX_FLOAT := 4       # Gentle Float (Lumi, Chapter 1) crosses wider gaps
const LEAP_TIME := 0.4

var map: MapData
var tilemap: TileMapLayer
var painted_walls: TileMapLayer   # never drawn: keeps tiles under a painting solid
var actors: Node2D
var camera: Camera2D
var dialogue: DialogueBox
var menu: PauseMenu
var shop: ShopMenu
var coin_jar: CoinJarView
var fade: ColorRect
var location_tag: Panel
var map_label: Label
var minimap: Minimap
var hud_layer: CanvasLayer
var painting: Sprite2D           # assets/maps/<ID>.png, drawn instead of the tiles
var members := {}           # member id -> PartyMember (in the party)
var npcs: Array[Dictionary] = []   # {"node": PartyMember, "def": Dictionary}
var _notices: Array[String] = []
var _encounter_running := false
## Test hooks passed to battles.
var battle_auto_judge := ""
var battle_speed := 1.0
var _last_safe := Vector2.ZERO   # last leader position on solid ground (for falls)
var _busy := false               # leaping or falling
var trail := FollowTrail.new()
var transitioning := false
var _label_time := 0.0
var _tint: CanvasModulate
var _glows: Array = []   # [{"node": ColorRect, "cell": Vector2i, "obj": Dictionary}]


func _ready() -> void:
	InputManager.set_base_mode(InputManager.Mode.EXPLORE)
	painting = Sprite2D.new()
	painting.name = "Painting"
	painting.centered = false
	add_child(painting)
	tilemap = TileMapLayer.new()
	tilemap.name = "Ground"
	tilemap.tile_set = Assets.tileset()
	add_child(tilemap)
	painted_walls = TileMapLayer.new()
	painted_walls.name = "PaintedWalls"
	painted_walls.tile_set = tilemap.tile_set
	painted_walls.visible = false
	add_child(painted_walls)
	actors = Node2D.new()
	actors.name = "Actors"
	actors.y_sort_enabled = true
	add_child(actors)
	camera = Camera2D.new()
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	add_child(camera)

	var hud := CanvasLayer.new()
	hud.layer = 5
	add_child(hud)
	location_tag = UI.panel("location_tag", Rect2(8, 6, 160, 28))
	hud.add_child(location_tag)
	var pin := TextureRect.new()
	pin.texture = Assets.ui("icon_location")
	pin.position = Vector2(2, -2)
	location_tag.add_child(pin)
	map_label = UI.label(Rect2(32, 3, 300, 20))
	location_tag.add_child(map_label)
	minimap = Minimap.new()
	hud.add_child(minimap)
	hud_layer = hud
	dialogue = DialogueBox.new()
	add_child(dialogue)
	dialogue.event.connect(_on_story_event)
	menu = PauseMenu.new()
	add_child(menu)
	menu.load_requested.connect(func() -> void: get_tree().change_scene_to_file.call_deferred("res://scenes/exploration.tscn"))
	shop = ShopMenu.new()
	add_child(shop)
	coin_jar = CoinJarView.new()
	add_child(coin_jar)
	coin_jar.closed.connect(_on_coin_jar_closed)
	GameState.party_changed.connect(_on_party_changed)
	GameState.flag_changed.connect(_on_flag_changed)
	Quests.notice.connect(_on_notice)
	var fade_layer := CanvasLayer.new()
	fade_layer.layer = 20
	add_child(fade_layer)
	fade = ColorRect.new()
	fade.color = Color.BLACK
	fade.size = UI.SCREEN
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.modulate.a = 0.0
	fade_layer.add_child(fade)

	load_map(GameState.data["map_id"], GameState.data["spawn"])
	_run_on_enter()


func _exit_tree() -> void:
	if GameState.flag_changed.is_connected(_on_flag_changed):
		GameState.flag_changed.disconnect(_on_flag_changed)
	if GameState.party_changed.is_connected(_on_party_changed):
		GameState.party_changed.disconnect(_on_party_changed)
	if Quests.notice.is_connected(_on_notice):
		Quests.notice.disconnect(_on_notice)


func _on_notice(text: String) -> void:
	_notices.append(text)


func leader() -> PartyMember:
	return members.get(GameState.leader())


func follower() -> PartyMember:
	for id: String in members:
		if id != GameState.leader():
			return members[id]
	return null


# --- Map loading -------------------------------------------------------------

func load_map(map_id: String, spawn_name: String = "") -> void:
	for child in actors.get_children():
		child.queue_free()
		actors.remove_child(child)
	members.clear()
	npcs.clear()
	map = MapData.load_map(map_id)
	map.apply_overrides(GameState.get_flag)

	_apply_tint()
	painting.texture = Assets.map_painting(map_id, map.pixel_size())
	tilemap.clear()
	painted_walls.clear()
	for y in map.height:
		for x in map.width:
			_paint_cell(Vector2i(x, y))
	minimap.set_map(map)
	# The view stops at the map's edges. A room smaller than the screen sits in the middle.
	var px := map.pixel_size()
	var spare := ((Vector2i(UI.SCREEN) - px) / 2).max(Vector2i.ZERO)
	camera.limit_left = -spare.x
	camera.limit_top = -spare.y
	camera.limit_right = px.x + spare.x
	camera.limit_bottom = px.y + spare.y

	var start := _pick_start(spawn_name)
	var pos := MapData.cell_to_feet(start["cell"])
	for id: String in GameState.walking_party():
		members[id] = _spawn_member(id, pos, start["facing"])
	trail.reset(pos)
	_last_safe = pos

	for def in map.npcs:
		if def.has("hide_if_flag") and GameState.get_flag(def["hide_if_flag"]):
			continue
		if def.has("show_if_flag") and not GameState.get_flag(def["show_if_flag"]):
			continue
		if def.has("member") and GameState.has_member(def["member"]):
			continue
		npcs.append(_spawn_npc(def))

	for g in _glows:
		g["node"].queue_free()
	_glows.clear()
	for cell: Vector2i in map.objects:
		if map.objects[cell].has("place_watcher"):
			var glow := ColorRect.new()
			glow.color = Color(1.0, 0.95, 0.6, 0.55)
			glow.size = Vector2(6, 6)
			glow.position = Vector2(cell * MapData.TILE) + Vector2(5, -2)
			glow.z_index = 5
			add_child(glow)
			_glows.append({"node": glow, "cell": cell, "obj": map.objects[cell]})
	for npc in npcs:
		if npc["def"].has("facing_loop"):
			npc["loop_i"] = 0
			npc["loop_t"] = 0.0
			npc["node"].facing = npc["def"]["facing_loop"][0]["facing"]
			npc["node"]._update_frame()
	GameState.set_position(map.id, start["cell"], start["facing"])
	camera.global_position = pos + CAMERA_LIFT
	camera.reset_smoothing()
	map_label.text = map.name
	location_tag.size.x = UI.text_width(map.name) + 50.0
	location_tag.visible = true
	_label_time = 4.0
	_update_alerts()


## The closest walkable cell (feet position) to a cell that just flooded.
func _nearest_dry(from: Vector2i) -> Vector2:
	if map.is_walkable(MapData.feet_to_cell(_last_safe)):
		return _last_safe
	for r in range(1, 8):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var c := from + Vector2i(dx, dy)
				if maxi(absi(dx), absi(dy)) == r and map.is_walkable(c) and not _npc_at(c):
					return MapData.cell_to_feet(c)
	return _last_safe


func _apply_tint() -> void:
	var on := map.tint != "" and (map.tint_until_flag == "" or not GameState.get_flag(map.tint_until_flag))
	if on and _tint == null:
		_tint = CanvasModulate.new()
		add_child(_tint)
	if _tint:
		_tint.color = Color(map.tint) if on else Color.WHITE


## Over a painted map only the things that change during play are drawn as
## tiles: crates, levers, gates, and anything a story flag swaps in.
func _paint_cell(cell: Vector2i) -> void:
	var name := map.tile_name(cell)
	var idx := Assets.tile_index(name)
	var covered: bool = painting.texture != null and name == map.base_tile_name(cell) \
			and not map.movables.has(cell) and not MapData.tile_defs().get(name, {}).get("over_painting", false)
	tilemap.erase_cell(cell)
	painted_walls.erase_cell(cell)
	if idx >= 0:
		(painted_walls if covered else tilemap).set_cell(cell, 0, Vector2i(idx, 0))


## A cell that changed during play: the minimap follows.
func _repaint_cell(cell: Vector2i) -> void:
	_paint_cell(cell)
	minimap.update_cell(map, cell)


## Story flags can reveal tiles (Echo Sight stones, the root bridge).
func _on_flag_changed(_flag: String, _value: Variant) -> void:
	if map == null:
		return
	for cell in map.apply_overrides(GameState.get_flag):
		_repaint_cell(cell)
	_apply_tint()
	# Tide Call can flood the ground under the party: step back to dry land.
	var lead := leader()
	if lead and not map.is_walkable(MapData.feet_to_cell(lead.global_position)):
		var dry := _nearest_dry(MapData.feet_to_cell(lead.global_position))
		lead.place_at(dry, lead.facing)
		_last_safe = dry
		trail.reset(dry)
		if follower():
			follower().place_at(dry, follower().facing)
	for npc in npcs.duplicate():
		if npc["def"].has("hide_if_flag") and GameState.get_flag(npc["def"]["hide_if_flag"]):
			npcs.erase(npc)
			npc["node"].queue_free()
	for def in map.npcs:
		# Something revealed mid-scene (the lantern's keyhole) steps out.
		if def.has("show_if_flag") and GameState.get_flag(def["show_if_flag"]) and not npcs.any(func(n: Dictionary) -> bool: return n["def"] == def) \
				and not (def.has("hide_if_flag") and GameState.get_flag(def["hide_if_flag"])):
			npcs.append(_spawn_npc(def))
	_update_alerts()


## A "!" over everyone whose next line moves the story on.
func _update_alerts() -> void:
	for npc in npcs:
		var scene_id := pick(npc["def"].get("talk", []))
		npc["node"].set_alert(scene_id != "" and not npc["def"].has("encounter") and Dialogue.moves_story(scene_id))


## Saved tile if it is still valid, else the named spawn, else "start".
func _pick_start(spawn_name: String) -> Dictionary:
	if spawn_name != "" and map.spawns.has(spawn_name):
		return map.spawns[spawn_name]
	var cell := GameState.saved_cell()
	if map.is_walkable(cell) and map.door_at(cell).is_empty():
		return {"cell": cell, "facing": GameState.data["facing"]}
	if map.spawns.has("start"):
		return map.spawns["start"]
	return map.spawns.values()[0]


func _spawn_member(id: String, pos: Vector2, facing: String) -> PartyMember:
	var m := PartyMember.new()
	m.setup(id)
	actors.add_child(m)
	m.place_at(pos, facing)
	return m


## An NPC, or a large thing people talk to. "prop" in the map file gives a large
## picture (assets/props/<id>.png) its shift in pixels and the cells it fills.
## Without the picture the small stand-in is used and nothing is blocked.
func _spawn_npc(def: Dictionary) -> Dictionary:
	var id: String = def.get("member", def.get("character", ""))
	var node := _spawn_member(id, MapData.cell_to_feet(def["cell"]), def.get("facing", "down"))
	var npc := {"node": node, "def": def}
	var picture := Assets.prop(id) if def.has("prop") else null
	if picture:
		node.be_prop(picture, Vector2(def["prop"]["shift"][0], def["prop"]["shift"][1]))
		var s: Array = def["prop"]["solid"]
		npc["solid"] = Rect2i(int(s[0]), int(s[1]), int(s[2]), int(s[3]))
		var area := Rect2(npc["solid"].position * MapData.TILE, npc["solid"].size * MapData.TILE)
		# One that arrives on top of the party must not trap them inside it.
		if not members.values().any(func(m: PartyMember) -> bool: return area.grow(6).has_point(m.global_position)):
			var body := StaticBody2D.new()
			var shape := CollisionShape2D.new()
			shape.shape = RectangleShape2D.new()
			shape.shape.size = area.size
			body.add_child(shape)
			node.add_child(body)
			body.global_position = area.get_center()
	return npc


# --- Frame loop --------------------------------------------------------------

func _physics_process(_delta: float) -> void:
	if transitioning or _busy or leader() == null:
		return
	var lead := leader()
	var dir := InputManager.move_vector(InputManager.Mode.EXPLORE)
	if not GameState.setting("diagonal_movement") and dir != Vector2.ZERO:
		dir = Vector2(signf(dir.x), 0) if absf(dir.x) > absf(dir.y) else Vector2(0, signf(dir.y))
	var running := is_running()
	if lead.walk(dir, RUN_SPEED if running else SPEED, running):
		trail.record(lead.global_position)
	var f := follower()
	if f:
		f.follow_to(trail.target(), running)
	camera.global_position = lead.global_position + CAMERA_LIFT

	var cell := MapData.feet_to_cell(lead.global_position)
	GameState.set_position(map.id, cell, lead.facing)
	if InputManager.current_mode() != InputManager.Mode.EXPLORE:
		return
	if map.is_pit(cell):
		_fall()
		return
	if map.is_walkable(cell):
		_last_safe = lead.global_position
	var door := map.door_at(cell)
	if not door.is_empty():
		_try_door(door, cell)
		return
	for tr: Dictionary in map.trigger_at(cell):
		if GameState.conditions_met(tr):
			dialogue.play_scene(tr["scene"])
			return
	for npc in npcs:
		if npc["def"].has("encounter") and npc["node"].global_position.distance_to(lead.global_position) < 14.0:
			start_encounter(npc)
			return


## Holding the run button runs. With "Always run" on, holding it walks.
func is_running() -> bool:
	return InputManager.held("run", InputManager.Mode.EXPLORE) != bool(GameState.setting("always_run"))


func _process(delta: float) -> void:
	var exploring := InputManager.current_mode() == InputManager.Mode.EXPLORE
	if exploring:
		GameState.add_playtime(delta)
	hud_layer.visible = InputManager.current_mode() in [InputManager.Mode.EXPLORE, InputManager.Mode.TRANSITION, InputManager.Mode.CUTSCENE]
	minimap.visible = GameState.setting("minimap")
	if exploring and leader():
		var marks: Array[Vector2] = []
		for npc in npcs:
			if npc["node"].alert.visible:
				marks.append(npc["node"].global_position)
		minimap.set_party(leader().global_position, marks)
	_update_watchers(delta)
	if _label_time > 0.0:
		_label_time -= delta
		location_tag.visible = _label_time > 0.0
	var mode := InputManager.Mode.EXPLORE
	if InputManager.current_mode() != mode or transitioning:
		return
	if not _notices.is_empty():
		var lines := _notices.duplicate()
		_notices.clear()
		dialogue.show_lines(lines)
	elif InputManager.just_pressed("confirm", mode):
		_interact()
	elif InputManager.just_pressed("swap", mode):
		swap_leader()
	elif InputManager.just_pressed("menu", mode):
		menu.open()


# --- Actions -----------------------------------------------------------------

func swap_leader() -> bool:
	var f := follower()
	if f == null or transitioning or _busy:
		return false
	if not map.is_walkable(MapData.feet_to_cell(f.global_position)) or map.is_pit(MapData.feet_to_cell(f.global_position)):
		# The follower is floating over a gap: bring them to the leader first.
		f.place_at(leader().global_position, f.facing)
		trail.reset(f.global_position)
	trail.reverse_for_swap()
	GameState.set_leader(f.member_id)
	return true


func _interact() -> void:
	var lead := leader()
	var probe := lead.global_position + lead.facing_vector() * INTERACT_REACH + Vector2(0, -3)
	for npc in npcs:
		if npc["node"].global_position.distance_to(probe) <= INTERACT_REACH or _fills(npc, MapData.feet_to_cell(probe)):
			_talk_to(npc)
			return
	var cell := MapData.feet_to_cell(probe)
	if map.movables.has(cell) and map.tile_name(cell) != "crate_float":
		_root_grip(lead, cell)
		return
	if map.signs.has(cell):
		dialogue.show_lines(map.signs[cell])
		return
	if map.objects.has(cell):
		var scene_id := pick(map.objects[cell].get("talk", []))
		if scene_id != "":
			dialogue.play_scene(scene_id)
		return
	_try_leap(lead)


# --- Field abilities ---------------------------------------------------------

## Leaf Leap (Reno): facing up to MAX_LEAP pit tiles with solid ground beyond.
## Contextual: press A facing a gap. Uses no combat MP.
func _try_leap(lead: PartyMember) -> bool:
	var dir := Vector2i(lead.facing_vector())
	var from := MapData.feet_to_cell(lead.global_position)
	var c := from + dir
	var pits := 0
	while map.is_pit(c) and pits <= MAX_FLOAT:
		pits += 1
		c += dir
	if pits == 0:
		return false
	var floating := lead.member_id == "lumi" and GameState.get_flag("ch01_gentle_float_unlocked")
	var reach := MAX_FLOAT if floating else MAX_LEAP
	if lead.member_id == "lumi" and not floating:
		dialogue.play_scene("leap_lumi")
	elif pits > reach or not map.is_walkable(c) or map.is_pit(c):
		dialogue.play_scene("float_too_far" if floating else "leap_too_far")
	else:
		_leap(lead, MapData.cell_to_feet(c))
	return true


func _leap(lead: PartyMember, to: Vector2) -> void:
	_busy = true
	InputManager.push_mode(InputManager.Mode.CUTSCENE)
	var from := lead.global_position
	var t := create_tween()
	t.tween_method(func(k: float) -> void:
		lead.global_position = from.lerp(to, k)
		lead.sprite.position.y = -sin(k * PI) * 10.0
		trail.record(lead.global_position)
		camera.global_position = lead.global_position + CAMERA_LIFT
		var f := follower()
		if f:
			f.follow_to(trail.target()), 0.0, 1.0, LEAP_TIME)
	await t.finished
	lead.sprite.position.y = 0
	_last_safe = to
	InputManager.pop_mode(InputManager.Mode.CUTSCENE)
	_busy = false


## Stepping onto a pit: drop in, then come back on the last safe ground.
func _fall() -> void:
	_busy = true
	InputManager.push_mode(InputManager.Mode.CUTSCENE)
	var lead := leader()
	var t := create_tween()
	t.tween_property(lead.sprite, "scale", Vector2(0.2, 0.2), 0.3)
	await t.finished
	lead.sprite.scale = Vector2.ONE
	lead.place_at(_last_safe, lead.facing)
	trail.reset(_last_safe)
	var f := follower()
	if f:
		f.place_at(_last_safe, f.facing)
	InputManager.pop_mode(InputManager.Mode.CUTSCENE)
	_busy = false
	dialogue.play_scene("fall")


func _talk_to(npc: Dictionary) -> void:
	if npc["def"].has("encounter"):
		start_encounter(npc)
		return
	var node: PartyMember = npc["node"]
	if not npc["def"].get("unaware", false):
		# Humans can't see the spirits, so they don't turn to look.
		node.face(leader().global_position - node.global_position)
	var scene_id := pick(npc["def"].get("talk", []))
	if scene_id != "":
		dialogue.play_scene(scene_id)


## Like pick_scene, but also knows who is looking: "if_watched" and
## "if_unwatched" name a human NPC with a facing loop (the Place mechanic).
func pick(entries: Array) -> String:
	for t: Dictionary in entries:
		if t.has("if_watched") and not is_watching(t["if_watched"]):
			continue
		if t.has("if_unwatched") and is_watching(t["if_unwatched"]):
			continue
		if GameState.conditions_met(t):
			return t.get("scene", "")
	return ""


func _npc_by_id(id: String) -> Dictionary:
	for npc in npcs:
		if npc["def"].get("id", "") == id:
			return npc
	return {}


## A watcher looks at the drop spot while facing its "watch_facing".
func is_watching(id: String) -> bool:
	var npc := _npc_by_id(id)
	return not npc.is_empty() and npc["node"].facing == npc["def"].get("watch_facing", "down")


## Jumps a watcher's facing loop to a step (tests and debug).
func set_loop_step(id: String, i: int) -> void:
	var npc := _npc_by_id(id)
	npc["loop_i"] = i
	npc["loop_t"] = 0.0
	npc["node"].facing = npc["def"]["facing_loop"][i]["facing"]
	npc["node"]._update_frame()


## Humans with a simple routine: look at the paperwork, turn to the window...
## No timer pressure: the player just waits for the right moment.
func _update_watchers(delta: float) -> void:
	for npc in npcs:
		if not npc.has("loop_i"):
			continue
		var loop: Array = npc["def"]["facing_loop"]
		npc["loop_t"] += delta
		if npc["loop_t"] >= float(loop[npc["loop_i"]].get("time", 3.0)):
			set_loop_step(npc["def"]["id"], (int(npc["loop_i"]) + 1) % loop.size())
	for g in _glows:
		var obj: Dictionary = g["obj"]
		var holding := GameState.conditions_met({"if_any_key_items": obj.get("place_items", [])})
		g["node"].visible = holding and not is_watching(obj["place_watcher"])


## Root Grip (Reno): pull a crate one tile toward him; he steps back.
func _root_grip(lead: PartyMember, crate: Vector2i) -> void:
	if lead.member_id != "reno":
		dialogue.play_scene("grip_lumi")
		return
	var here := MapData.feet_to_cell(lead.global_position)
	var back := here - (crate - here)
	if not map.is_walkable(back) or map.is_pit(back) or not map.door_at(back).is_empty() or _npc_at(back):
		dialogue.play_scene("grip_no_room")
		return
	map.move_movable(crate, here)
	_repaint_cell(crate)
	_repaint_cell(here)
	lead.place_at(MapData.cell_to_feet(back), lead.facing)
	trail.reset(lead.global_position)
	var f := follower()
	if f:
		f.place_at(lead.global_position, f.facing)


func _npc_at(cell: Vector2i) -> bool:
	for npc in npcs:
		if MapData.feet_to_cell(npc["node"].global_position) == cell or _fills(npc, cell):
			return true
	return false


## Whether a large thing fills this cell.
static func _fills(npc: Dictionary, cell: Vector2i) -> bool:
	return npc.has("solid") and npc["solid"].has_point(cell)


## First entry whose conditions hold.
static func pick_scene(entries: Array) -> String:
	for t: Dictionary in entries:
		if GameState.conditions_met(t):
			return t.get("scene", "")
	return ""


## Story events raised by dialogue steps.
## "travel:MAP:SPAWN" moves the party after the scene (the bus, the train).
## "shop:ID" opens a spirit stall and "coin_jar" the PZ-101 puzzle.
func _on_story_event(name: String) -> void:
	var parts := name.split(":")
	match parts[0]:
		"travel":
			await dialogue.finished
			await _wait_for_explore()
			if parts.size() > 3 and parts[3] == "save_first":
				Saves.autosave()
			travel(parts[1], parts[2])
			return
		"chapter_end":
			await dialogue.finished
			await _wait_for_explore()
			Saves.autosave()
			var t := create_tween()
			t.tween_property(fade, "modulate:a", 1.0, 0.6)
			await t.finished
			get_tree().change_scene_to_file.call_deferred("res://scenes/end_of_content.tscn")
			return
		"shop":
			await dialogue.finished
			await _wait_for_explore()
			shop.open(parts[1])
			return
		"reset_map":
			await dialogue.finished
			await _wait_for_explore()
			travel(map.id, parts[1])
			return
		"mission":
			# "mission:lumi,maris,elias" splits the party; "mission:" brings it back together.
			# A travel step right after reloads the map with the new walkers.
			if parts.size() > 1 and parts[1] != "":
				GameState.set_mission(Array(parts[1].split(",")))
			else:
				GameState.clear_mission()
			return
		"autosave":
			await dialogue.finished
			await _wait_for_explore()
			Saves.autosave()
			return
		"coin_jar":
			await dialogue.finished
			await _wait_for_explore()
			coin_jar.open()
			return
	if name == "prologue_end":
		await dialogue.finished
		await _wait_for_explore()
		Saves.autosave()
		var t := create_tween()
		t.tween_property(fade, "modulate:a", 1.0, 0.6)
		await t.finished
		get_tree().change_scene_to_file.call_deferred("res://scenes/end_of_content.tscn")


func _on_coin_jar_closed(solved: bool) -> void:
	if solved:
		coin_jar.queue_free()
		coin_jar = CoinJarView.new()
		add_child(coin_jar)
		coin_jar.closed.connect(_on_coin_jar_closed)
		dialogue.play_scene("C02_coin_jar_solved")


func _wait_for_explore() -> void:
	# Quest notices may follow the scene; let them finish first.
	for i in 600:
		if InputManager.current_mode() == InputManager.Mode.EXPLORE and _notices.is_empty():
			return
		await get_tree().process_frame


func _run_on_enter() -> void:
	var scene_id := pick(map.on_enter)
	if scene_id != "":
		dialogue.play_scene(scene_id)


## A dialogue step added someone to the party: if they're standing on this
## map as an NPC, they become the follower from where they stand.
func _on_party_changed() -> void:
	for npc in npcs.duplicate():
		var node: PartyMember = npc["node"]
		if GameState.has_member(node.member_id) and not GameState.walks(node.member_id):
			# Companions travel along without walking the map.
			npcs.erase(npc)
			node.queue_free()
		elif GameState.has_member(node.member_id) and not members.has(node.member_id):
			npcs.erase(npc)
			members[node.member_id] = node
			var path: Array[Vector2] = [node.global_position, leader().global_position]
			trail.reset_path(path)


## Visible encounter: intro scene, battle, then outro scene on a win.
func start_encounter(npc: Dictionary) -> void:
	if _encounter_running:
		return
	_encounter_running = true
	var enc: Dictionary = npc["def"]["encounter"]
	if enc.has("intro_scene"):
		dialogue.play_scene(enc["intro_scene"])
		await dialogue.finished
	var battle := Battle.new()
	battle.auto_judge = battle_auto_judge
	battle.speed = battle_speed * float(GameState.setting("battle_speed"))
	battle.map_id = map.id
	add_child(battle)
	battle.start(enc["id"])
	var result: String = await battle.ended
	if result == "win":
		npcs.erase(npc)
		npc["node"].queue_free()
		if enc.has("outro_scene"):
			dialogue.play_scene(enc["outro_scene"])
			await dialogue.finished
		Saves.autosave()
	else:
		# Ran away: step back so the encounter doesn't start again at once.
		var lead := leader()
		var away: Vector2 = (lead.global_position - npc["node"].global_position).normalized()
		lead.walk(away * 24.0 * 60.0, 1.0)
		trail.reset(lead.global_position)
	_encounter_running = false


## Doors can require story flags; if one is missing, its scene explains why
## and the leader steps back off the door.
func _try_door(door: Dictionary, cell: Vector2i) -> void:
	for r: Dictionary in door["require"]:
		if not GameState.conditions_met(r):
			var lead := leader()
			var back := cell - Vector2i(lead.facing_vector())
			lead.place_at(MapData.cell_to_feet(back), lead.facing)
			trail.reset(lead.global_position)
			var f := follower()
			if f:
				f.place_at(lead.global_position, f.facing)
			dialogue.play_scene(r["else_scene"])
			return
	_use_door(door)


func _use_door(door: Dictionary) -> void:
	transitioning = true
	InputManager.push_mode(InputManager.Mode.TRANSITION)
	var notes: Array = []
	if map.id == "KA-02" and GameState.add_key_item("item_railway_token"):
		# Handover rule: the railway token is added before Reno leaves home.
		GameState.set_flag("reno_token_obtained")
		notes.append("Got the Old Railway Token. (Key item)")
	await travel(door["to_map"], door["to_spawn"], notes)


## Fades to another map, autosaves once it's safe, then runs its on_enter scene.
func travel(map_id: String, spawn: String, notes: Array = []) -> void:
	if not transitioning:
		transitioning = true
		InputManager.push_mode(InputManager.Mode.TRANSITION)
	var t := create_tween()
	t.tween_property(fade, "modulate:a", 1.0, FADE_TIME)
	await t.finished
	GameState.set_spawn(map_id, spawn)
	load_map(map_id, spawn)
	t = create_tween()
	t.tween_property(fade, "modulate:a", 0.0, FADE_TIME)
	await t.finished
	InputManager.pop_mode(InputManager.Mode.TRANSITION)
	transitioning = false
	# Safe moment to autosave: the transition is over and nothing is mid-change.
	# Inside the Veil train there's no saving between scenes (Chapter 1 rule).
	if not map.no_autosave:
		Saves.autosave()
	if not notes.is_empty():
		dialogue.show_lines(notes)
	_run_on_enter()


## Instant map change without the fade (used by tests and debug tools).
func warp(map_id: String, spawn: String) -> void:
	GameState.set_spawn(map_id, spawn)
	load_map(map_id, spawn)
	_run_on_enter()
