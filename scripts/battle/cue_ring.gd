extends Node2D
## The timing cue: a ring that shrinks onto the A button. Press A as it
## closes. The outer band marks where Good starts and the inner one Perfect,
## so wider timing windows (Options) can be seen as well as felt.

const CLOSED := 15.0
const OPEN := 58.0

var progress := 0.0   # 0 = just appeared, 1 = closed (the cue moment)
var lead_ms := 650.0
var window := 1.0


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _radius(ms_left: float) -> float:
	return lerpf(CLOSED, OPEN, clampf(ms_left / lead_ms, 0.0, 1.0))


func _draw() -> void:
	var left := (1.0 - progress) * lead_ms
	var r := _radius(left)
	var good := _radius(Combat.GOOD_MS * window)
	var perfect := _radius(Combat.PERFECT_MS * window)
	draw_circle(Vector2.ZERO, good, Color(0.06, 0.07, 0.13, 0.45))
	draw_arc(Vector2.ZERO, good, 0.0, TAU, 40, Color(0.98, 0.98, 0.96, 0.45), 1.0)
	draw_arc(Vector2.ZERO, (CLOSED + perfect) / 2.0, 0.0, TAU, 40, Color("#f0bc4c", 0.55), perfect - CLOSED)
	var button := Assets.ui("button_a")
	draw_texture_rect(button, Rect2(-14, -14, 28, 28), false)
	var color := Color.WHITE
	if absf(left) <= Combat.PERFECT_MS * window:
		color = Color("#ffe582")
	elif absf(left) <= Combat.GOOD_MS * window:
		color = Color("#48e0d6")
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, Assets.UI_INK, 6.0)
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, color, 3.0)
