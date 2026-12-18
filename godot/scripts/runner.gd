extends Node2D

signal hud_changed(data: Dictionary)
signal finished(result: Dictionary)
signal failed

const W := 1280.0
const H := 720.0
const GROUND_Y := 565.0
const PLAYER_X := 340.0
const GRAVITY := 2050.0

var stage_index := 0
var stage: Dictionary = {}
var length := 15000.0
var world_x := 0.0
var speed := 330.0
var running := false
var autoplay := false
var audio: Node

var player_y := GROUND_Y
var vy := 0.0
var grounded := true
var jumps := 0
var coyote := 0.0
var jump_buffer := 0.0
var punch_timer := 0.0
var punch_cooldown := 0.0
var hurt_timer := 0.0
var invincible := 0.0
var freeze_timer := 0.0
var run_time := 0.0

var hearts := 4
var jelly_count := 0
var total_jelly := 1
var score := 0
var magnet_timer := 0.0
var shoes_timer := 0.0
var giant_timer := 0.0
var combo := 0
var combo_timer := 0.0
var fever_timer := 0.0
var bonus_score := 0

var entities: Array = []
var gaps: Array = []
var particles: Array = []
var popups: Array = []
var projectiles: Array = []
var flying: Array = []

var boss_active := false
var boss_done := false
var boss_x := 1050.0
var boss_y := GROUND_Y
var boss_hp := 5
var boss_state := "approach"
var boss_timer := 0.0
var boss_hit_cooldown := 0.0
var boss_vx := 0.0
var boss_vy := 0.0

var bg_a: Sprite2D
var bg_b: Sprite2D
var body_sprite: Sprite2D
var face_sprite: Sprite2D
var custom_character := false
var pet_sprite: Sprite2D
var boss_sprite: Sprite2D
var entity_layer: Node2D

var textures := {}
var outline_materials := {}
var trail_timer := 0.0
const RUN_FACE_OFFSETS := [
	Vector2(45.6, -18.0), Vector2(44.2, -17.1), Vector2(38.2, -16.8),
	Vector2(44.5, -20.2), Vector2(42.5, -18.1), Vector2(37.6, -18.1),
]
var face_offsets := {
	"run": Vector2(42, -18), "jump": Vector2(22, -30), "double_jump": Vector2(22, -40),
	"punch": Vector2(-3, -20), "dizzy": Vector2(6, -25), "celebrate": Vector2(8, -26),
}

func _ready() -> void:
	entity_layer = Node2D.new()
	add_child(entity_layer)
	bg_a = Sprite2D.new(); bg_a.z_index = -10; add_child(bg_a)
	bg_b = Sprite2D.new(); bg_b.z_index = -10; add_child(bg_b)
	move_child(bg_a, 0); move_child(bg_b, 1)
	pet_sprite = Sprite2D.new(); pet_sprite.z_index = 9; add_child(pet_sprite)
	body_sprite = Sprite2D.new(); body_sprite.z_index = 10; add_child(body_sprite)
	face_sprite = Sprite2D.new(); face_sprite.z_index = 11; add_child(face_sprite)
	boss_sprite = Sprite2D.new(); boss_sprite.z_index = 10; add_child(boss_sprite)
	boss_sprite.visible = false
	_load_textures()

func _load_textures() -> void:
	var paths := {
		"run":"res://assets/characters/run.png", "jump":"res://assets/characters/jump.png",
		"double_jump":"res://assets/characters/double_jump.png", "punch":"res://assets/characters/punch.png",
		"dizzy":"res://assets/characters/dizzy.png", "celebrate":"res://assets/characters/celebrate.png",
		"pet":"res://assets/characters/pet.png", "boss":"res://assets/characters/boss.png",
		"boss_hit":"res://assets/characters/boss_hit.png",
		"happy":"res://assets/faces/happy.png", "excited":"res://assets/faces/excited.png",
		"surprised":"res://assets/faces/surprised.png", "determined":"res://assets/faces/determined.png",
		"dizzy_face":"res://assets/faces/dizzy.png", "wink":"res://assets/faces/wink.png",
		"jelly":"res://assets/items/jelly_pink.png", "jelly_mint":"res://assets/items/jelly_mint.png",
		"star":"res://assets/items/jelly_star.png", "heart":"res://assets/items/heart.png",
		"magnet":"res://assets/items/magnet.png", "shoes":"res://assets/items/shoes.png",
		"mushroom":"res://assets/items/mushroom.png", "wafer":"res://assets/items/wafer.png",
		"block":"res://assets/items/cookie_block.png", "barrier":"res://assets/items/barrier.png",
		"marshmallow":"res://assets/items/marshmallow.png", "crystal":"res://assets/items/crystal.png",
		"flag":"res://assets/items/flag.png",
	}
	for key in paths.keys():
		textures[key] = load(paths[key])
	for face_key in ["happy", "excited", "surprised", "determined", "wink"]:
		var custom_path := "res://assets/faces/custom/%s.png" % face_key
		if ResourceLoader.exists(custom_path):
			textures[face_key] = load(custom_path)
	if ResourceLoader.exists("res://assets/faces/custom/dizzy.png"):
		textures["dizzy_face"] = load("res://assets/faces/custom/dizzy.png")
	for i in 6:
		textures["run_%d" % i] = load("res://assets/characters/run_%d.png" % i)
	# Family build: integrated taekwondo character with the child's likeness.
	if ResourceLoader.exists("res://assets/characters/custom/run.png"):
		custom_character = true
		for pose_name in ["run", "jump", "double_jump", "punch", "dizzy", "celebrate"]:
			var custom_path := "res://assets/characters/custom/%s.png" % pose_name
			if ResourceLoader.exists(custom_path):
				textures[pose_name] = load(custom_path)
		for i in 6:
			var custom_run := "res://assets/characters/custom/run_%d.png" % i
			if ResourceLoader.exists(custom_run):
				textures["run_%d" % i] = load(custom_run)
	pet_sprite.texture = textures["pet"]
	pet_sprite.scale = Vector2.ONE * 0.44
	boss_sprite.texture = textures["boss"]
	boss_sprite.scale = Vector2.ONE * 0.44

func start_stage(index: int, stage_data: Dictionary, audio_node: Node) -> void:
	stage_index = index
	stage = stage_data
	audio = audio_node
	length = float(stage["speed"]) * float(stage["duration"])
	world_x = 0.0
	player_y = GROUND_Y
	vy = 0.0
	grounded = true
	jumps = 0
	hearts = 4
	jelly_count = 0
	score = 0
	magnet_timer = 0.0; shoes_timer = 0.0; giant_timer = 0.0
	combo = 0; combo_timer = 0.0; fever_timer = 0.0; bonus_score = 0
	invincible = 0.0; hurt_timer = 0.0; punch_timer = 0.0; punch_cooldown = 0.0
	boss_active = false; boss_done = false; boss_hp = 5; boss_x = 1050.0; boss_y = GROUND_Y
	boss_state = "approach"; boss_timer = 0.0; boss_hit_cooldown = 0.0
	boss_sprite.visible = false
	boss_sprite.rotation = 0.0
	projectiles.clear(); particles.clear(); popups.clear(); flying.clear()
	for child in entity_layer.get_children():
		child.queue_free()
	entities.clear(); gaps.clear()
	var bg_tex: Texture2D = load(stage["bg"])
	for bg in [bg_a, bg_b]:
		bg.texture = bg_tex
		bg.scale = Vector2.ONE * ((H + 48.0) / bg_tex.get_height())
		bg.position.y = H * 0.485
	_generate_map()
	running = true
	_emit_hud()
	queue_redraw()

func stop() -> void:
	running = false

func _generate_map() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(stage["seed"])
	_add_jelly_line(850.0, GROUND_Y - 95.0, 5)
	if stage_index == 0:
		_add_sign(760.0, "점프!")
		_add_obstacle("barrier", 1500.0)
		_add_jelly_arc(2050.0)
		_add_sign(2550.0, "정권!")
		_add_obstacle("block", 3250.0)
		_add_jelly_line(3850.0, GROUND_Y - 95.0, 6)
	var x := 4550.0 if stage_index == 0 else 1500.0
	var pattern_count := 0
	var taught_double := false
	var taught_wall := false
	while x < length - 1150.0:
		pattern_count += 1
		if pattern_count % 6 == 0:
			_add_jelly_line(x, GROUND_Y - 95.0, 7)
			if hearts < 4 or pattern_count % 12 == 0:
				_add_entity("heart", x + 330.0, GROUND_Y - 130.0, 54, 52)
			x += 760.0
			continue
		var pool: Array[String] = ["jelly", "barrier", "block", "platform"]
		if stage_index >= 1: pool.append_array(["gap", "platform"])
		if stage_index >= 2: pool.append_array(["marshmallow", "double_gap", "double_gap", "punch_wall", "punch_wall"])
		if stage_index >= 3: pool.append("monster")
		if stage_index >= 5: pool.append_array(["item", "block"])
		if stage_index >= 6: pool.append("bounce")
		if stage_index >= 4: pool.append_array(["sky_steps", "double_gap"])
		if stage_index >= 7: pool.append("crystal")
		if stage_index >= 8: pool.append_array(["star_arc", "gap"])
		var kind: String = pool[rng.randi_range(0, pool.size() - 1)]
		match kind:
			"double_gap":
				# Too wide for one jump: must jump again in mid-air.
				if stage_index == 2 and not taught_double:
					taught_double = true
					_add_sign(x - 420.0, "공중에서 한 번 더!")
				var dgap_w := 450.0 + stage_index * 9.0
				gaps.append({"x": x, "w": dgap_w})
				_add_jelly_line(x + 60.0, GROUND_Y - 300.0, 5)
				x += dgap_w * 0.55
			"sky_steps":
				# High wafer over a long gap: only a double jump reaches it.
				gaps.append({"x": x, "w": 640.0})
				_add_platform(x + 180.0, GROUND_Y - 290.0, 300.0)
				_add_jelly_line(x + 230.0, GROUND_Y - 370.0, 4)
				x += 380.0
			"punch_wall":
				# Too tall to jump over: only a jeonggwon punch breaks it.
				if stage_index == 2 and not taught_wall:
					taught_wall = true
					_add_sign(x - 460.0, "정권으로 부숴요!")
				_add_wall(x)
				_add_jelly_line(x + 170.0, GROUND_Y - 95.0, 4)
			"jelly":
				_add_jelly_arc(x)
			"barrier":
				_add_obstacle("barrier", x)
				_add_jelly_arc(x - 80.0)
			"block":
				_add_obstacle("block", x)
				_add_jelly_line(x - 260.0, GROUND_Y - 95.0, 3)
			"marshmallow":
				_add_obstacle("marshmallow", x)
				_add_jelly_line(x + 180.0, GROUND_Y - 95.0, 4)
			"monster":
				_add_obstacle("monster", x)
				_add_jelly_line(x - 300.0, GROUND_Y - 150.0, 4)
			"crystal":
				_add_obstacle("crystal", x)
				_add_jelly_arc(x - 60.0)
			"gap":
				var gap_w := rng.randf_range(190.0, 260.0 + stage_index * 9.0)
				gaps.append({"x": x, "w": gap_w})
				_add_jelly_arc(x - 40.0)
				x += gap_w * 0.45
			"platform":
				var py := GROUND_Y - rng.randf_range(145.0, 205.0)
				_add_platform(x, py, 250.0)
				_add_platform(x + 330.0, py - rng.randf_range(0.0, 55.0), 250.0)
				_add_jelly_line(x + 35.0, py - 70.0, 4)
				_add_jelly_line(x + 365.0, py - 115.0, 4)
				x += 260.0
			"bounce":
				_add_entity("bounce", x, GROUND_Y - 42.0, 96, 84)
				_add_jelly_line(x + 180.0, GROUND_Y - 285.0, 6)
				x += 260.0
			"item":
				var item_kind: String = ["magnet", "shoes", "mushroom"][rng.randi_range(0, 2)]
				_add_entity(item_kind, x, GROUND_Y - 125.0, 74, 74)
				_add_jelly_line(x + 170.0, GROUND_Y - 95.0, 6)
			"star_arc":
				_add_jelly_arc(x, true)
		x += rng.randf_range(700.0, 980.0) / float(stage["density"])
	if stage_index < 9:
		_add_entity("flag", length, GROUND_Y - 105.0, 120, 210)
	total_jelly = 0
	for e in entities:
		if e["type"] in ["jelly", "star"]:
			total_jelly += 1
	total_jelly = maxi(1, total_jelly)

func _add_sign(x: float, text: String) -> void:
	var label := Label.new()
	label.text = text
	if ResourceLoader.exists("res://assets/font_kr.ttf"):
		label.add_theme_font_override("font", load("res://assets/font_kr.ttf"))
	label.add_theme_font_size_override("font_size", 44)
	label.add_theme_color_override("font_color", Color(0.36, 0.20, 0.13))
	label.add_theme_color_override("font_shadow_color", Color(1, 1, 1, 0.9))
	label.add_theme_constant_override("shadow_offset_x", 3)
	label.add_theme_constant_override("shadow_offset_y", 3)
	entity_layer.add_child(label)
	entities.append({"type":"sign", "x":x, "y":GROUND_Y - 290.0, "w":180.0, "h":60.0, "node":label, "active":true})

func _outline_material(color: Color) -> ShaderMaterial:
	var key := str(color)
	if outline_materials.has(key):
		return outline_materials[key]
	var shader := Shader.new()
	shader.code = "shader_type canvas_item; uniform vec4 outline_color : source_color; void fragment() { vec4 c = texture(TEXTURE, UV); COLOR = vec4(outline_color.rgb, c.a * outline_color.a); }"
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("outline_color", color)
	outline_materials[key] = mat
	return mat

func _add_outline(sprite: Sprite2D, color: Color, factor: float, z: int) -> void:
	var outline := Sprite2D.new()
	outline.texture = sprite.texture
	outline.material = _outline_material(color)
	outline.scale = Vector2.ONE * factor
	outline.z_index = z
	sprite.add_child(outline)

func _rounded_rect_points(w: float, h: float, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var corners := [Vector2(w * 0.5 - r, -h * 0.5 + r), Vector2(w * 0.5 - r, h * 0.5 - r), Vector2(-w * 0.5 + r, h * 0.5 - r), Vector2(-w * 0.5 + r, -h * 0.5 + r)]
	var starts := [-90.0, 0.0, 90.0, 180.0]
	for c in 4:
		for i in 7:
			var ang := deg_to_rad(starts[c] + float(i) * 15.0)
			pts.append(corners[c] + Vector2(cos(ang), sin(ang)) * r)
	return pts

func _ellipse_points(rx: float, ry: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 28:
		var ang := TAU * float(i) / 28.0
		pts.append(Vector2(cos(ang) * rx, sin(ang) * ry))
	return pts

func _poly(parent: Node2D, points: PackedVector2Array, color: Color, pos := Vector2.ZERO, z := 0) -> Polygon2D:
	var poly := Polygon2D.new()
	poly.polygon = points
	poly.color = color
	poly.position = pos
	poly.z_index = z
	poly.antialiased = true
	parent.add_child(poly)
	return poly

func _make_platform(w: float, h: float) -> Node2D:
	var node := Node2D.new()
	var frost: Color = stage.get("frost", Color(1, 0.55, 0.72))
	# Soft shadow, dark mint rim, wafer body.
	_poly(node, _ellipse_points(w * 0.52, 15.0), Color(0.12, 0.25, 0.28, 0.28), Vector2(0, 30), -4)
	_poly(node, _rounded_rect_points(w + 14, 46, 22), Color(0.05, 0.42, 0.42), Vector2(0, 2), -3)
	_poly(node, _rounded_rect_points(w + 6, 40, 19), Color(0.55, 1.0, 0.92), Vector2(0, 0), -2)
	_poly(node, _rounded_rect_points(w, 36, 17), Color(0.93, 0.68, 0.38), Vector2(0, 2), -1)
	# Wafer cross-hatch.
	for i in range(-4, 5):
		var line := Line2D.new()
		line.points = PackedVector2Array([Vector2(i * w * 0.11 - 18, 18), Vector2(i * w * 0.11 + 18, -12)])
		line.width = 4.0
		line.default_color = Color(0.62, 0.38, 0.18, 0.55)
		line.z_index = 1
		node.add_child(line)
	# Scalloped frosting cap instead of a straight white line.
	var scallops := maxi(5, int(w / 42.0))
	for i in scallops:
		var x := -w * 0.5 + 24.0 + float(i) * (w - 48.0) / float(maxi(1, scallops - 1))
		_poly(node, _ellipse_points(25, 17), Color(0.05, 0.42, 0.42), Vector2(x, -15), 2)
		_poly(node, _ellipse_points(22, 15), frost, Vector2(x, -17), 3)
		_poly(node, _ellipse_points(8, 5), Color(1, 1, 1, 0.55), Vector2(x - 7, -23), 4)
	# Little drips underneath.
	for i in range(1, scallops):
		var x := -w * 0.5 + float(i) * w / float(scallops)
		var drip := Line2D.new()
		drip.points = PackedVector2Array([Vector2(x, 16), Vector2(x, 30 + (i % 3) * 5)])
		drip.width = 11.0
		drip.default_color = frost
		drip.z_index = 0
		node.add_child(drip)
	return node

func _add_entity(type: String, x: float, y: float, w: float, h: float) -> Dictionary:
	if type == "platform":
		var platform_node := _make_platform(w, h)
		entity_layer.add_child(platform_node)
		var pe := {"type":type, "x":x, "y":y, "w":w, "h":h, "node":platform_node, "active":true, "phase":randf() * TAU}
		entities.append(pe)
		return pe
	var sprite := Sprite2D.new()
	var tex_key := type
	if type == "monster": tex_key = "mushroom"
	if type == "bounce": tex_key = "marshmallow"
	if type == "wall": tex_key = "marshmallow"
	if type == "platform": tex_key = "wafer"
	sprite.texture = textures[tex_key]
	var tex_size: Vector2 = sprite.texture.get_size()
	sprite.scale = Vector2(w / tex_size.x, h / tex_size.y)
	if type == "bounce":
		sprite.modulate = Color(1.0, 0.62, 0.82)
	# Visual language: gold/white = collect, dark red = danger, mint/white = platform.
	if type in ["jelly", "jelly_mint", "star", "heart", "magnet", "shoes", "mushroom", "flag"]:
		var halo := Polygon2D.new()
		var pts := PackedVector2Array()
		for i in 28:
			var ang := TAU * float(i) / 28.0
			pts.append(Vector2(cos(ang) * tex_size.x * 0.58, sin(ang) * tex_size.y * 0.58))
		halo.polygon = pts
		halo.color = Color(1.0, 0.82, 0.25, 0.20)
		halo.z_index = -3
		sprite.add_child(halo)
		_add_outline(sprite, Color(1.0, 0.78, 0.20, 0.95), 1.16, -2)
		_add_outline(sprite, Color(1, 1, 1, 0.98), 1.08, -1)
	elif type in ["barrier", "crystal", "block", "marshmallow", "monster", "wall"]:
		_add_outline(sprite, Color(0.32, 0.05, 0.08, 0.98), 1.15, -2)
		_add_outline(sprite, Color(0.92, 0.16, 0.24, 0.98), 1.075, -1)
	elif type == "bounce":
		_add_outline(sprite, Color(0.05, 0.42, 0.42, 0.98), 1.10, -2)
		_add_outline(sprite, Color(0.55, 1.0, 0.92, 0.98), 1.045, -1)
	entity_layer.add_child(sprite)
	var e := {"type":type, "x":x, "y":y, "w":w, "h":h, "node":sprite, "active":true, "phase":randf() * TAU}
	entities.append(e)
	return e

func _add_obstacle(type: String, x: float) -> void:
	match type:
		"barrier": _add_entity(type, x, GROUND_Y - 35.0, 122, 70)
		"block": _add_entity(type, x, GROUND_Y - 52.0, 112, 104)
		"marshmallow": _add_entity(type, x, GROUND_Y - 62.0, 112, 124)
		"crystal": _add_entity(type, x, GROUND_Y - 46.0, 94, 92)
		"monster": _add_entity(type, x, GROUND_Y - 58.0, 116, 116)

func _add_wall(x: float) -> void:
	var e := _add_entity("wall", x, GROUND_Y - 160.0, 132.0, 320.0)
	var sprite: Sprite2D = e["node"]
	for i in [-1, 1]:
		var copy := Sprite2D.new()
		copy.texture = sprite.texture
		copy.position = Vector2(0, i * sprite.texture.get_height() * 0.34)
		sprite.add_child(copy)

func _add_platform(x: float, y: float, w: float) -> void:
	_add_entity("platform", x + w * 0.5, y, w, 52.0)

func _add_jelly_line(x: float, y: float, count: int) -> void:
	for i in count:
		var type := "jelly_mint" if i % 3 == 2 else "jelly"
		_add_entity(type, x + i * 72.0, y + 24.0, 46, 52)

func _add_jelly_arc(x: float, star := false) -> void:
	for i in 7:
		var t := float(i) / 6.0
		var y := GROUND_Y - 72.0 - sin(t * PI) * 150.0
		var type := "jelly"
		if star and i == 3: type = "star"
		elif i % 3 == 2: type = "jelly_mint"
		_add_entity(type, x + i * 68.0, y, 46, 52)

func press_jump() -> void:
	if running:
		jump_buffer = 0.15

func press_punch() -> void:
	if not running or punch_cooldown > 0.0:
		return
	punch_timer = 0.20
	punch_cooldown = 0.38
	if audio: audio.play("punch")
	_check_punch_hits()

func _do_jump() -> void:
	if grounded or coyote > 0.0:
		vy = -980.0
		grounded = false
		jumps = 1
		coyote = 0.0
		if audio: audio.play("jump")
		_spawn_particles(Vector2(PLAYER_X, player_y), Color(1, 0.85, 0.9), 8)
	elif jumps < 2:
		vy = -880.0
		jumps = 2
		if audio: audio.play("double_jump")
		_spawn_particles(Vector2(PLAYER_X, player_y - 8), Color(0.62, 0.91, 0.76), 14)

func _process(delta: float) -> void:
	if not running:
		return
	if freeze_timer > 0.0:
		freeze_timer -= delta
		_update_particles(delta)
		queue_redraw()
		return
	run_time += delta
	punch_timer = maxf(0.0, punch_timer - delta)
	punch_cooldown = maxf(0.0, punch_cooldown - delta)
	hurt_timer = maxf(0.0, hurt_timer - delta)
	invincible = maxf(0.0, invincible - delta)
	magnet_timer = maxf(0.0, magnet_timer - delta)
	shoes_timer = maxf(0.0, shoes_timer - delta)
	giant_timer = maxf(0.0, giant_timer - delta)
	fever_timer = maxf(0.0, fever_timer - delta)
	if combo_timer > 0.0:
		combo_timer -= delta
		if combo_timer <= 0.0:
			combo = 0
	jump_buffer = maxf(0.0, jump_buffer - delta)
	coyote = maxf(0.0, coyote - delta)
	if autoplay:
		_autoplay_think()
	if jump_buffer > 0.0:
		jump_buffer = 0.0
		_do_jump()

	var progress := clampf(world_x / length, 0.0, 1.0)
	speed = float(stage["speed"]) * 1.09 * (1.0 + progress * 0.18)
	if shoes_timer > 0.0:
		speed *= 1.32
	if fever_timer > 0.0:
		speed *= 1.12
	if boss_active and boss_state != "flying":
		speed *= 0.06
	world_x += speed * delta
	score = int(world_x / 55.0) + jelly_count * 100 + bonus_score
	trail_timer -= delta
	if grounded and trail_timer <= 0.0 and not boss_active:
		trail_timer = 0.055
		_spawn_particles(Vector2(PLAYER_X - 58.0, player_y - 18.0), Color(0.62, 0.95, 0.88, 0.75), 2)

	var was_grounded := grounded
	var prev_y := player_y
	vy += GRAVITY * delta
	player_y += vy * delta
	grounded = false
	# Platforms
	if vy >= 0.0:
		for e in entities:
			if not e["active"] or e["type"] != "platform":
				continue
			var left: float = e["x"] - e["w"] * 0.5
			var right: float = e["x"] + e["w"] * 0.5
			var top: float = e["y"] - 18.0
			if world_x + PLAYER_X >= left and world_x + PLAYER_X <= right and prev_y <= top + 16.0 and player_y >= top:
				player_y = top
				vy = 0.0
				grounded = true
				jumps = 0
	# Ground
	if not grounded and player_y >= GROUND_Y and not _over_gap(world_x + PLAYER_X):
		player_y = GROUND_Y
		vy = 0.0
		grounded = true
		jumps = 0
	if was_grounded and not grounded and vy > 0.0:
		coyote = 0.12
	if player_y > H + 70.0:
		_hurt(true)
		world_x += 300.0
		player_y = GROUND_Y
		vy = 0.0
		grounded = true
		jumps = 0

	if stage_index == 9 and not boss_active and world_x >= length - 650.0:
		_start_boss()
	_update_entities(delta)
	_update_flying(delta)
	_update_boss(delta)
	_update_projectiles(delta)
	_update_particles(delta)
	_update_sprites()
	_emit_hud()
	queue_redraw()
	if stage_index < 9 and world_x >= length:
		_clear_stage()

func _over_gap(world_pos: float) -> bool:
	for g in gaps:
		if world_pos > g["x"] and world_pos < g["x"] + g["w"]:
			return true
	return false

func _autoplay_think() -> void:
	if boss_active:
		if boss_x < 730.0 and punch_cooldown <= 0.0:
			press_punch()
		for p in projectiles:
			if p["x"] > 430.0 and p["x"] < 560.0 and grounded:
				press_jump()
		return
	for e in entities:
		if not e["active"]:
			continue
		var sx: float = e["x"] - world_x
		if e["type"] in ["barrier", "crystal"] and sx > 420.0 and sx < 510.0 and grounded:
			press_jump()
			return
		if e["type"] in ["block", "marshmallow", "monster", "wall"] and sx > 400.0 and sx < 570.0:
			press_punch()
			return
	for g in gaps:
		var sx: float = g["x"] - world_x
		if sx > 330.0 and sx < 450.0 and grounded:
			press_jump()
			return
		if not grounded and jumps == 1 and vy > 60.0 and world_x + PLAYER_X > g["x"] - 60.0 and world_x + PLAYER_X < g["x"] + g["w"]:
			press_jump()
			return

func _update_entities(delta: float) -> void:
	var player_rect := Rect2(PLAYER_X - 42, player_y - 138, 84, 138)
	if giant_timer > 0.0:
		player_rect = Rect2(PLAYER_X - 56, player_y - 182, 112, 182)
	for e in entities:
		if not e["active"]:
			continue
		if e["type"] == "monster":
			e["x"] -= 42.0 * delta
		var sx: float = e["x"] - world_x
		var node = e["node"]
		node.visible = sx > -260.0 and sx < W + 260.0
		if e["type"] == "sign":
			node.position = Vector2(sx - 70.0, e["y"])
			continue
		var bob := 0.0
		if e["type"] in ["jelly", "jelly_mint", "star", "heart", "magnet", "shoes", "mushroom"]:
			bob = sin(run_time * 5.0 + e["phase"]) * 6.0
		node.position = Vector2(sx, e["y"] + bob)
		if (magnet_timer > 0.0 or fever_timer > 0.0) and e["type"] in ["jelly", "jelly_mint", "star"]:
			var target := Vector2(PLAYER_X, player_y - 80.0)
			var pos := Vector2(sx, e["y"])
			if pos.distance_to(target) < 300.0:
				var moved := pos.move_toward(target, 620.0 * delta)
				e["x"] = moved.x + world_x
				e["y"] = moved.y
		if sx < -320.0:
			e["active"] = false
			node.visible = false
			continue
		var rect := Rect2(sx - e["w"] * 0.5, e["y"] - e["h"] * 0.5, e["w"], e["h"])
		if e["type"] in ["barrier", "crystal", "block", "marshmallow", "monster", "wall"]:
			rect = Rect2(sx - e["w"] * 0.36, e["y"] + e["h"] * 0.5 - e["h"] * 0.78, e["w"] * 0.72, e["h"] * 0.78)
		if e["type"] in ["barrier", "crystal", "block", "marshmallow", "monster", "wall"] and not e.get("near_checked", false) and sx < PLAYER_X - 46.0:
			e["near_checked"] = true
			if e["active"] and not grounded and player_y < rect.position.y + 6.0 and player_y > rect.position.y - 105.0:
				bonus_score += 200 if fever_timer > 0.0 else 100
				_add_combo(2)
				_popup(Vector2(PLAYER_X + 30, player_y - 185), "아슬아슬! +100", Color(0.45, 0.9, 1))
				if audio: audio.play("pop")
		if not player_rect.intersects(rect):
			continue
		match e["type"]:
			"jelly", "jelly_mint":
				_collect(e, 1)
			"star":
				_collect(e, 5)
			"heart":
				e["active"] = false; node.visible = false
				hearts = mini(5, hearts + 1)
				_popup(Vector2(PLAYER_X, player_y - 175), "하트 +1", Color(1, 0.35, 0.5))
				if audio: audio.play("collect")
			"magnet":
				e["active"] = false; node.visible = false; magnet_timer = 7.0
				_popup(Vector2(PLAYER_X, player_y - 175), "자석!", Color(1, 0.45, 0.65))
				if audio: audio.play("collect")
			"shoes":
				e["active"] = false; node.visible = false; shoes_timer = 6.0
				_popup(Vector2(PLAYER_X, player_y - 175), "질주!", Color(0.35, 0.8, 1))
				if audio: audio.play("collect")
			"mushroom":
				e["active"] = false; node.visible = false; giant_timer = 6.0
				_popup(Vector2(PLAYER_X, player_y - 190), "커졌다!", Color(0.65, 0.9, 0.55))
				if audio: audio.play("collect")
			"bounce":
				if vy >= -80.0:
					vy = -1280.0; grounded = false; jumps = 1
					if audio: audio.play("double_jump")
					_spawn_particles(Vector2(sx, GROUND_Y - 70), Color(1, 0.62, 0.82), 16)
			"barrier", "crystal", "block", "marshmallow", "monster", "wall":
				if fever_timer > 0.0 and e["type"] in ["block", "marshmallow", "monster", "wall"]:
					_break_entity(e)
				elif giant_timer > 0.0 and e["type"] in ["block", "marshmallow", "monster", "wall"]:
					_break_entity(e)
				elif invincible <= 0.0:
					e["active"] = false; node.visible = false
					_hurt(false)

func _collect(e: Dictionary, value: int) -> void:
	e["active"] = false
	e["node"].visible = false
	jelly_count += value
	_add_combo(3 if value >= 5 else 1)
	if audio: audio.play("collect")
	_spawn_particles(Vector2(e["x"] - world_x, e["y"]), Color(1, 0.55, 0.75), 7)

func _check_punch_hits() -> void:
	var hit := Rect2(PLAYER_X + 35, player_y - 145, 150, 125)
	for e in entities:
		if not e["active"] or e["type"] not in ["block", "marshmallow", "monster", "wall"]:
			continue
		var sx: float = e["x"] - world_x
		var rect := Rect2(sx - e["w"] * 0.5, e["y"] - e["h"] * 0.5, e["w"], e["h"])
		if hit.intersects(rect):
			_break_entity(e)
			return
	if boss_active and boss_state != "flying" and boss_x < 760.0 and boss_hit_cooldown <= 0.0:
		_hit_boss()

func _break_entity(e: Dictionary) -> void:
	e["active"] = false
	var node = e["node"]
	node.visible = true
	node.z_index = 8
	node.position = Vector2(e["x"] - world_x, e["y"])
	flying.append({
		"node": node, "base_pos": node.position, "vel": Vector2(545.0, -650.0),
		"life": 1.18, "age": 0.0, "phase": randf() * TAU, "rot": randf_range(9.0, 14.0),
	})
	freeze_timer = 0.045
	bonus_score += 300 if fever_timer > 0.0 else 150
	_add_combo(2)
	if audio: audio.play("break")
	_spawn_particles(Vector2(e["x"] - world_x, e["y"]), Color(1, 0.78, 0.35), 22)
	_popup(Vector2(e["x"] - world_x, e["y"] - 85), "뿅!", Color(1, 0.4, 0.62))

func _update_flying(delta: float) -> void:
	for f in flying:
		f["age"] += delta
		f["life"] -= delta
		f["vel"].y += 980.0 * delta
		f["base_pos"] += f["vel"] * delta
		var age: float = f["age"]
		var spiral := Vector2(sin(age * 17.0 + f["phase"]) * 36.0, cos(age * 13.5 + f["phase"]) * 24.0)
		var node = f["node"]
		node.position = f["base_pos"] + spiral
		node.rotation += f["rot"] * delta
		if f["life"] < 0.28:
			node.modulate.a = clampf(f["life"] / 0.28, 0.0, 1.0)
		_spawn_particles(node.position, Color(1, 0.82, 0.35, 0.8), 1)
		if f["life"] <= 0.0 or node.position.x > W + 160.0 or node.position.y > H + 180.0:
			node.queue_free()
	flying = flying.filter(func(f): return f["life"] > 0.0 and is_instance_valid(f["node"]))

func _add_combo(amount: int) -> void:
	if fever_timer > 0.0:
		return
	combo += amount
	combo_timer = 2.5
	if combo >= 20:
		combo = 0
		combo_timer = 0.0
		fever_timer = 5.0
		invincible = maxf(invincible, 5.0)
		_popup(Vector2(PLAYER_X + 60, player_y - 215), "피버 타임!", Color(1, 0.72, 0.2))
		_spawn_particles(Vector2(PLAYER_X, player_y - 90), Color(1, 0.8, 0.3), 30)
		if audio: audio.play("clear")

func _hurt(from_fall: bool) -> void:
	if invincible > 0.0 and not from_fall:
		return
	combo = 0
	combo_timer = 0.0
	hearts -= 1
	if autoplay:
		print("AUTOPLAY_HURT world=", int(world_x), " y=", int(player_y), " hearts=", hearts)
	hurt_timer = 0.55
	invincible = 1.4
	if audio: audio.play("hurt")
	_spawn_particles(Vector2(PLAYER_X, player_y - 80), Color(1, 0.35, 0.45), 16)
	_emit_hud()
	if hearts <= 0:
		running = false
		failed.emit()

func _start_boss() -> void:
	boss_active = true
	boss_sprite.visible = true
	boss_x = 1080.0
	boss_y = GROUND_Y
	_popup(Vector2(760, 190), "초코대왕 등장!", Color(0.55, 0.3, 0.85))
	if audio: audio.play("pop")

func _update_boss(delta: float) -> void:
	if not boss_active:
		return
	boss_hit_cooldown = maxf(0.0, boss_hit_cooldown - delta)
	match boss_state:
		"approach":
			boss_x -= 175.0 * delta
			boss_y = GROUND_Y - absf(sin(run_time * 6.0)) * 22.0
			if boss_x <= 590.0:
				boss_state = "attack"
				boss_timer = 0.45
		"attack":
			boss_timer -= delta
			if boss_timer <= 0.0:
				projectiles.append({"x":boss_x - 105.0, "y":GROUND_Y - 92.0, "vx":-365.0, "active":true})
				boss_state = "retreat"
		"retreat":
			boss_x += 260.0 * delta
			boss_y = GROUND_Y - absf(sin(run_time * 7.0)) * 18.0
			if boss_x >= 930.0:
				boss_state = "approach"
		"flying":
			boss_timer -= delta
			boss_vy += 620.0 * delta
			boss_x += boss_vx * delta
			boss_y += boss_vy * delta
			boss_sprite.rotation += delta * 7.0
			if (boss_timer <= 0.0 or boss_y < -260.0) and not boss_done:
				boss_done = true
				_clear_stage()
	boss_sprite.position = Vector2(boss_x, boss_y - 135.0)
	var hit_pose := boss_state == "flying" or boss_hit_cooldown > 0.22
	boss_sprite.texture = textures["boss_hit"] if hit_pose else textures["boss"]
	var blink := boss_hit_cooldown > 0.5
	boss_sprite.modulate = Color(1.5, 1.15, 1.15) if blink else Color.WHITE

func _hit_boss() -> void:
	boss_hp -= 1
	boss_hit_cooldown = 0.65
	freeze_timer = 0.06
	if audio: audio.play("break")
	_spawn_particles(Vector2(boss_x - 90, boss_y - 130), Color(1, 0.8, 0.3), 28)
	_popup(Vector2(boss_x - 60, boss_y - 285), "정권! %d" % (5 - boss_hp), Color(1, 0.4, 0.62))
	_emit_hud()
	if boss_hp <= 0:
		boss_state = "flying"
		boss_timer = 1.7
		boss_vx = 380.0
		boss_vy = -1080.0
		bonus_score += 1000
		_popup(Vector2(820, 230), "뿅!", Color(1, 0.3, 0.58))
		if audio: audio.play("pop")
	else:
		boss_state = "retreat"

func _update_projectiles(delta: float) -> void:
	var player_rect := Rect2(PLAYER_X - 42, player_y - 138, 84, 138)
	var punch_rect := Rect2(PLAYER_X + 35, player_y - 145, 150, 125)
	for p in projectiles:
		if not p["active"]:
			continue
		p["x"] += p["vx"] * delta
		var rect := Rect2(p["x"] - 30, p["y"] - 30, 60, 60)
		if punch_timer > 0.0 and punch_rect.intersects(rect):
			p["active"] = false
			_spawn_particles(Vector2(p["x"], p["y"]), Color(0.75, 0.5, 1), 18)
			_popup(Vector2(p["x"], p["y"] - 65), "뿅!", Color(1, 0.4, 0.62))
			if audio: audio.play("break")
		elif player_rect.intersects(rect) and invincible <= 0.0:
			p["active"] = false
			_hurt(false)
		elif p["x"] < -80.0:
			p["active"] = false

func _clear_stage() -> void:
	if not running:
		return
	running = false
	var ratio := float(jelly_count) / float(total_jelly)
	var stars := 1
	if ratio >= 0.60: stars = 2
	if ratio >= 0.85: stars = 3
	if audio: audio.play("clear")
	finished.emit({
		"stage": stage_index, "stars": stars, "score": score,
		"jelly": jelly_count, "total_jelly": total_jelly, "hearts": hearts,
	})

func _update_sprites() -> void:
	var bg_w: float = bg_a.texture.get_width() * bg_a.scale.x
	var scroll := world_x * 0.42
	var offset := -fmod(scroll, bg_w)
	bg_a.position.x = offset + bg_w * 0.5
	bg_b.position.x = offset + bg_w * 1.5
	# Backgrounds are made horizontally tileable; alternating a mirrored
	# copy each period hides repetition while keeping the seam invisible.
	var tile_index := int(floor(scroll / bg_w))
	bg_a.flip_h = tile_index % 2 == 1
	bg_b.flip_h = tile_index % 2 == 0
	var pose := "run"
	var face := "happy"
	if hurt_timer > 0.0:
		pose = "dizzy"; face = "dizzy_face"
	elif punch_timer > 0.0:
		pose = "punch"; face = "determined"
	elif not grounded and jumps >= 2:
		pose = "double_jump"; face = "excited"
	elif not grounded:
		pose = "jump"; face = "surprised"
	elif boss_active and boss_state == "flying":
		pose = "celebrate"; face = "wink"
	var run_frame := int(run_time * 15.0) % 6
	if pose == "run" and grounded:
		body_sprite.texture = textures["run_%d" % run_frame]
	else:
		body_sprite.texture = textures[pose]
	var target_h := 215.0 if giant_timer > 0.0 else 190.0
	var tex_h: float = body_sprite.texture.get_height()
	body_sprite.scale = Vector2.ONE * (target_h / tex_h)
	var bob := sin(run_time * 30.0) * 2.2 if grounded and pose == "run" else 0.0
	body_sprite.position = Vector2(PLAYER_X, player_y - target_h * 0.5 + bob)
	face_sprite.texture = textures[face]
	var face_scale := 0.225 if giant_timer > 0.0 else 0.20
	if pose == "run":
		face_scale *= 0.90
	face_sprite.scale = Vector2.ONE * face_scale
	var face_offset: Vector2 = RUN_FACE_OFFSETS[run_frame] if pose == "run" else face_offsets[pose]
	face_sprite.position = Vector2(PLAYER_X, player_y - target_h * 0.5 + bob) + face_offset * (target_h / 190.0)
	var alpha := 0.45 if invincible > 0.0 and int(run_time * 14.0) % 2 == 0 else 1.0
	body_sprite.rotation = 0.045 if grounded and pose == "run" else 0.0
	body_sprite.modulate = Color(1, 1, 1, alpha)
	face_sprite.visible = not custom_character
	face_sprite.modulate = Color(1, 1, 1, alpha)
	pet_sprite.position = Vector2(PLAYER_X - 112.0, player_y - 118.0 + sin(run_time * 7.0) * 10.0)
	pet_sprite.rotation = sin(run_time * 7.0) * 0.06

func _spawn_particles(pos: Vector2, color: Color, count: int) -> void:
	for i in count:
		var ang := randf() * TAU
		var spd := randf_range(70.0, 320.0)
		particles.append({"pos":pos, "vel":Vector2(cos(ang), sin(ang)) * spd, "life":randf_range(0.35, 0.75), "color":color, "size":randf_range(4.0, 10.0)})

func _popup(pos: Vector2, text: String, color: Color) -> void:
	popups.append({"pos":pos, "text":text, "color":color, "life":0.9})

func _update_particles(delta: float) -> void:
	for p in particles:
		p["life"] -= delta
		p["vel"].y += 520.0 * delta
		p["pos"] += p["vel"] * delta
	particles = particles.filter(func(p): return p["life"] > 0.0)
	for p in popups:
		p["life"] -= delta
		p["pos"].y -= 55.0 * delta
	popups = popups.filter(func(p): return p["life"] > 0.0)

func _draw() -> void:
	if stage.is_empty():
		return
	# Ground with gaps
	var ground_color: Color = stage["ground"]
	var frost_color: Color = stage["frost"]
	var segments: Array = []
	var start := -200.0
	var sorted_gaps := gaps.duplicate()
	sorted_gaps.sort_custom(func(a, b): return a["x"] < b["x"])
	for g in sorted_gaps:
		var gs: float = g["x"] - world_x
		var ge: float = gs + g["w"]
		if ge > -200.0 and gs < W + 200.0:
			segments.append([start, gs])
			start = ge
	segments.append([start, W + 200.0])
	for seg in segments:
		var x1: float = maxf(seg[0], -200.0)
		var x2: float = minf(seg[1], W + 200.0)
		if x2 <= x1:
			continue
		# Cookie strata under a thick frosting cap.
		draw_rect(Rect2(x1, GROUND_Y - 10, x2 - x1, 12), Color(0.20, 0.10, 0.08, 0.28))
		draw_rect(Rect2(x1, GROUND_Y, x2 - x1, H - GROUND_Y), ground_color)
		draw_rect(Rect2(x1, GROUND_Y + 58, x2 - x1, 20), ground_color.darkened(0.22))
		draw_rect(Rect2(x1, GROUND_Y + 104, x2 - x1, 18), ground_color.lightened(0.13))
		draw_rect(Rect2(x1, GROUND_Y, x2 - x1, 32), frost_color)
		# Frosting drips with a dark rim so the running surface reads at speed.
		var drip_x: float = floor((world_x + x1) / 92.0) * 92.0 - world_x
		while drip_x < x2 + 40.0:
			var drip_len := 14.0 + 18.0 * absf(sin((drip_x + world_x) * 0.017))
			draw_line(Vector2(drip_x, GROUND_Y + 24), Vector2(drip_x, GROUND_Y + 24 + drip_len), frost_color, 19.0)
			draw_circle(Vector2(drip_x, GROUND_Y + 24 + drip_len), 10.5, frost_color)
			draw_arc(Vector2(drip_x, GROUND_Y + 24 + drip_len), 10.5, 0.15 * PI, 0.85 * PI, 18, Color(0.30, 0.14, 0.12, 0.55), 3.0)
			drip_x += 92.0
		# Hard boundary: white highlight over a dark chocolate edge.
		draw_line(Vector2(x1, GROUND_Y - 3), Vector2(x2, GROUND_Y - 3), Color.WHITE, 7.0)
		draw_line(Vector2(x1, GROUND_Y + 4), Vector2(x2, GROUND_Y + 4), Color(0.24, 0.11, 0.09), 5.0)
		# Moving diagonal speed stripes and cookie chips.
		var stripe_x: float = floor((world_x + x1) / 150.0) * 150.0 - world_x - 80.0
		while stripe_x < x2 + 80.0:
			draw_line(Vector2(stripe_x, GROUND_Y + 48), Vector2(stripe_x - 34, GROUND_Y + 96), Color(1, 1, 1, 0.20), 9.0)
			stripe_x += 150.0
		var chip_x: float = floor((world_x + x1) / 92.0) * 92.0 - world_x
		while chip_x < x2:
			var seed_v := sin((chip_x + world_x) * 12.9898) * 43758.5453
			var frac: float = seed_v - floor(seed_v)
			draw_circle(Vector2(chip_x + frac * 28.0, GROUND_Y + 66.0 + frac * 58.0), 6.0 + frac * 4.0, Color(0.16, 0.08, 0.06, 0.34))
			draw_circle(Vector2(chip_x + 42.0, GROUND_Y + 48.0 + frac * 34.0), 4.0, Color(1, 1, 1, 0.28))
			chip_x += 92.0
	# Gap edges get red-white warning posts and chevrons.
	for g in gaps:
		var gs: float = g["x"] - world_x
		var ge: float = gs + g["w"]
		if ge < -80.0 or gs > W + 80.0:
			continue
		for edge_x in [gs, ge]:
			draw_rect(Rect2(edge_x - 7, GROUND_Y - 44, 14, 48), Color(0.92, 0.16, 0.24))
			draw_rect(Rect2(edge_x - 7, GROUND_Y - 34, 14, 10), Color.WHITE)
			draw_circle(Vector2(edge_x, GROUND_Y - 50), 11.0, Color(1, 0.82, 0.25))
			draw_arc(Vector2(edge_x, GROUND_Y - 50), 11.0, 0, TAU, 24, Color(0.30, 0.14, 0.12), 3.0)
		var chev_x := gs + 34.0
		while chev_x < ge - 18.0:
			draw_line(Vector2(chev_x - 15, GROUND_Y + 34), Vector2(chev_x, GROUND_Y + 56), Color(1, 0.82, 0.25, 0.9), 7.0)
			draw_line(Vector2(chev_x, GROUND_Y + 56), Vector2(chev_x + 15, GROUND_Y + 34), Color(1, 0.82, 0.25, 0.9), 7.0)
			chev_x += 58.0
	# Speed lines in the air.
	if running and not boss_active:
		for i in 11:
			var line_y := 118.0 + float(i) * 39.0 + sin(run_time * 3.0 + float(i)) * 7.0
			var line_x := fmod(1520.0 - run_time * (980.0 + float(i) * 42.0) - float(i) * 181.0, 1560.0) - 140.0
			var line_len := 62.0 + speed * 0.10
			draw_line(Vector2(line_x, line_y), Vector2(line_x + line_len, line_y), Color(1, 1, 1, 0.20), 4.0)
	# Projectiles
	for p in projectiles:
		if p["active"]:
			draw_circle(Vector2(p["x"], p["y"]), 31.0, Color(0.62, 0.38, 0.95))
			draw_circle(Vector2(p["x"] - 9, p["y"] - 10), 10.0, Color(1, 1, 1, 0.65))
	# Particles and popups
	for p in particles:
		var c: Color = p["color"]
		c.a = clampf(p["life"] * 1.8, 0.0, 1.0)
		draw_circle(p["pos"], p["size"], c)
	var font: Font = load("res://assets/font_kr.ttf") if ResourceLoader.exists("res://assets/font_kr.ttf") else ThemeDB.fallback_font
	for p in popups:
		var c: Color = p["color"]
		c.a = clampf(p["life"] * 1.6, 0.0, 1.0)
		draw_string(font, p["pos"] + Vector2(2, 2), p["text"], HORIZONTAL_ALIGNMENT_CENTER, 260, 44, Color(1, 1, 1, c.a))
		draw_string(font, p["pos"], p["text"], HORIZONTAL_ALIGNMENT_CENTER, 260, 44, c)

func _emit_hud() -> void:
	hud_changed.emit({
		"hearts": hearts, "jelly": jelly_count, "total_jelly": total_jelly,
		"score": score, "progress": clampf(world_x / length, 0.0, 1.0),
		"boss_hp": boss_hp if boss_active else -1, "combo": combo, "fever": fever_timer,
	})
