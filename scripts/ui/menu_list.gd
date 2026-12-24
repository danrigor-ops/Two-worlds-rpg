class_name MenuList
extends Control
## A list of choices with a highlighted row and the kit's gold cursor.
## Rows: {"text", "enabled" (default true), "right" (text), "icon" (Texture2D)}.
## With `buttons` on, every row is drawn as a button (title menu, tabs).
## Rows that don't fit scroll, with small arrows at the edge.

var rows: Array = []
var index := 0
var row_height := 18
var gap := 0
var buttons := false
var centered := false
var active := true      # false: no cursor, and the current row is only tinted


func setup(rect: Rect2, height := 18) -> MenuList:
	position = rect.position
	size = rect.size
	row_height = height
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	return self


func set_rows(list: Array, at := 0) -> void:
	rows = list
	index = clampi(at, 0, maxi(0, rows.size() - 1))
	queue_redraw()


func select(at: int) -> void:
	index = at
	queue_redraw()


func visible_count() -> int:
	return maxi(1, floori((size.y + gap) / (row_height + gap)))


func first_row() -> int:
	return clampi(index - visible_count() / 2, 0, maxi(0, rows.size() - visible_count()))


func row_rect(i: int) -> Rect2:
	return Rect2(0, (i - first_row()) * (row_height + gap), size.x, row_height)


## The row under a point in this control's own coordinates, or -1.
func row_at(point: Vector2) -> int:
	for i in range(first_row(), mini(rows.size(), first_row() + visible_count())):
		if row_rect(i).has_point(point):
			return i
	return -1


func _draw() -> void:
	var first := first_row()
	var last := mini(rows.size(), first + visible_count())
	for i in range(first, last):
		var row: Dictionary = rows[i]
		var r := row_rect(i)
		var on: bool = row.get("enabled", true)
		var here := i == index
		if buttons or (here and active):
			draw_style_box(Assets.frame("button_selected" if here else ("button" if on else "button_disabled")), r)
		var color := Assets.UI_TEXT if on else Assets.UI_OFF
		if here and not active:
			color = Assets.UI_GOLD
		var x := r.position.x + 8.0
		if row.get("icon"):
			var icon: Texture2D = row["icon"]
			draw_texture(icon, Vector2(x - 4, r.position.y + (r.size.y - icon.get_height()) / 2.0).round())
			x += icon.get_width() + (0 if icon.get_width() > 16 else 3)
		var base := r.position.y + floorf(r.size.y / 2.0) + 5.0
		var right: String = row.get("right", "")
		var right_w := UI.text_width(right) if right != "" else 0.0
		if right != "":
			UI.draw_text(self, Vector2(r.end.x - 8 - right_w, base), right, color)
		var room := r.end.x - 5 - x - (right_w + 6 if right != "" else 0.0)
		if here and active:   # a small shadow keeps text readable on teal
			UI.draw_text(self, Vector2(x + 1, base + 1), row["text"], Color(Assets.UI_INK, 0.6), room, HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT)
		UI.draw_text(self, Vector2(x, base), row["text"], color, room, HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT)
		if here and active:
			var cur := Assets.ui("cursor" if row_height >= 24 else "cursor_small")
			draw_texture(cur, Vector2(r.position.x - cur.get_width() + 5, r.position.y + (r.size.y - cur.get_height()) / 2.0).round())
	if first > 0:
		draw_set_transform(Vector2(size.x - 12, 2), 0.0, Vector2(1, -1))
		draw_texture(Assets.ui("arrow_next"), Vector2(0, -6))
		draw_set_transform(Vector2.ZERO)
	if last < rows.size():
		draw_texture(Assets.ui("arrow_next"), Vector2(size.x - 12, size.y - 7))
