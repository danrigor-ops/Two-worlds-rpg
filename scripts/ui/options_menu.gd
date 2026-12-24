class_name OptionsMenu
extends CanvasLayer
## The Options screen, opened from the title, the System menu or a battle.
## Up/down picks an option, left/right changes it, B closes.

signal closed

var _list: MenuList
var _help: Label
var _defs: Array = []


func _ready() -> void:
	layer = 40
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.04, 0.1, 0.7)
	shade.size = UI.SCREEN
	add_child(shade)
	add_child(UI.panel("panel_menu", Rect2(60, 8, 360, 254)))
	add_child(UI.label(Rect2(78, 15, 200, 20), "Options", Assets.UI_GOLD))
	_list = MenuList.new().setup(Rect2(84, 36, 318, 180), 18)
	add_child(_list)
	_help = UI.wrapped(Rect2(78, 218, 324, 36), Assets.UI_SOFT)
	add_child(_help)
	visible = false


func open() -> void:
	_defs = Options.available()
	Audio.sfx("ui_open")
	visible = true
	InputManager.push_mode(InputManager.Mode.OPTIONS)
	_refresh(0)


func close() -> void:
	Audio.sfx("ui_close")
	visible = false
	InputManager.pop_mode(InputManager.Mode.OPTIONS)
	closed.emit()


func _process(_delta: float) -> void:
	if not visible:
		return
	var m := InputManager.Mode.OPTIONS
	if InputManager.just_pressed("cancel", m) or InputManager.just_pressed("menu", m):
		close()
	elif InputManager.just_pressed("move_down", m):
		Audio.sfx("ui_move")
		_refresh(posmod(_list.index + 1, _list.rows.size()))
	elif InputManager.just_pressed("move_up", m):
		Audio.sfx("ui_move")
		_refresh(posmod(_list.index - 1, _list.rows.size()))
	elif InputManager.just_pressed("move_left", m):
		_change(-1)
	elif InputManager.just_pressed("move_right", m):
		_change(1)
	elif InputManager.just_pressed("confirm", m):
		if _list.index == _defs.size():
			Options.reset()
			Audio.sfx("ui_confirm")
			_refresh(_list.index)
		else:
			_change(1)


func _change(dir: int) -> void:
	if _list.index < _defs.size():
		Options.step(_defs[_list.index]["key"], dir)
		Audio.sfx("ui_confirm")
		_refresh(_list.index)


func _refresh(at: int) -> void:
	var rows: Array = _defs.map(func(d: Dictionary) -> Dictionary:
		return {"text": d["name"], "right": "< %s >" % Options.label(d["key"])})
	rows.append({"text": "Reset to defaults"})
	_list.set_rows(rows, at)
	_help.text = _defs[at]["help"] if at < _defs.size() else "Puts every option back to how it started."
