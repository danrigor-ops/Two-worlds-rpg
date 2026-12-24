class_name CutIn
extends Control
## The full-screen moment before a team skill, as in the mockup's Spirit
## Cyclone panel. Uses assets/scenes/team_<skill>.png, else a painted swirl
## with the heroes in the middle.

const SWIRL := "
shader_type canvas_item;
uniform vec4 deep : source_color;
uniform vec4 glow : source_color;
void fragment() {
	vec2 p = (floor(UV * vec2(240.0, 135.0)) / vec2(240.0, 135.0) - 0.5) * vec2(1.78, 1.0);
	float r = length(p);
	float a = atan(p.y, p.x);
	float bands = sin(a * 3.0 + log(r + 0.05) * 9.0 - TIME * 9.0) * 0.5 + 0.5;
	float fine = sin(a * 5.0 + log(r + 0.05) * 17.0 - TIME * 14.0) * 0.5 + 0.5;
	float k = floor((bands * 0.7 + fine * 0.3) * 5.0) / 5.0;
	COLOR = vec4(mix(deep.rgb, glow.rgb, k) + vec3(smoothstep(0.35, 0.0, r) * 0.35), 1.0);
}"
const COLORS := {
	"spirit_cyclone": ["#0c3a5c", "#7ff0b0"],
	"guardian_bloom": ["#4a1a58", "#ffb0d0"],
	"promise_renewed": ["#5a3010", "#ffe9a0"],
}


func play(skill_id: String, title: String, users: Array, time: float) -> void:
	size = UI.SCREEN
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var art := Assets.find_art("scenes", "team_" + skill_id)
	if art:
		add_child(UI.backdrop(art))
	else:
		var c: Array = COLORS.get(skill_id, COLORS["spirit_cyclone"])
		var shader := Shader.new()
		shader.code = SWIRL
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("deep", Color(c[0]))
		mat.set_shader_parameter("glow", Color(c[1]))
		var bg := ColorRect.new()
		bg.size = UI.SCREEN
		bg.material = mat
		add_child(bg)
		for i in users.size():
			var pic := Assets.bust(users[i])
			var t := TextureRect.new()
			t.texture = pic if pic else Assets.portrait(users[i])
			t.size = t.texture.get_size()
			t.position = Vector2(240 + (i - (users.size() - 1) / 2.0) * 170 - t.size.x / 2, 270 - t.size.y)
			var from := t.position
			t.position.x += -140 if i == 0 else 140
			add_child(t)
			create_tween().tween_property(t, "position", from, time * 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var name_label := UI.outlined(UI.label(Rect2(0, 24, 480, 44), title + "!", Assets.UI_GOLD, HORIZONTAL_ALIGNMENT_CENTER), 10)
	name_label.add_theme_font_size_override("font_size", Assets.FONT_SIZE * 2)
	name_label.pivot_offset = Vector2(240, 22)
	name_label.rotation = -0.05
	add_child(name_label)
	modulate.a = 0.0
	var t2 := create_tween()
	t2.tween_property(self, "modulate:a", 1.0, time * 0.12)
	t2.tween_interval(time * 0.7)
	t2.tween_property(self, "modulate:a", 0.0, time * 0.18)
	await t2.finished
	queue_free()
