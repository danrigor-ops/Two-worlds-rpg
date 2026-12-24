class_name BattleHud
extends Control
## Everything drawn over the battlefield: the message bar, turn order, enemy
## and boss HP, the command menu, party cards and the big "PERFECT!" banner.
## It only shows state; Battle decides what happens.

const CARDS_Y := 198.0
const BOSS_X := 280.0      # right of the boss's picture, above the heroes
const BOSS_BAR_W := 150.0
const ORDER_ROW := 4       # turn order heads per row in a boss fight, left of the picture
const BANNERS := {"perfect": ["PERFECT!", "#ffe582"], "good": ["Good!", "#48e0d6"]}

var cards := {}            # hero id -> PartyCard
var menu_panel: Panel
var menu: MenuList
var target_id := ""        # enemy with the pointer over it
var actor_id := ""

var _message: Panel
var _text: Label
var _hint: Label
var _enemies: Array = []   # [{"unit", "sprite", "boss", "shown", "ghost"}]
var _order: Array = []     # units still to act this round
var _banner := ""
var _banner_t := 1.0
var _time := 0.0


func _ready() -> void:
	size = UI.SCREEN
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_message = UI.panel("message_bar", Rect2(6, 4, 468, 24))
	add_child(_message)
	_text = UI.label(Rect2(12, 1, 446, 20))
	_text.clip_text = true
	_message.add_child(_text)
	_hint = UI.outlined(UI.label(Rect2(12, 29, 456, 20), "", Assets.UI_GOLD))
	add_child(_hint)
	menu_panel = UI.panel("panel_menu", Rect2(6, 150, 112, 114))
	menu_panel.visible = false
	add_child(menu_panel)
	menu = MenuList.new()
	menu_panel.add_child(menu)


func message(text: String) -> void:
	_text.text = text


func hint(text: String) -> void:
	_hint.text = text
	queue_redraw()


## Up to three cards, right-aligned like the mockup.
func set_heroes(heroes: Array) -> void:
	for c: PartyCard in cards.values():
		c.queue_free()
	cards.clear()
	var n := heroes.size()
	var w := 118.0 if n >= 3 else 176.0
	for i in n:
		var u: Dictionary = heroes[i]
		var card := PartyCard.new().setup(u["id"], u["name"], Rect2(474 - (n - i) * (w + 1), CARDS_Y, w, 68))
		card.level = int(u.get("level", 1))
		add_child(card)
		move_child(card, 0)
		cards[u["id"]] = card


func set_enemies(list: Array) -> void:
	_enemies = list
	for e: Dictionary in _enemies:
		if not e.has("shown"):
			e["shown"] = float(e["unit"]["hp"])
			e["ghost"] = e["shown"]


func refresh(heroes: Array, order: Array) -> void:
	_order = order
	for u: Dictionary in heroes:
		var card: PartyCard = cards.get(u["id"])
		if card:
			card.set_stats(u)
			card.status = u["status"].keys() + (["guard"] if u["guarding"] else [])
			card.active = u["id"] == actor_id
	queue_redraw()


func open_menu(items: Array, at: int) -> void:
	var w := 0.0
	for it: Dictionary in items:
		w = maxf(w, UI.text_width(it["text"]) + (UI.text_width(it["right"]) + 14.0 if it.get("right", "") != "" else 0.0))
	w = maxf(112.0, w + 52.0)
	var h := mini(items.size(), 7) * 18.0 + 20.0
	menu_panel.size = Vector2(w, h)
	# Wide menus sit above the party cards; the command menu sits beside them.
	menu_panel.position = Vector2(6, (264.0 if w <= 112.0 or cards.size() < 3 and w < 118.0 else CARDS_Y - 2.0) - h)
	menu.setup(Rect2(24, 10, w - 34, h - 20), 18)
	menu.set_rows(items, at)
	menu_panel.visible = true


func close_menu() -> void:
	menu_panel.visible = false
	target_id = ""


func banner(judgement: String) -> void:
	if BANNERS.has(judgement):
		_banner = judgement
		_banner_t = 0.0


func _process(delta: float) -> void:
	_time += delta
	_banner_t += delta
	for e: Dictionary in _enemies:
		var u: Dictionary = e["unit"]
		e["shown"] = move_toward(e["shown"], u["hp"], u["max_hp"] * delta * 2.5)
		e["ghost"] = maxf(e["shown"], move_toward(e["ghost"], e["shown"], u["max_hp"] * delta * 0.5))
	queue_redraw()


func _draw() -> void:
	_draw_order()
	for e: Dictionary in _enemies:
		if not is_instance_valid(e["sprite"]):
			continue
		if e["boss"]:
			_draw_boss(e)
		elif e["unit"]["hp"] > 0 or e["shown"] > 0.0:
			_draw_plate(e)
		if e["unit"]["id"] == target_id:
			_draw_pointer(e)
	if _banner_t < 0.8:
		_draw_banner()


func _draw_plate(e: Dictionary) -> void:
	var u: Dictionary = e["unit"]
	var at: Vector2 = e["sprite"].home + Vector2(-28, 6)
	UI.draw_bar(self, Rect2(at.round(), Vector2(56, 8)), e["shown"] / u["max_hp"], "bar_hp", e["ghost"] / u["max_hp"])
	_draw_status(u, at + Vector2(58, -4))


func _draw_boss(e: Dictionary) -> void:
	var u: Dictionary = e["unit"]
	var tag := boss_tag(u["name"], _top())
	draw_style_box(Assets.frame("name_tag"), tag)
	draw_texture(Assets.ui("icon_boss_crest"), tag.position - Vector2(3, 5))
	UI.draw_text(self, tag.position + Vector2(25, 17), u["name"], Assets.UI_GOLD)
	var under := tag.position + Vector2(2, 24)
	UI.draw_bar(self, Rect2(under, Vector2(BOSS_BAR_W, 12)), e["shown"] / u["max_hp"], "bar_boss", e["ghost"] / u["max_hp"])
	_draw_status(u, under + Vector2(BOSS_BAR_W + 3, -3))


## Below the message bar, and below the hint when there is one.
func _top() -> float:
	return 48.0 if _hint.text != "" else 31.0


static func boss_tag(boss_name: String, y: float) -> Rect2:
	var w := maxf(154.0, UI.text_width(boss_name) + 36.0)
	return Rect2(minf(BOSS_X, 476.0 - w), y, w, 24)   # the longest names start further left


func _boss_fight() -> bool:
	return _enemies.any(func(e: Dictionary) -> bool: return e["boss"])


func _draw_status(u: Dictionary, at: Vector2) -> void:
	var names: Array = u["status"].keys() + (["guard"] if u["guarding"] else [])
	for i in names.size():
		var icon := Assets.ui("status_" + str(names[i]))
		if icon:
			draw_texture(icon, (at + Vector2(i * 14, 0)).round())


func _draw_pointer(e: Dictionary) -> void:
	var sprite: BattleSprite = e["sprite"]
	var u: Dictionary = e["unit"]
	var cur := Assets.ui("cursor")
	var at := sprite.middle() + Vector2(-sprite.height * 0.42 - 26 + sin(_time * 7.0) * 3.0, -14)
	draw_texture(cur, at.round())
	if not e["boss"]:
		var tag := Rect2((sprite.top() + Vector2(-UI.text_width(u["name"]) / 2.0 - 14, -22)).round(), Vector2(UI.text_width(u["name"]) + 28, 24))
		tag.position.y = maxf(tag.position.y, 32.0)
		draw_style_box(Assets.frame("name_tag"), tag)
		UI.draw_text(self, tag.position + Vector2(14, 17), u["name"])


## Small heads, left to right in the order they will act. A boss's name plate
## takes the right side, so there they sit on the left.
func _draw_order() -> void:
	var boss := _boss_fight()
	for i in _order.size():
		var u: Dictionary = _order[i]
		var box := Rect2(474 - (_order.size() - i) * 26 + 2, 31, 24, 24)
		if boss:
			box.position = Vector2(6 + (i % ORDER_ROW) * 26, _top() + (i / ORDER_ROW) * 26)
		var pic := Assets.portrait(u.get("char_id", u["id"]))
		draw_rect(box, Color("#f0bc4c") if i == 0 else (Color("#82e8ff") if u["side"] == "hero" else Color("#e43636")))
		draw_rect(box.grow(-1), Assets.UI_INK)
		if pic:
			draw_texture_rect(pic, box.grow(-2), false)


func _draw_banner() -> void:
	var lettering := Assets.find_art("ui", "word_" + _banner)
	var pop := 1.0 + 0.5 * maxf(0.0, 1.0 - _banner_t / 0.12)
	var fade := clampf((0.8 - _banner_t) / 0.2, 0.0, 1.0)
	draw_set_transform(Vector2(240, 78), -0.05, Vector2(pop, pop))
	if lettering:
		draw_texture(lettering, -lettering.get_size() / 2.0, Color(1, 1, 1, fade))
	else:
		var text: String = BANNERS[_banner][0]
		var size2 := Assets.FONT_SIZE * 2
		var w := Assets.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size2).x
		draw_string_outline(Assets.font, Vector2(-w / 2, 10), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size2, 8, Color(Assets.UI_INK, fade))
		draw_string(Assets.font, Vector2(-w / 2, 10), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size2, Color(Color(BANNERS[_banner][1]), fade))
	draw_set_transform(Vector2.ZERO)
