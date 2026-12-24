class_name UI
extends RefCounted
## Small helpers shared by every screen, so frames, text and bars match.

const SCREEN := Vector2(480, 270)


static func panel(frame: String, rect: Rect2) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", Assets.frame(frame))
	p.position = rect.position
	p.size = rect.size
	return p


static func label(rect: Rect2, text := "", color := Assets.UI_TEXT, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.theme = Assets.ui_theme
	l.position = rect.position
	l.size = rect.size
	l.text = text
	l.horizontal_alignment = align
	l.add_theme_color_override("font_color", color)
	return l


static func wrapped(rect: Rect2, color := Assets.UI_TEXT) -> Label:
	var l := label(rect, "", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.clip_text = true
	return l


## Dark outline, for text over the game world.
static func outlined(l: Label, width := 4) -> Label:
	l.add_theme_color_override("font_outline_color", Assets.UI_INK)
	l.add_theme_constant_override("outline_size", width)
	return l


## Covers the screen with a picture, dimmed by `shade` (0 = as painted).
static func backdrop(tex: Texture2D, shade := 0.0) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.size = SCREEN
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.modulate = Color.WHITE.darkened(shade)
	return t


static func text_width(text: String) -> float:
	return Assets.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, Assets.FONT_SIZE).x


## Draws one line of text with its baseline at pos.y.
static func draw_text(on: CanvasItem, pos: Vector2, text: String, color := Assets.UI_TEXT, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	on.draw_string(Assets.font, pos.round(), text, align, width, Assets.FONT_SIZE, color)


## A framed bar. `ghost` is the slower trailing value that shows what was just lost.
static func draw_bar(on: CanvasItem, rect: Rect2, share: float, fill: String, ghost := 0.0) -> void:
	on.draw_style_box(Assets.frame("boss_frame" if fill == "bar_boss" else "bar_frame"), rect)
	var inner := rect.grow(-2)
	var w := roundf(inner.size.x * clampf(share, 0.0, 1.0))
	if share > 0.0:
		w = maxf(1.0, w)
	var g := roundf(inner.size.x * clampf(ghost, 0.0, 1.0))
	if g > w:
		on.draw_rect(Rect2(inner.position + Vector2(w, 0), Vector2(g - w, inner.size.y)), Color("#f4e4ba"))
	if w > 0.0:
		on.draw_texture_rect(Assets.ui(fill), Rect2(inner.position, Vector2(w, inner.size.y)), false)
