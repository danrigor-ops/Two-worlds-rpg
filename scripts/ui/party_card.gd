class_name PartyCard
extends Control
## Portrait, name, level, HP and MP, as in the mockup. Bars glide to their new
## value, with a pale trail showing what was just lost. Used in battle and in
## the Party menu.

const STATUS_ICONS := ["poison", "slow", "fog", "soaked", "shielded"]

var char_id := ""
var title := ""
var level := 1
var hp := 0
var max_hp := 1
var mp := 0
var max_mp := 1
var note := ""            # replaces "Lv 3" (e.g. "Reserve")
var status: Array = []    # status names, plus "guard"
var active := false       # this member's turn, or the menu cursor

var _hp_shown := -1.0
var _hp_ghost := -1.0
var _mp_shown := -1.0
var _shake := 0.0
var _home := Vector2.ZERO


func setup(id: String, name: String, rect: Rect2) -> PartyCard:
	char_id = id
	title = name
	position = rect.position
	size = rect.size
	_home = rect.position
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	return self


func set_stats(s: Dictionary) -> void:
	hp = int(s["hp"])
	max_hp = maxi(1, int(s["max_hp"]))
	mp = int(s["mp"])
	max_mp = maxi(1, int(s["max_mp"]))
	level = int(s.get("level", level))
	if _hp_shown < 0.0:
		_hp_shown = hp
		_hp_ghost = hp
		_mp_shown = mp
	queue_redraw()


func shake() -> void:
	_shake = 0.3


func _process(delta: float) -> void:
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta)
		position = _home + Vector2(roundf(sin(_shake * 70.0) * 10.0 * _shake), 0)
	var moving := _hp_shown != hp or _mp_shown != mp or _hp_ghost != _hp_shown
	_hp_shown = move_toward(_hp_shown, hp, max_hp * delta * 2.5)
	_mp_shown = move_toward(_mp_shown, mp, max_mp * delta * 2.5)
	_hp_ghost = maxf(_hp_shown, move_toward(_hp_ghost, _hp_shown, max_hp * delta * 0.6))
	if moving or active or _shake > 0.0:
		queue_redraw()


func _draw() -> void:
	draw_style_box(Assets.frame("panel_card"), Rect2(Vector2.ZERO, size))
	if active:
		var glow := 0.45 + 0.35 * sin(Time.get_ticks_msec() / 160.0)
		draw_rect(Rect2(Vector2(7, 7), size - Vector2(14, 14)), Color(Color("#48e0d6"), glow), false, 1.0)
	var narrow := size.x < 140
	var p := 28.0 if narrow else minf(size.y - 16, 64.0)
	var at := Vector2(9, 9 if narrow else (size.y - p) / 2.0)
	var pic := Assets.portrait(char_id)
	if pic:
		draw_texture_rect(pic, Rect2(at, Vector2(p, p)), false, Color.WHITE if hp > 0 else Color(0.45, 0.45, 0.55))
		draw_rect(Rect2(at, Vector2(p, p)), Color("#bc7e26"), false, 1.0)
	var x := at.x + p + 5
	var right := size.x - 10
	var w := right - x
	var step := 18.0 if size.y >= 66 else 16.0
	var y := 20.0 if size.y >= 66 else 18.0
	var tag := note if note != "" else "Lv %d" % level
	UI.draw_text(self, Vector2(x, y), title)
	if not narrow or note != "":
		UI.draw_text(self, Vector2(x, y), tag, Assets.UI_SOFT, w, HORIZONTAL_ALIGNMENT_RIGHT)
	var low := float(hp) / max_hp <= 0.25
	_stat(x, y + step - 3, w, "HP", roundi(_hp_shown), max_hp, _hp_shown / max_hp, "bar_boss" if low else "bar_hp", _hp_ghost / max_hp)
	_stat(x, y + step * 2 - 3, w, "MP", roundi(_mp_shown), max_mp, _mp_shown / max_mp, "bar_mp", 0.0)
	var i := 0
	for s: String in status:
		var icon := Assets.ui("status_" + s)
		if icon:
			var spot := at + (Vector2(i * 11 - 3, p - 1) if narrow else Vector2(i * 13 - 2, p - 13))
			draw_texture(icon, spot)
			i += 1


func _stat(x: float, y: float, w: float, tag: String, v: int, top: int, share: float, fill: String, ghost: float) -> void:
	if UI.text_width("%s %d/%d" % [tag, v, top]) <= w:   # very large numbers need the room
		UI.draw_text(self, Vector2(x, y), tag, Assets.UI_GOLD if tag == "HP" else Color("#82e8ff"))
	UI.draw_text(self, Vector2(x, y), "%d/%d" % [v, top], Assets.UI_TEXT, w, HORIZONTAL_ALIGNMENT_RIGHT)
	var bar := Rect2(x - 1, y + 2, w + 2, 6)
	draw_style_box(Assets.frame("bar_frame"), bar)
	var inner := Rect2(bar.position + Vector2(1, 1), bar.size - Vector2(2, 2))
	if ghost > share:
		draw_rect(Rect2(inner.position, Vector2(roundf(inner.size.x * ghost), inner.size.y)), Color("#f4e4ba"))
	if share > 0.0:
		draw_texture_rect(Assets.ui(fill), Rect2(inner.position, Vector2(maxf(1.0, roundf(inner.size.x * share)), inner.size.y)), false)
