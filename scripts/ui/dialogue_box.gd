class_name DialogueBox
extends CanvasLayer
## Plays dialogue scenes: lines with name and portrait, typewriter text,
## up to three choices, and story steps (flags, items, party joins).
## Owns input (DIALOGUE mode) while open.

signal finished
signal event(name: String)   # story events the field handles (e.g. "prologue_end")

const CHARS_PER_SEC := 45.0
const HISTORY_MAX := 50
const LINES := 3
const CHARS_PER_BLIP := 3
const BOX := Rect2(8, 184, 464, 80)

var history: Array[String] = []   # shown lines, newest last (for a future log screen)
var panel: Panel
var name_tag: Panel
var name_label: Label
var text_label: Label
var arrow: TextureRect
var portrait: TextureRect        # framed head inside the box
var portrait_frame: Panel
var bust: TextureRect            # large picture standing behind the box
var choice_panel: Panel
var choice_list: MenuList

var _queue: Array = []
var _on_done := Callable()
var _choices: Array = []
var _typing := 0.0
var _voice := 1.0            # how high this speaker's typing sounds; 0 is silent
var _blink := 0.0


func _ready() -> void:
	layer = 10
	bust = TextureRect.new()
	bust.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bust)
	panel = UI.panel("panel_dialogue", BOX)
	add_child(panel)
	portrait = TextureRect.new()
	portrait.position = Vector2(12, 8)
	portrait.size = Vector2(64, 64)
	panel.add_child(portrait)
	portrait_frame = UI.panel("frame_portrait", Rect2(9, 5, 70, 70))
	panel.add_child(portrait_frame)
	name_tag = UI.panel("name_tag", Rect2(24, BOX.position.y - 17, 80, 24))
	add_child(name_tag)
	name_label = UI.label(Rect2(0, 1, 80, 20), "", Assets.UI_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	name_tag.add_child(name_label)
	text_label = UI.wrapped(Rect2(20, 14, 420, 56))
	panel.add_child(text_label)
	arrow = TextureRect.new()
	arrow.texture = Assets.ui("arrow_next")
	arrow.position = Vector2(BOX.size.x - 26, BOX.size.y - 19)
	panel.add_child(arrow)
	choice_panel = UI.panel("panel_menu", Rect2(300, 100, 160, 60))
	add_child(choice_panel)
	choice_list = MenuList.new()
	choice_panel.add_child(choice_list)
	visible = false
	choice_panel.visible = false


func is_open() -> bool:
	return visible


## Plays a scene by id from content/dialogue.
func play_scene(scene_id: String, on_done := Callable()) -> void:
	Audio.start_scene(scene_id)
	play(Dialogue.scene(scene_id), on_done)


## Plays plain narrator lines (signs, notices).
func show_lines(lines: Array, on_done := Callable()) -> void:
	var steps: Array = []
	for l in lines:
		steps.append({"speaker": "narrator", "text": str(l)})
	play(steps, on_done)


func play(steps: Array, on_done := Callable()) -> void:
	if visible:
		# Already open: queue after the current conversation.
		_queue.append_array(steps)
		return
	_queue = steps.duplicate()
	_on_done = on_done
	visible = true
	InputManager.push_mode(InputManager.Mode.DIALOGUE)
	_advance()


func _advance() -> void:
	while not _queue.is_empty():
		var step: Dictionary = _queue.pop_front()
		if not GameState.conditions_met(step):
			continue
		if step.has("text"):
			_show_line(step)
			return
		if step.has("choice"):
			_show_choice(step["choice"])
			return
		if step.has("goto"):
			# Shared lines: continue with another scene's steps.
			Audio.start_scene(step["goto"])
			var more := Dialogue.scene(step["goto"]).duplicate()
			more.append_array(_queue)
			_queue = more
			continue
		_apply(step)
	_close()


func _apply(step: Dictionary) -> void:
	if step.has("item") or (step.has("key_item") and not GameState.has_key_item(step["key_item"])):
		Audio.sfx("item_get")
	if step.has("set_flag"):
		Audio.flag_set(step["set_flag"])
		GameState.set_flag(step["set_flag"])
	if step.has("toggle_flag"):
		GameState.set_flag(step["toggle_flag"], not GameState.get_flag(step["toggle_flag"]))
	if step.has("key_item"):
		GameState.add_key_item(step["key_item"])
	if step.has("take_key_item"):
		GameState.remove_key_item(step["take_key_item"])
	if step.has("item"):
		GameState.add_item(step["item"], int(step.get("count", 1)))
	if step.has("join"):
		GameState.add_member(step["join"])
	if step.has("event"):
		event.emit(step["event"])
	if step.has("quest"):
		GameState.set_quest_state(step["quest"], step.get("state", "active"))


func _show_line(step: Dictionary) -> void:
	var sp := Dialogue.speaker(step.get("speaker", "narrator"))
	var who: String = sp.get("name", "")
	_show_speaker(sp)
	_voice = 0.0 if who == "" else 0.75 + float(posmod(who.hash(), 8)) * 0.08
	name_label.text = who
	name_tag.visible = who != ""
	name_tag.size.x = maxf(64.0, UI.text_width(who) + 30.0)
	name_label.size.x = name_tag.size.x
	var left := 90.0 if portrait.visible else 22.0
	name_tag.position.x = BOX.position.x + left - 10.0
	text_label.position = Vector2(left, 13)
	text_label.size = Vector2(BOX.size.x - left - 24.0, 56)
	var pages := split_pages(step["text"], text_label.size.x)
	if pages.size() > 1:
		var rest: Array = []
		for p in pages.slice(1):
			rest.append({"speaker": step.get("speaker", "narrator"), "text": p, "continued": true})
		_queue = rest + _queue
	text_label.text = pages[0]
	text_label.visible_ratio = 0.0
	_typing = 0.0
	if float(GameState.setting("text_speed")) <= 0.0:
		text_label.visible_ratio = 1.0
	if step.get("continued", false):
		return   # the log already has the whole line
	history.append(("%s: " % who if who != "" else "") + step["text"])
	if history.size() > HISTORY_MAX:
		history.pop_front()


## Cuts a long line into boxfuls, after a full stop where there's a good one.
static func split_pages(text: String, width: float) -> PackedStringArray:
	var pages: PackedStringArray = []
	var page := ""
	for word in text.split(" "):
		var longer := word if page == "" else page + " " + word
		if page != "" and not _fits(longer, width):
			var stop := maxi(page.rfind(". "), maxi(page.rfind("? "), page.rfind("! ")))
			if stop > page.length() / 2:
				pages.append(page.left(stop + 1))
				longer = page.substr(stop + 2) + " " + word
			else:
				pages.append(page)
				longer = word
		page = longer
	pages.append(page)
	return pages


static func _fits(text: String, width: float) -> bool:
	var line := Assets.font.get_height(Assets.FONT_SIZE)
	return Assets.font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, Assets.FONT_SIZE).y <= LINES * line + 1.0


## A waist-up picture stands behind the box when there is one (heroes other
## than Reno on the right, so a conversation has two sides). Everyone else
## gets a framed head inside the box.
func _show_speaker(sp: Dictionary) -> void:
	var char_id: String = sp.get("character", "")
	var known: bool = Assets.manifest.get("characters", {}).has(char_id)
	var big := Assets.bust(char_id) if known else null
	bust.visible = big != null
	if big:
		bust.texture = big
		bust.size = big.get_size()
		var on_right := char_id != "reno"
		bust.position = Vector2(UI.SCREEN.x - big.get_width() - 24 if on_right else 24.0, BOX.position.y + 6 - big.get_height())
	portrait.visible = known and big == null
	portrait_frame.visible = portrait.visible
	if portrait.visible:
		portrait.texture = Assets.portrait(char_id)


func _show_choice(options: Array) -> void:
	_choices = options
	var w := 0.0
	for o: Dictionary in options:
		w = maxf(w, UI.text_width(str(o["text"])))
	w = minf(w + 62.0, 440.0)
	var h := 20.0 * options.size() + 20.0
	choice_panel.size = Vector2(w, h)
	choice_panel.position = Vector2(468.0 - w, BOX.position.y - h - 4.0)
	choice_list.setup(Rect2(26, 10, w - 38, h - 20), 20)
	choice_list.set_rows(options.map(func(o: Dictionary) -> Dictionary: return {"text": str(o["text"])}))
	choice_panel.visible = true


func _process(delta: float) -> void:
	if not visible:
		return
	var mode := InputManager.Mode.DIALOGUE
	if choice_panel.visible:
		if InputManager.just_pressed("move_down", mode):
			Audio.sfx("ui_move")
			choice_list.select((choice_list.index + 1) % _choices.size())
		elif InputManager.just_pressed("move_up", mode):
			Audio.sfx("ui_move")
			choice_list.select(posmod(choice_list.index - 1, _choices.size()))
		elif InputManager.just_pressed("confirm", mode):
			Audio.sfx("ui_confirm")
			choose(choice_list.index)
		return
	if text_label.visible_ratio < 1.0:
		var shown := int(_typing)
		_typing += delta * CHARS_PER_SEC * float(GameState.setting("text_speed"))
		text_label.visible_characters = int(_typing)
		if _voice > 0.0 and int(_typing) / CHARS_PER_BLIP > shown / CHARS_PER_BLIP:
			Audio.sfx("text", 0.04, _voice)
		if text_label.visible_characters >= text_label.get_total_character_count():
			text_label.visible_ratio = 1.0
	_blink += delta
	arrow.visible = text_label.visible_ratio >= 1.0 and int(_blink * 3.0) % 2 == 0
	if InputManager.just_pressed("confirm", mode) or InputManager.just_pressed("cancel", mode):
		if text_label.visible_ratio < 1.0:
			text_label.visible_ratio = 1.0
		else:
			Audio.sfx("text_next")
			_advance()


func choose(index: int) -> void:
	var opt: Dictionary = _choices[index]
	history.append("> " + str(opt["text"]))
	choice_panel.visible = false
	var then: Array = opt.get("then", [])
	_queue = then + _queue
	_advance()


func _close() -> void:
	visible = false
	choice_panel.visible = false
	Audio.end_scene()
	InputManager.pop_mode(InputManager.Mode.DIALOGUE)
	var cb := _on_done
	_on_done = Callable()
	if cb.is_valid():
		cb.call()
	finished.emit()
