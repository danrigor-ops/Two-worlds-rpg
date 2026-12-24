class_name PartyMember
extends CharacterBody2D
## A hero on the field map. The node's origin is at the character's feet.
## The leader moves with physics; the follower is placed on trail points.

const DIRS := {
	"down": Vector2(0, 1), "left": Vector2(-1, 0),
	"right": Vector2(1, 0), "up": Vector2(0, -1),
}

const CYCLE := 50.0       # pixels covered by one full cycle (two footsteps)
const REST := 0.1         # seconds without moving before standing still

var member_id := ""
var facing := "down"
var floats := false
var sprite: Sprite2D
var alert: Sprite2D      # "!" bubble (see Exploration._update_alerts)
var _frame_w := 32
var _frame_h := 40
var _order: Array = ["down", "left", "right", "up"]
var _moving := false
var _anim_time := 0.0
var _running := false
var _travelled := 0.0    # pixels moved; picks the step, so feet match the ground
var _rest := 0.0
var _still: Texture2D
var _steps := {}         # "walk" / "run" -> sheet with one row per step
var _shadow := true
var _shift := Vector2.ZERO   # a large picture (a lorry, a boat) set off from its tile
var _top := 0.0              # how far the "!" moves up for one


func setup(id: String) -> void:
	member_id = id
	name = id.capitalize()
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 2
	collision_mask = 1
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(10, 6)
	shape.shape = rect
	shape.position = Vector2(0, -3)
	add_child(shape)

	var a := Assets.character_entry(id)
	_frame_w = int(a.get("frame_width", 32))
	_frame_h = int(a.get("frame_height", 40))
	_order = a.get("frame_order", _order)
	floats = a.get("floats", false)
	sprite = Sprite2D.new()
	_still = Assets.texture(Assets.manifest["characters"][id])
	sprite.texture = _still
	for gait: String in ["walk", "run"]:
		var tex := Assets.gait(id, gait)
		if tex:
			_steps[gait] = tex
	# A standing sheet can also carry its own steps in extra rows.
	if _steps.is_empty() and _still.get_height() > _frame_h:
		_steps["walk"] = _still
	sprite.region_enabled = true
	sprite.centered = true
	sprite.offset = Vector2((0.5 - float(a.get("origin_x", 0.5))) * _frame_w, (0.5 - float(a.get("origin_y", 0.95))) * _frame_h)
	add_child(sprite)
	alert = Sprite2D.new()
	alert.texture = Assets.ui("bubble_alert")
	alert.visible = false
	alert.z_index = 6
	add_child(alert)
	_shadow = a.get("placeholder", {}).get("style", "") != "item"
	_update_frame()


## One large picture instead of four character frames. `shift` moves it away
## from the tile where people talk to it; at zero it stands centred on the tile.
func be_prop(picture: Texture2D, shift: Vector2) -> void:
	_still = picture
	_steps.clear()
	_order = []
	_frame_w = picture.get_width()
	_frame_h = picture.get_height()
	_shift = shift
	_top = maxf(0.0, _frame_h - 40.0)
	_shadow = false
	sprite.offset = Vector2(0, 4.0 - _frame_h / 2.0) + shift
	_update_frame()


## A soft shadow under the feet keeps characters on the ground.
func _draw() -> void:
	if _shadow:
		var dark := Color(0.04, 0.04, 0.12, 0.3)
		draw_rect(Rect2(-8, -4, 16, 4), dark)
		draw_rect(Rect2(-6, -5, 12, 6), dark)


func set_alert(on: bool) -> void:
	alert.visible = on


func facing_vector() -> Vector2:
	return DIRS[facing]


func face(dir: Vector2) -> void:
	if dir == Vector2.ZERO:
		return
	if absf(dir.x) > absf(dir.y):
		facing = "right" if dir.x > 0 else "left"
	else:
		facing = "down" if dir.y > 0 else "up"
	_update_frame()


func place_at(pos: Vector2, new_facing: String = "") -> void:
	global_position = pos
	velocity = Vector2.ZERO
	_moving = false
	_travelled = 0.0
	if new_facing in DIRS:
		facing = new_facing
	_update_frame()


## Moves with collision. Returns true if the character actually moved.
func walk(dir: Vector2, speed: float, running := false) -> bool:
	var before := global_position
	velocity = dir * speed
	move_and_slide()
	face(dir)
	return _moved(global_position - before, running)


## Follower movement: step straight onto a recorded trail point.
func follow_to(pos: Vector2, running := false) -> void:
	var d := pos - global_position
	if _moved(d, running):
		face(d)
	global_position = pos


func _moved(d: Vector2, running: bool) -> bool:
	if d.length_squared() <= 0.0001:
		return false
	_moving = true
	_running = running
	_rest = 0.0
	_travelled = fposmod(_travelled + d.length(), CYCLE)
	return true


func _process(delta: float) -> void:
	_anim_time += delta
	var y := 0.0
	_rest += delta
	if _rest > REST:
		_moving = false
		_travelled = 0.0
	if _moving:
		var lift := absf(sin(_travelled / CYCLE * TAU))
		if _steps.is_empty():
			y -= roundf(lift)
		elif _running:
			y -= roundf(lift * 2.0)
	_update_frame()
	if alert.visible:
		alert.position = _shift + Vector2(0, -48 - _top + roundf(sin(_anim_time * 4.0) * 1.5))
	if floats:
		y += roundf(sin(_anim_time * 3.0) * 1.0) - 1.0
	sprite.position = Vector2(0, y)


func _update_frame() -> void:
	if sprite == null:
		return
	var i := maxi(0, _order.find(facing))
	var sheet: Texture2D = _steps.get("run" if _running else "walk", _steps.get("walk", _still)) if _moving else _still
	sprite.texture = sheet
	var step := 0
	if _moving:
		var rows := maxi(1, sheet.get_height() / _frame_h)
		step = int(_travelled / CYCLE * rows) % rows
	sprite.region_rect = Rect2(i * _frame_w, step * _frame_h, _frame_w, _frame_h)
