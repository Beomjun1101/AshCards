extends Node2D

const HUD_FONT = preload("res://art/fonts/Galmuri11.ttf")
const CardData = preload("res://cards/card_data.gd")
const FireLightCard = preload("res://cards/fire_light_card.gd")
const CardLoadout = preload("res://cards/card_loadout.gd")
const CardLibrary = preload("res://cards/card_library.gd")
const CardArm = preload("res://cards/card_arm.gd")
const StreetView = preload("res://pixel_street_view.gd")
const FIREBALL = preload("res://art/pixel_city/fireball.png")
const IMPACT = preload("res://art/pixel_city/fire_impact.png")
const SPARK = preload("res://art/pixel_city/fire_spark.png")
const START := Vector2(10.92, 24.65)
const MAP_SIZE := Vector2i(24, 32)
const WALK_SPEED := 1.28
const SPRINT_SPEED := 2.18
const ENGAGE_RANGE := 2.25
const PLAYER_MAX_HP := 3
const ENEMY_MAX_HP := 6
const IMPACT_TIME := 0.32
const EXIT := Vector2(12.0, 9.5)
const WINDUP_TIME := 0.70

var footprints: Array[Rect2] = []
var map := PackedByteArray()
var objects: Array[Dictionary] = []
var lamp_positions := PackedVector2Array()
var library := CardLibrary.new()
var loadout := CardLoadout.new()
var cooldowns := PackedFloat32Array()
var won := false
var gust_time := 0.0
var shield_time := 0.0
var haste_time := 0.0
var hidden_time := 0.0
var reveal_time := 0.0
var slow_time := 0.0
var stun_time := 0.0
var reward_time := 0.0
var light_tint := Color.WHITE
var shot_tint := Color.WHITE
var shot_effect := ""
var street: StreetView
var card_arm: CardArm
var status: Label
var objective: Label
var card_labels: Array[Label] = []
var notice: Label
var player := START
var velocity := Vector2.ZERO
var angle := 0.0
var pitch := 0.0
var fov := 78.0
var step_phase := 0.0
var enemy := Vector2(11.0, 20.22)
var enemy_heading := -2.42
var enemy_stride := 0.0
var enemy_gait := 0.0
var patrol_direction := -1.0
var patrol_pause := 1.8
var player_hp := PLAYER_MAX_HP
var enemy_hp := ENEMY_MAX_HP
var enemy_windup := 0.0
var enemy_recovery := 0.0
var in_combat := false
var light_time := 0.0
var max_light_time := 1.0
var light_rise := 0.0
var fire_effect := 0.0
var fire_impact := Vector2.ZERO
var shot_origin := Vector2.ZERO
var shot_target := Vector2.ZERO
var shot_age := 0.0
var shot_duration := 0.0
var shot_damage := 0
var active_cast_slot := -1
var selected_slot := 0
var cast_card: CardData
var cast_age := 0.0
var previous_player := START
var previous_enemy := Vector2(11.0, 20.22)
var previous_enemy_heading := -2.42
var previous_stride := 0.0
var render_player := START
var render_enemy := Vector2(11.0, 20.22)
var render_enemy_heading := -2.42
var render_stride := 0.0
var render_angle := 0.0
var render_pitch := 0.0
var render_fov := 78.0
var render_bob := 0.0
var render_fraction := 0.0


func _ready() -> void:
	_build_map()
	cooldowns.resize(CardLoadout.SLOT_COUNT)
	loadout.equip(0, library.draw_common())
	var display := SubViewport.new()
	display.size = Vector2i(StreetView.WIDTH, StreetView.HEIGHT)
	display.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(display)
	street = StreetView.new()
	street.world = self
	display.add_child(street)
	var view_panel := TextureRect.new()
	view_panel.texture = display.get_texture()
	view_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	view_panel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view_panel.size = Vector2(StreetView.WIDTH, StreetView.HEIGHT) * 2
	view_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(view_panel)
	_build_hud()
	_update_screen()
	if not OS.has_feature("web"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if won or player_hp <= 0:
		return
	if event is InputEventMouseMotion:
		var dragging: bool = OS.has_feature("web") and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not dragging:
			return
		angle = wrapf(angle + event.relative.x * 0.0032, -PI, PI)
		pitch = clampf(pitch - event.relative.y * 0.16, -21.0, 21.0)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.physical_keycode >= KEY_1 and event.physical_keycode <= KEY_5:
		_request_cast(event.physical_keycode - KEY_1)
		return
	match event.physical_keycode:
		KEY_SPACE:
			_request_cast(selected_slot)
		KEY_ESCAPE, KEY_TAB:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
		KEY_R:
			get_tree().reload_current_scene()


func _tick_timers(delta: float) -> void:
	for slot in cooldowns.size():
		cooldowns[slot] = maxf(0.0, cooldowns[slot] - delta)
	gust_time = maxf(0.0, gust_time - delta)
	shield_time = maxf(0.0, shield_time - delta)
	haste_time = maxf(0.0, haste_time - delta)
	hidden_time = maxf(0.0, hidden_time - delta)
	reveal_time = maxf(0.0, reveal_time - delta)
	slow_time = maxf(0.0, slow_time - delta)
	stun_time = maxf(0.0, stun_time - delta)
	reward_time = maxf(0.0, reward_time - delta)
	light_time = maxf(0.0, light_time - delta)
	light_rise = move_toward(light_rise, 1.0 if light_time > 0.0 else 0.0, delta * 5.8)
	fire_effect = maxf(0.0, fire_effect - delta)


func _physics_process(delta: float) -> void:
	if won or player_hp <= 0:
		return
	previous_player = player
	previous_enemy = enemy
	previous_enemy_heading = enemy_heading
	previous_stride = enemy_stride
	_tick_timers(delta)
	_update_projectile(delta)
	_move_player(delta)
	_move_enemy(delta)
	if enemy_hp == 0 and player.distance_to(EXIT) < 0.55:
		won = true
	if won or player_hp <= 0:
		active_cast_slot = -1
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	if active_cast_slot >= 0:
		var next_age := cast_age + delta
		if cast_age < CardArm.LIFT_TIME and next_age >= CardArm.LIFT_TIME and player_hp > 0:
			_release_card()
		cast_age = next_age
		if cast_age >= CardArm.END_TIME:
			active_cast_slot = -1
			cast_card = null
			cast_age = 0.0


func _process(delta: float) -> void:
	var interp := clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0)
	render_fraction = interp / Engine.physics_ticks_per_second
	render_player = previous_player.lerp(player, interp)
	render_enemy = previous_enemy.lerp(enemy, interp)
	render_enemy_heading = lerp_angle(previous_enemy_heading, enemy_heading, interp)
	render_stride = lerpf(previous_stride, enemy_stride, interp)
	var response := 1.0 - exp(-25.0 * delta)
	render_angle = lerp_angle(render_angle, angle, response)
	render_pitch = lerpf(render_pitch, pitch, response)
	render_fov = lerpf(render_fov, fov, response)
	var grounded_bob := sin(step_phase) * 0.15 * velocity.length()
	render_bob = lerpf(render_bob, grounded_bob, 1.0 - exp(-10.0 * delta))
	_update_screen()


func _move_player(delta: float) -> void:
	if OS.has_feature("web"):
		var turn := float(Input.is_physical_key_pressed(KEY_E)) - float(Input.is_physical_key_pressed(KEY_Q))
		angle = wrapf(angle + turn * delta * 2.35, -PI, PI)
	var y := float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP))
	var x := float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT))
	var direction := Vector2(x, y).normalized().rotated(angle)
	var sprint := direction != Vector2.ZERO and Input.is_physical_key_pressed(KEY_SHIFT)
	var speed := SPRINT_SPEED if sprint else WALK_SPEED
	velocity = velocity.move_toward(direction * speed * (1.55 if haste_time > 0.0 else 1.0), 12.0 * delta)
	player = _slide(player, velocity * delta, 0.11)
	fov = lerpf(fov, 84.0 if sprint else 78.0, 1.0 - exp(-11.0 * delta))
	step_phase += velocity.length() * 8.0 * delta


func _move_enemy(delta: float) -> void:
	if enemy_hp <= 0:
		return
	if stun_time > 0.0 or hidden_time > 0.0:
		enemy_windup = 0.0
		enemy_stride = move_toward(enemy_stride, 0.0, delta * 2.3)
		return
	var offset := player - enemy
	var distance := offset.length()
	var clear := _has_path(enemy, player)
	if in_combat and distance > 3.5:
		in_combat = false
		enemy_windup = 0.0
	if not in_combat and clear and distance < ENGAGE_RANGE:
		in_combat = true
	if not in_combat:
		_patrol_enemy(delta)
		return
	enemy_heading = lerp_angle(enemy_heading, atan2(offset.x, -offset.y), 1.0 - exp(-7.5 * delta))
	enemy_recovery = maxf(0.0, enemy_recovery - delta)
	if enemy_windup > 0.0:
		enemy_stride = move_toward(enemy_stride, 0.0, delta * 2.3)
		enemy_windup -= delta
		if enemy_windup <= 0.0:
			enemy_recovery = 1.5
			if distance < 0.53 and clear:
				if shield_time > 0.0:
					shield_time = 0.0
				else:
					player_hp -= 1
		return
	if clear and distance < 0.44:
		enemy_stride = move_toward(enemy_stride, 0.0, delta * 2.3)
		if enemy_recovery == 0.0:
			enemy_windup = WINDUP_TIME
		return
	_step_enemy(offset.normalized(), 0.28 if slow_time > 0.0 else 0.78, delta)


func _patrol_enemy(delta: float) -> void:
	patrol_pause = maxf(0.0, patrol_pause - delta)
	if patrol_pause > 0.0:
		enemy_stride = move_toward(enemy_stride, 0.0, delta * 2.3)
		return
	var target := Vector2(10.32 if patrol_direction < 0.0 else 11.63, 20.22)
	var offset := target - enemy
	if offset.length() < 0.09:
		patrol_direction *= -1.0
		patrol_pause = 0.56
		return
	enemy_heading = lerp_angle(enemy_heading, atan2(offset.x, -offset.y), 1.0 - exp(-6.0 * delta))
	_step_enemy(offset.normalized(), 0.41, delta)


func _step_enemy(direction: Vector2, speed: float, delta: float) -> void:
	var next := _slide(enemy, direction * speed * delta, 0.15)
	var distance := next.distance_to(enemy)
	enemy = next
	enemy_gait += distance * 23.0
	enemy_stride = move_toward(enemy_stride, sin(enemy_gait) * minf(distance * 24.0, 0.43), delta * 4.0)


func _request_cast(slot: int) -> void:
	if active_cast_slot >= 0 or player_hp <= 0 or won:
		return
	var card := loadout.card_at(slot)
	if card == null:
		return
	selected_slot = slot
	if cooldowns[slot] > 0.0:
		return
	cooldowns[slot] = card.cooldown
	active_cast_slot = slot
	cast_card = card
	cast_age = 0.0


func _release_card() -> void:
	var targeting := in_combat and enemy_hp > 0 and _has_path(player, enemy)
	match cast_card.effect:
		"guard":
			shield_time = 4.0
		"heal":
			player_hp = mini(PLAYER_MAX_HP, player_hp + 1)
		"dash":
			haste_time = 2.5
	if not targeting:
		match cast_card.effect:
			"fire", "frost", "spark":
				max_light_time = 0.45 if cast_card.effect == "spark" else 1.0
				if cast_card is FireLightCard:
					max_light_time = cast_card.light_seconds
				light_time = max_light_time
				light_tint = cast_card.tint
				light_rise = maxf(0.32, light_rise)
			"echo":
				reveal_time = 4.0
			"veil":
				hidden_time = 3.0
			"gust", "sight":
				gust_time = 3.0
		return
	shot_effect = cast_card.effect
	shot_tint = cast_card.tint
	shot_damage = 3 if shot_effect == "sight" else 2
	if cast_card is FireLightCard:
		shot_damage = cast_card.damage
	if shot_effect == "spark":
		_hit_enemy(enemy)
		return
	var forward := (enemy - player).normalized()
	var right := Vector2(-forward.y, forward.x)
	shot_origin = player + forward * minf(0.46, player.distance_to(enemy) * 0.65) + right * 0.15
	shot_target = enemy
	shot_age = 0.0
	shot_duration = clampf(0.13 + shot_origin.distance_to(shot_target) * 0.066, 0.135, 0.24)


func _hit_enemy(at: Vector2) -> void:
	fire_impact = at
	fire_effect = IMPACT_TIME
	enemy_hp = maxi(0, enemy_hp - shot_damage)
	if enemy_hp == 0:
		in_combat = false
		enemy_windup = 0.0
		var reward := library.draw_common([loadout.card_at(0).catalog_id])
		loadout.equip(1, reward)
		selected_slot = 1
		reward_time = 4.0
		return
	match shot_effect:
		"frost":
			slow_time = 3.5
		"echo":
			stun_time = 2.0
			enemy_windup = 0.0
		"veil":
			hidden_time = 2.5
			in_combat = false
			enemy_windup = 0.0
		"gust":
			enemy_windup = 0.0
			var push := (enemy - player).normalized() * 0.08
			for i in 12:
				enemy = _slide(enemy, push, 0.15)


func _update_projectile(delta: float) -> void:
	if shot_duration <= 0.0:
		return
	if enemy_hp > 0 and _has_path(shot_origin, enemy):
		shot_target = shot_target.lerp(enemy, minf(delta * 12.0, 1.0))
	shot_age += delta
	if shot_age < shot_duration:
		return
	shot_duration = 0.0
	if enemy_hp > 0 and enemy.distance_to(shot_target) < 0.44 and _has_path(shot_origin, enemy):
		_hit_enemy(shot_target)


func _slide(at: Vector2, motion: Vector2, radius: float) -> Vector2:
	var across := at + Vector2(motion.x, 0)
	if not _blocked(across, radius):
		at = across
	var onward := at + Vector2(0, motion.y)
	if not _blocked(onward, radius):
		at = onward
	return at


func _blocked(at: Vector2, radius: float) -> bool:
	for corner in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(1, 1)]:
		var sample: Vector2 = (at + corner * radius).floor()
		if _cell(Vector2i(sample)) > 0 and _footprint(Vector2i(sample)).has_point(at + corner * radius):
			return true
	for prop in objects:
		var clearance: float = radius + prop.collider
		if at.distance_squared_to(prop.position) < clearance * clearance:
			return true
	return false


func _cell(tile: Vector2i) -> int:
	if tile.x < 0 or tile.y < 0 or tile.x >= MAP_SIZE.x or tile.y >= MAP_SIZE.y:
		return 6
	return map[tile.y * MAP_SIZE.x + tile.x]


func _has_path(from: Vector2, to: Vector2) -> bool:
	var delta := to - from
	return delta.length_squared() < 0.0001 or trace(from, delta.normalized()).x >= delta.length()


func _footprint(tile: Vector2i) -> Rect2:
	if tile.x < 0 or tile.y < 0 or tile.x >= MAP_SIZE.x or tile.y >= MAP_SIZE.y:
		return Rect2(Vector2(tile), Vector2.ONE)
	return footprints[tile.y * MAP_SIZE.x + tile.x]


# Walk the lot grid, intersecting actual ground-floor setbacks for line of sight.
func trace(at: Vector2, ray: Vector2) -> Vector4:
	var tile := Vector2i(at.floor())
	var step := Vector2i(1 if ray.x >= 0 else -1, 1 if ray.y >= 0 else -1)
	var increment := Vector2(1.0 / maxf(absf(ray.x), 0.000001), 1.0 / maxf(absf(ray.y), 0.000001))
	var edge := Vector2(tile) + Vector2(1.0 if step.x > 0 else 0.0, 1.0 if step.y > 0 else 0.0)
	var next := (edge - at).abs() * increment
	for ignored in range(MAP_SIZE.x + MAP_SIZE.y):
		var id := _cell(tile)
		if id > 0:
			var box := _footprint(tile)
			var near_corner := Vector2(box.position.x if step.x > 0 else box.end.x,
				box.position.y if step.y > 0 else box.end.y)
			var entry := (near_corner - at) * Vector2(step) * increment
			var leave := entry + box.size * increment
			var start := maxf(0.0, maxf(entry.x, entry.y))
			if start < minf(leave.x, leave.y):
				return Vector4(start, 0, id, 0)
		if next.x < next.y:
			next.x += increment.x
			tile.x += step.x
		else:
			next.y += increment.y
			tile.y += step.y
	return Vector4(99.0, 0.0, 0.0, 0.0)


func visible_sprites() -> Array[Dictionary]:
	var props: Array[Dictionary] = []
	if shot_duration > 0.0:
		_draw_fire_trail(props)
	if fire_effect > 0.0:
		_draw_fire_impact(props)
	return props


func _draw_fire_trail(props: Array[Dictionary]) -> void:
	var t := clampf((shot_age + render_fraction) / shot_duration, 0.0, 1.0)
	for step in 6:
		var path := t - step * 0.115
		if path < 0.0:
			continue
		var lift := lerpf(0.37, 0.27, path) + sin(path * PI) * 0.075
		props.append({"position": shot_origin.lerp(shot_target, path),
			"image": FIREBALL if step == 0 else SPARK, "emissive": true, "tint": shot_tint,
			"height": 0.123 if step == 0 else 0.057 - step * 0.008, "elevation": lift,
			"opacity": 1.0 - float(step) * 0.13})


func _draw_fire_impact(props: Array[Dictionary]) -> void:
	var t := clampf(1.0 - (fire_effect - render_fraction) / IMPACT_TIME, 0.0, 1.0)
	props.append({"position": fire_impact, "image": IMPACT, "emissive": true, "tint": shot_tint,
		"height": lerpf(0.22, 0.48, 1.0 - pow(1.0 - t, 3.0)), "elevation": 0.15,
		"opacity": pow(1.0 - t, 1.6)})
	for index in 9:
		var direction := Vector2.from_angle(index * TAU / 9.0 + 0.22)
		var speed := 0.26 + float(index % 4) * 0.10
		var lift := 0.30 + sin(t * PI * 0.85) * (0.10 + float(index % 3) * 0.05)
		props.append({"position": fire_impact + direction * speed * t, "image": SPARK,
			"emissive": true, "tint": shot_tint, "height": 0.04 + (1.0 - t) * 0.022, "elevation": lift,
			"opacity": (1.0 - t) * 0.95})


func _block(x: int, y: int, width: int, depth: int, type: int) -> void:
	for cell_y in range(y, y + depth):
		for cell_x in range(x, x + width):
			map[cell_y * MAP_SIZE.x + cell_x] = type


func _shape_houses() -> void:
	var setbacks := [0.06, 0.19, 0.0, 0.24, 0.09, 0.14, 0.29, 0.04, 0.18, 0.0, 0.12]
	var styles := [1, 8, 4, 7, 3, 10, 2, 9, 5, 11, 6]
	footprints.resize(map.size())
	for y in MAP_SIZE.y:
		for x in MAP_SIZE.x:
			var i := y * MAP_SIZE.x + x
			if map[i] == 0:
				continue
			var style: int = styles[(x * 3 + y * 5 + map[i] * 2) % styles.size()]
			map[i] = style
			var inset: float = setbacks[style - 1]
			var box := Rect2(x, y, 1, 1)
			for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
				var neighbor: Vector2i = Vector2i(x, y) + [Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN][side]
				if _cell(neighbor) == 0:
					box = box.grow_side(side, -inset)
			footprints[i] = box


func _build_map() -> void:
	map.resize(MAP_SIZE.x * MAP_SIZE.y)
	_block(0, 0, MAP_SIZE.x, 1, 6)
	_block(0, MAP_SIZE.y - 1, MAP_SIZE.x, 1, 6)
	_block(0, 1, 1, MAP_SIZE.y - 2, 4)
	_block(MAP_SIZE.x - 1, 1, 1, MAP_SIZE.y - 2, 4)
	_block(6, 23, 4, 5, 1)
	_block(12, 22, 4, 6, 2)
	_block(6, 19, 4, 3, 3)
	_block(12, 18, 4, 3, 4)
	_block(5, 15, 5, 3, 6)
	_block(14, 14, 3, 3, 5)
	_block(6, 7, 4, 5, 2)
	_block(14, 7, 5, 5, 1)
	_block(8, 2, 5, 3, 5)
	_block(16, 2, 4, 4, 3)
	for y in [3, 9, 16, 23, 28]:
		_block(2, y, 2, 3 if y != 28 else 2, 4)
	for y in [3, 9, 15, 21, 27]:
		_block(20, y, 2, 3, 6)
	_shape_houses()
	for at in [
		Vector2(10.12, 22.83), Vector2(11.86, 20.76), Vector2(10.17, 17.44),
		Vector2(13.17, 15.36), Vector2(9.91, 12.10), Vector2(13.50, 9.55),
		Vector2(4.37, 19.52), Vector2(17.48, 19.27), Vector2(18.48, 12.52),
	]:
		var dim := objects.size() % 3 == 0
		if dim:
			lamp_positions.append(at)
		objects.append({"position": at, "model": "lamp", "dim": dim, "shadow": Vector2(0.10, 0.07), "collider": 0.052})
	for at in [Vector2(10.27, 22.86), Vector2(11.75, 21.35), Vector2(10.18, 18.62),
			Vector2(13.53, 15.88), Vector2(7.43, 13.08), Vector2(17.9, 22.55)]:
		objects.append({"position": at, "model": "barrel", "shadow": Vector2(0.13, 0.10), "collider": 0.106})


func _label(layer: CanvasLayer, at: Vector2, tint := Color.WHITE) -> Label:
	var label := Label.new()
	label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", HUD_FONT)
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_shadow_color", Color("#15141b"))
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.position = at
	label.modulate = tint
	layer.add_child(label)
	return label


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.transform = Transform2D(0.0, Vector2.ONE * (4.0 / 3.0), 0.0, Vector2.ZERO)
	add_child(layer)
	status = _label(layer, Vector2(12, 10))
	objective = _label(layer, Vector2(12, 26), Color("#f6d9a9"))
	notice = _label(layer, Vector2(12, 207), Color("#99e0cc"))
	for slot in 2:
		card_labels.append(_label(layer, Vector2(12, 224 + slot * 16)))
	var controls := _label(layer, Vector2.ZERO, Color("#c6c7c6"))
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	controls.text = "WASD 이동  Shift 질주  숫자 카드  Esc 커서"
	if OS.has_feature("web"):
		controls.text += "\n시점   클릭 후 마우스 · 드래그 · Q/E"
	controls.position = Vector2(468.0 - controls.get_combined_minimum_size().x, 10)
	card_arm = CardArm.new()
	card_arm.loadout = loadout
	card_arm.mouse_filter = Control.MOUSE_FILTER_PASS
	card_arm.slot_pressed.connect(_request_cast)
	layer.add_child(card_arm)
	card_arm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var crosshair := ColorRect.new()
	crosshair.position = Vector2(239, 127)
	crosshair.size = Vector2(2, 2)
	crosshair.color = Color("#f2e1b5")
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(crosshair)


func _bearing(target: Vector2) -> String:
	var offset := target - player
	var turn := wrapf(atan2(offset.x, -offset.y) - angle, -PI, PI)
	var direction := "정면"
	if absf(turn) > 2.45:
		direction = "뒤쪽"
	elif absf(turn) > 0.23:
		direction = "오른쪽" if turn > 0.0 else "왼쪽"
	return "%s  %dm" % [direction, ceili(offset.length() * 3.2)]


func _update_hud() -> void:
	var title := "체력 %d / %d" % [player_hp, PLAYER_MAX_HP]
	if won or player_hp <= 0:
		status.text = "첫 지구 탈출 성공" if won else "쓰러졌다"
		objective.text = "R  다시 시작"
		notice.text = ""
		for label in card_labels:
			label.text = ""
		return
	if in_combat:
		title += "   ·   그림자 %d / %d" % [enemy_hp, ENEMY_MAX_HP]
		if enemy_windup > 0.0:
			title += "   ·   공격 임박"
	status.text = title
	if enemy_hp <= 0:
		objective.text = "북쪽 출구 도달   ·   " + _bearing(EXIT)
	elif not in_combat and reveal_time <= 0.0:
		objective.text = "북쪽 골목에서 그림자 처치"
	else:
		objective.text = "그림자 처치   ·   " + _bearing(enemy)
	notice.text = ""
	if reward_time > 0.0:
		notice.text = "2번 카드 획득   ·   " + loadout.card_at(1).title
	elif hidden_time > 0.0:
		notice.text = "은신 중"
	elif shield_time > 0.0:
		notice.text = "방어막"
	elif haste_time > 0.0:
		notice.text = "가속 중"
	elif reveal_time > 0.0 and enemy_hp > 0:
		notice.text = "그림자 감지   ·   " + ("가시거리 안" if _has_path(player, enemy) else "벽 너머")
	for slot in card_labels.size():
		var card := loadout.card_at(slot)
		if card == null:
			continue
		var label := card_labels[slot]
		var wait := "준비" if cooldowns[slot] <= 0.0 else "%.1f초" % (ceilf(cooldowns[slot] * 10.0) / 10.0)
		label.text = "%d   %s   ·   %s   ·   %s" % [slot + 1, card.title, card.description, wait]
		label.modulate = Color("#aeaaa8") if cooldowns[slot] > 0.0 else card.tint.lerp(Color.WHITE, 0.62)


func _update_screen() -> void:
	_update_hud()
	var flame := light_rise * smoothstep(0.0, minf(max_light_time, 0.21), light_time)
	street.update_view(render_player, render_angle, render_fov, render_pitch + render_bob, flame)
	card_arm.display(selected_slot, active_cast_slot, cast_age + render_fraction if active_cast_slot >= 0 else 0.0)
