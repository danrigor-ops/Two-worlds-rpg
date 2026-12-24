class_name BattleSprite
extends Node2D
## One fighter on the battlefield. The origin is at the feet. Handles idle
## breathing, lunges, recoil, the white hit flash, charging and defeat. None of
## these are waited on, so they never slow the turn loop.

const SHADER := "
shader_type canvas_item;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0);
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;
uniform float cell = 2.0;
void fragment() {
	vec4 c = COLOR;   // the texture, already tinted by modulate
	vec2 p = floor(UV / TEXTURE_PIXEL_SIZE / cell);
	float n = fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
	float edge = step(n, dissolve + 0.12) * step(0.001, dissolve);
	c.rgb = mix(c.rgb, flash_color.rgb, max(flash, edge));
	c.a *= step(dissolve, n);
	COLOR = c;
}"

static var _shader: Shader

var home := Vector2.ZERO
var height := 80.0          # visible height, for aiming rings and numbers
var side := "hero"
var floats := false
var charging := false       # a telegraphed attack is on its way
var down := false
var body: Sprite2D

var _time := 0.0
var _base_scale := 1.0
var _shadow_w := 40.0
var _mat: ShaderMaterial
var _move: Tween
var _flash: Tween


func setup(char_id: String, which: String, boss: bool, at: Vector2) -> BattleSprite:
	side = which
	home = at
	position = at
	_time = at.x * 0.03   # so they don't all breathe together
	floats = Assets.character_entry(char_id).get("floats", false)
	var art := Assets.battle_sprite(char_id, which, boss)
	_base_scale = float(art["scale"])
	var px: Vector2 = art["region"].size
	height = px.y * _base_scale * (0.92 if _base_scale > 1.0 else 0.86)
	_shadow_w = px.x * _base_scale * 0.55
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	_mat = ShaderMaterial.new()
	_mat.shader = _shader
	_mat.set_shader_parameter("cell", 1.0 if _base_scale > 1.0 else 2.0)
	body = Sprite2D.new()
	body.texture = art["texture"]
	body.region_enabled = true
	body.region_rect = art["region"]
	body.flip_h = art["flip"]
	body.scale = Vector2.ONE * _base_scale
	body.offset = Vector2(0, -px.y / 2.0 + 2.0)
	body.material = _mat
	add_child(body)
	return self


## Where rings, sparks and numbers belong.
func middle() -> Vector2:
	return home - Vector2(0, height * 0.5)


func top() -> Vector2:
	return home - Vector2(0, height)


func _process(delta: float) -> void:
	_time += delta
	if down:
		return
	# Breathing: one pixel of squash, feet planted. Floating spirits bob instead.
	var breath := 0.5 + 0.5 * sin(_time * 2.6)
	body.scale.y = _base_scale * (1.0 - 0.018 * breath)
	body.position.y = roundf(sin(_time * 2.2) * 2.0) - 4.0 if floats else 0.0
	if charging:
		_mat.set_shader_parameter("flash_color", Color("#ff5a3c"))
		_mat.set_shader_parameter("flash", 0.2 + 0.2 * sin(_time * 9.0))
	queue_redraw()


func _draw() -> void:
	if down and side == "enemy":
		return
	var w := _shadow_w
	draw_rect(Rect2(-w / 2, -3, w, 6), Color(0.03, 0.03, 0.1, 0.3))
	draw_rect(Rect2(-w / 2 + 4, -5, w - 8, 10), Color(0.03, 0.03, 0.1, 0.3))


func _new_move() -> Tween:
	if _move:
		_move.kill()
	_move = create_tween()
	return _move


## Steps toward a point (close range) or just forward a little (spells).
func lunge(toward: Vector2, close: bool, time: float) -> Tween:
	var t := _new_move()
	var dir := signf(toward.x - home.x)
	var goal := home.lerp(toward, 0.55) if close else home + Vector2(dir * 18.0, 0)
	t.tween_property(self, "position", home - Vector2(dir * 7.0, 0), time * 0.35).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "position", goal, time * 0.65).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	return t


func go_home(time: float) -> Tween:
	var t := _new_move()
	t.tween_property(self, "position", home, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	return t


func hit(strength: float) -> void:
	flash(Color.WHITE, 0.22)
	var away := -10.0 if side == "enemy" else 10.0
	var t := _new_move()
	t.tween_property(self, "position", home + Vector2(away * strength, 0), 0.05)
	t.tween_property(self, "position", home + Vector2(away * strength * 0.6, 0), 0.06)
	t.tween_property(self, "position", home, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func dodge() -> void:
	var t := _new_move()
	t.tween_property(self, "position", home + Vector2(26.0 if side == "hero" else -26.0, 0), 0.1).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "position", home, 0.25)


func hop() -> void:
	var t := _new_move()
	for i in 2:
		t.tween_property(self, "position", home - Vector2(0, 14), 0.14).set_ease(Tween.EASE_OUT)
		t.tween_property(self, "position", home, 0.14).set_ease(Tween.EASE_IN)


func flash(color: Color, time: float) -> void:
	if _flash:
		_flash.kill()
	_mat.set_shader_parameter("flash_color", color)
	_mat.set_shader_parameter("flash", 0.95 if GameState.setting("flashes") else 0.35)
	_flash = create_tween()
	_flash.tween_interval(time * 0.35)
	_flash.tween_method(func(v: float) -> void: _mat.set_shader_parameter("flash", v), 0.6 if GameState.setting("flashes") else 0.2, 0.0, time * 0.65)


func stop_charging() -> void:
	charging = false
	_mat.set_shader_parameter("flash", 0.0)


## Heroes slump and turn grey; enemies crumble into light.
func fall() -> void:
	if down:
		return
	stop_charging()
	down = true
	queue_redraw()
	var t := create_tween()
	if side == "hero":
		t.set_parallel()
		t.tween_property(body, "rotation", deg_to_rad(80), 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		t.tween_property(body, "modulate", Color(0.5, 0.5, 0.62), 0.35)
	else:
		t.tween_method(func(v: float) -> void: _mat.set_shader_parameter("dissolve", v), 0.0, 1.0, 0.7)
		t.tween_callback(hide)


func appear() -> void:
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.3)
