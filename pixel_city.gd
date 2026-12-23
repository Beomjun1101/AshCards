extends Node2D

const HUD_FONT = preload("res://art/fonts/Galmuri11.ttf")
const CardData = preload("res://cards/card_data.gd")
const DistrictField = preload("res://district_field.gd")
const Landscape = preload("res://landscape.gd")
const Codex = preload("res://cards/codex.gd")
const CardLoadout = preload("res://cards/card_loadout.gd")
const CardLibrary = preload("res://cards/card_library.gd")
const CardArm = preload("res://cards/card_arm.gd")
const StreetView = preload("res://pixel_street_view.gd")
const FIREBALL = preload("res://art/pixel_city/fireball.png")
const IMPACT = preload("res://art/pixel_city/fire_impact.png")
const SPARK = preload("res://art/pixel_city/fire_spark.png")
const START := Vector2(10.92, 24.65)
const MAP_SIZE := Vector2i(52, 44)
const WALK_SPEED := 1.28
const SPRINT_SPEED := 2.18
const ENGAGE_RANGE := 2.25
const PLAYER_MAX_HP := 3
const ENEMY_MAX_HP := 6
const IMPACT_TIME := 0.32
const EXIT := Vector2(42.5, 4.6)
const WATCH := [Vector2(11.0,20.22),Vector2(25.5,22.4),Vector2(42.5,9.5)]
const WARDENS := ["골목의 그림자","석교의 창병","마지막 종지기"]
const STRENGTH := [ENEMY_MAX_HP,10,16]
const WINDUP_TIME := 0.70

var stage := 0
var sound := preload("res://district_audio.gd").new()
var foot_distance := 0.0
var route_start := Vector2i(-1,-1)
var route_end := Vector2i(-1,-1)
var waypoint := Vector2.ZERO
var field := DistrictField.new()
var landscape := Landscape.new()
var codex := Codex.new()
var shot_card: CardData
var chapter_delay := 0.0
var practice_parent: Node
var practice_id := 0
var checkpoint := {}
var guide: Label
var controls: Label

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
var light_tint := Color.WHITE
var shot_tint := Color.WHITE
var fiery_shot := false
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
	add_child(sound)
	sound.setup()
	_build_map()
	field.setup(self)
	cooldowns.resize(CardLoadout.SLOT_COUNT)
	if practice_id > 0:
		loadout.equip(0, library.by_id(practice_id))
		enemy_hp = 24
	else:
		loadout.equip(0, library.draw_common())
	_save_checkpoint()
	var display := SubViewport.new()
	display.size = Vector2i(StreetView.WIDTH, StreetView.HEIGHT)
	display.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(display)
	street = StreetView.new()
	street.world = self
	display.add_child(street)
	display.add_child(field)
	var view_panel := TextureRect.new()
	view_panel.texture = display.get_texture()
	view_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	view_panel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view_panel.size = Vector2(StreetView.WIDTH, StreetView.HEIGHT) * 3
	view_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(view_panel)
	_build_hud()
	_update_screen()
	if not OS.has_feature("web"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if won or player_hp <= 0 or codex.visible:
		return
	if event is InputEventMouseMotion:
		var dragging: bool = OS.has_feature("web") and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not dragging:
			return
		angle = wrapf(angle + event.relative.x * 0.0032, -PI, PI)
		pitch = clampf(pitch - event.relative.y * 0.16, -21.0, 21.0)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			var step := 1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1
			for i in 5:
				selected_slot = wrapi(selected_slot+step,0,5)
				if loadout.card_at(selected_slot)!=null:
					break


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: Key = event.physical_keycode
	if key==KEY_M:
		sound.set_muted(not sound.muted)
		field.tell("음소거" if sound.muted else "효과음 켜짐",1.0)
		return
	if codex.visible:
		if key in [KEY_C,KEY_ESCAPE]:
			codex.hide()
		else:
			codex.handle_key(key)
		return
	if not field.pending.is_empty() and player_hp>0 and not won:
		if key==KEY_ESCAPE:
			field.pending.clear()
			return
		if key>=KEY_1 and key<=KEY_5:
			field.exchange(key-KEY_1)
			return
	if key == KEY_C:
		sound.cue("page")
		codex.open_at(loadout.card_at(selected_slot).catalog_id)
		return
	if event.physical_keycode >= KEY_1 and event.physical_keycode <= KEY_5:
		_request_cast(event.physical_keycode - KEY_1)
		return
	match event.physical_keycode:
		KEY_SPACE:
			_request_cast(selected_slot)
		KEY_ESCAPE, KEY_TAB:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
		KEY_F:
			field.interact()
		KEY_R:
			if practice_parent != null:
				_return_from_practice()
			elif player_hp<=0:
				_restore_checkpoint()
			else:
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
	field.tick(delta)
	light_time = maxf(0.0, light_time - delta)
	light_rise = move_toward(light_rise, 1.0 if light_time > 0.0 else 0.0, delta * 5.8)
	fire_effect = maxf(0.0, fire_effect - delta)


func _physics_process(delta: float) -> void:
	if won or player_hp <= 0 or codex.visible:
		return
	previous_player = player
	previous_enemy = enemy
	previous_enemy_heading = enemy_heading
	previous_stride = enemy_stride
	_tick_timers(delta)
	if player_hp>0:
		_update_projectile(delta)
		_move_player(delta)
		_move_enemy(delta)
	if chapter_delay>0.0 and player_hp>0:
		chapter_delay = maxf(0.0,chapter_delay-delta)
		if chapter_delay<=0.0:
			_next_watch()
	if player_hp>0 and practice_id==0 and enemy_hp == 0 and stage==2 and player.distance_to(EXIT) < 0.55:
		won = true
		sound.cue("victory")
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
	if codex.visible:
		return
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
	var speed := field.movement(SPRINT_SPEED if sprint else WALK_SPEED, y<0.0)
	velocity = velocity.move_toward(direction * speed * (1.55 if haste_time > 0.0 else 1.0), 12.0 * delta)
	var last := player
	player = _slide(player, velocity * delta, 0.11)
	foot_distance += player.distance_to(last)
	if foot_distance>0.52:
		foot_distance = 0.0
		if not field.active("silence"):
			sound.step(landscape.is_bridge(Vector2i(player.floor())) and absf(player.y-22.5)>4)
	fov = lerpf(fov, 84.0 if sprint else 78.0, 1.0 - exp(-11.0 * delta))
	step_phase += velocity.length() * 8.0 * delta


func _move_enemy(delta: float) -> void:
	if enemy_hp <= 0:
		return
	if hidden_time > 0.0:
		in_combat = false
	if stun_time > 0.0 or field.divert(delta) or hidden_time > 0.0:
		enemy_windup = 0.0
		enemy_stride = move_toward(enemy_stride, 0.0, delta * 2.3)
		return
	var offset := player - enemy
	var distance := offset.length()
	var clear := _has_path(enemy, player)
	if in_combat and (distance > 3.5 or not clear):
		in_combat = false
		enemy_windup = 0.0
	if not in_combat and clear and distance < field.aggro_radius():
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
			if distance < [0.53,0.88,0.68][stage] and clear and not field.active("disarmed"):
				field.wound(true)
				if stage==2:
					field.enable("mired",0.7)
		return
	if clear and distance < [0.44,0.73,0.54][stage]:
		enemy_stride = move_toward(enemy_stride, 0.0, delta * 2.3)
		if enemy_recovery == 0.0 and not field.active("disarmed"):
			enemy_windup = WINDUP_TIME
		return
	_step_enemy(offset.normalized(), [0.78,0.67,1.02][stage], delta)


func _patrol_enemy(delta: float) -> void:
	patrol_pause = maxf(0.0, patrol_pause - delta)
	if patrol_pause > 0.0:
		enemy_stride = move_toward(enemy_stride, 0.0, delta * 2.3)
		return
	var target: Vector2 = WATCH[stage] + Vector2.RIGHT * patrol_direction * 0.64
	var offset := target - enemy
	if offset.length() < 0.09:
		patrol_direction *= -1.0
		patrol_pause = 0.56
		return
	enemy_heading = lerp_angle(enemy_heading, atan2(offset.x, -offset.y), 1.0 - exp(-6.0 * delta))
	_step_enemy(offset.normalized(), 0.41, delta)


func _step_enemy(direction: Vector2, speed: float, delta: float) -> void:
	if field.active("root"):
		return
	if slow_time>0.0:
		speed *= 0.36
	if field.active("wet"):
		speed *= 0.73
	var next := _slide(enemy, direction * speed * delta, 0.15)
	var distance := next.distance_to(enemy)
	enemy = next
	enemy_gait += distance * 23.0
	enemy_stride = move_toward(enemy_stride, sin(enemy_gait) * minf(distance * 24.0, 0.43), delta * 4.0)


func _request_cast(slot: int) -> void:
	if active_cast_slot >= 0 or player_hp <= 0 or won or codex.visible:
		return
	var card := loadout.card_at(slot)
	if card == null:
		return
	selected_slot = slot
	if cooldowns[slot] > 0.0:
		return
	if card.explore.size()==1 and not in_combat:
		field.tell("전투 중에만 사용할 수 있다")
		return
	cooldowns[slot] = card.cooldown
	active_cast_slot = slot
	cast_card = card
	sound.cue("cast")
	cast_age = 0.0


func _release_card() -> void:
	var targeting := in_combat and enemy_hp > 0 and _has_path(player, enemy)
	if not targeting:
		if cast_card.explore.size()==1:
			cooldowns[active_cast_slot] = 0.0
			return
		field.tell(cast_card.explore[0],1.8)
		field.run(cast_card.explore,cast_card.rank,false)
		return
	shot_card = cast_card
	shot_tint = cast_card.tint
	shot_damage = cast_card.power + field.shot_bonus()
	fiery_shot = cast_card.battle.has("fireball") or cast_card.battle.has("burn")
	if fiery_shot:
		sound.cue("fire")
	if cast_card.battle.has("instant"):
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
	field.tell(shot_card.battle[0],1.5)
	field.run(shot_card.battle,shot_card.rank,true)
	_damage_enemy(shot_damage)


func _damage_enemy(amount: int) -> void:
	if enemy_hp<=0:
		return
	enemy_hp = maxi(0,enemy_hp-amount)
	sound.cue("hit" if enemy_hp>0 else "bell")
	if enemy_hp>0:
		return
	in_combat = false
	enemy_windup = 0.0
	if practice_id>0:
		chapter_delay = 2.0
		return
	if stage<2:
		chapter_delay = 1.2
		var excluded := []
		for i in 5:
			if loadout.card_at(i):
				excluded.append(loadout.card_at(i).catalog_id)
		if not field.give(library.draw_rank(stage*2,excluded)):
			field.coins += 2
			field.tell("주머니가 가득 찼다 · 동전 +2")
	else:
		field.tell("종소리가 멎었다 · 북문이 열렸다",4.0)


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
		if landscape.is_water(Vector2i(sample)):
			return true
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
		var point := shot_origin.lerp(shot_target,path)
		if not fiery_shot:
			var spread := sin(path * PI)*0.117
			var side := (shot_target-shot_origin).normalized().orthogonal()
			if shot_card.battle.has("triple") or shot_card.battle.has("storm"):
				for signum in [-1,1]:
					props.append({"position":point+side*spread*signum,"image":SPARK,"tint":shot_tint,
						"height":0.075-step*0.009,"elevation":lift+0.06,"opacity":1.0-step*0.13})
			else:
				point += side * spread * sin(path*TAU)
				lift += 0.04 * cos(path*TAU)
		props.append({"position": point,
			"image": FIREBALL if step == 0 and fiery_shot else SPARK, "emissive": true, "tint": shot_tint,
			"height": 0.123 if step == 0 else 0.057 - step * 0.008, "elevation": lift,
			"opacity": 1.0 - float(step) * 0.13})


func _draw_fire_impact(props: Array[Dictionary]) -> void:
	var t := clampf(1.0 - (fire_effect - render_fraction) / IMPACT_TIME, 0.0, 1.0)
	props.append({"position": fire_impact, "image": IMPACT if fiery_shot else SPARK, "emissive": true, "tint": shot_tint,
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
	var streets := [[1,2,7,8,4,3,5,6,9,10,11],[3,8,9,11,7,1,4,5,6],[10,11,4,6,10,9,8,5,2]]
	var west := [3,7,2,8,1]
	var east := [10,9,5,4,6,11]
	footprints.resize(map.size())
	for y in MAP_SIZE.y:
		for x in MAP_SIZE.x:
			var i := y * MAP_SIZE.x + x
			if map[i] == 0:
				continue
			var styles: Array = streets[0 if x<21 else (1 if y>16 else 2)]
			var seed_index := absi(hash(Vector2i(y+128,x+173)))
			var style: int = styles[seed_index%styles.size()]
			for attempt in styles.size():
				if (x==0 or map[i-1]!=style) and (y==0 or map[i-MAP_SIZE.x]!=style):
					break
				style = styles[(seed_index+attempt+1)%styles.size()]
			if x==9 and y>=23 and y<=27:
				style = west[y-23]
			elif x==12 and y>=22 and y<=27:
				style = east[y-22]
			elif x in [40,44] and y==5:
				style = 10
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
	# West bank. Broken lengths of street open into a triangular market,
	# a mill quay, the south yards and a walled hospice court.
	for r in [Rect2i(2,3,3,5),Rect2i(2,11,2,6),Rect2i(2,20,2,3),
			Rect2i(2,26,2,6),Rect2i(5,30,4,2),Rect2i(11,30,4,4),
			Rect2i(17,25,3,7),Rect2i(17,32,4,1),Rect2i(3,35,5,5),
			Rect2i(8,38,6,2),Rect2i(16,36,2,5),Rect2i(18,39,3,2),
			Rect2i(19,2,2,4),Rect2i(19,10,2,4),Rect2i(18,15,3,2),
			Rect2i(18,20,3,1),Rect2i(18,23,2,1)]:
		_block(r.position.x,r.position.y,r.size.x,r.size.y,1)
	# East bank. Cloister, stepped terraces, customs yard, shipyards.
	for r in [Rect2i(32,2,5,5),Rect2i(37,2,3,2),Rect2i(40,2,5,2),
			Rect2i(39,4,2,3),Rect2i(44,4,2,3),Rect2i(47,3,3,7),
			Rect2i(33,10,4,2),Rect2i(34,12,3,4),Rect2i(38,11,3,3),
			Rect2i(44,11,4,3),Rect2i(47,14,3,3),Rect2i(32,18,4,3),
			Rect2i(36,19,2,2),Rect2i(39,16,2,4),Rect2i(43,17,2,5),
			Rect2i(46,19,3,3),Rect2i(31,24,4,4),Rect2i(35,24,4,2),
			Rect2i(41,24,4,6),Rect2i(47,25,3,2),Rect2i(37,28,2,5),
			Rect2i(32,30,4,3),Rect2i(42,32,3,4),Rect2i(45,33,3,2),
			Rect2i(48,30,2,5),Rect2i(31,37,5,4),Rect2i(37,36,3,2),
			Rect2i(38,39,7,2),Rect2i(47,37,2,4)]:
		_block(r.position.x,r.position.y,r.size.x,r.size.y,2)
	_shape_houses()
	for at in [
		Vector2(10.12, 22.83), Vector2(11.86, 20.76), Vector2(10.17, 17.44),
		Vector2(13.17, 15.36), Vector2(9.91, 12.10), Vector2(13.50, 9.55),
		Vector2(4.37, 19.52), Vector2(17.48, 19.27), Vector2(18.48, 12.52),
		Vector2(21.24,21.12),Vector2(30.3,23.81),Vector2(36.3,23.64),Vector2(41.3,14.2),
		Vector2(43.77,8.01),Vector2(32.6,8.39),Vector2(23.18,35.89),Vector2(31.88,33.2),
	]:
		var dim := objects.size()<9 and objects.size() % 3 == 0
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
	layer.transform = Transform2D(0.0, Vector2.ONE * 2.0, 0.0, Vector2.ZERO)
	add_child(layer)
	status = _label(layer, Vector2(12, 10))
	objective = _label(layer, Vector2(12, 26), Color("#f6d9a9"))
	guide = _label(layer, Vector2(12,42),Color("#baaf9d"))
	notice = _label(layer, Vector2(12, 210), Color("#99e0cc"))
	for slot in 5:
		card_labels.append(_label(layer, Vector2(12, 244 if slot==0 else 228)))
	controls = _label(layer, Vector2.ZERO, Color("#c6c7c6"))
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	controls.text = "WASD 이동  F 조사  C 도감"
	controls.text += "\n1~5 카드  Shift 질주"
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
	layer.add_child(codex)
	codex.setup(library,HUD_FONT)
	codex.practice.connect(_practice)


func _bearing(target: Vector2) -> String:
	var offset := target - player
	var turn := wrapf(atan2(offset.x, -offset.y) - angle, -PI, PI)
	var direction := "정면"
	if absf(turn) > 2.45:
		direction = "뒤쪽"
	elif absf(turn) > 0.23:
		direction = "오른쪽" if turn > 0.0 else "왼쪽"
	return "%s  %dm" % [direction, ceili(offset.length() * 3.2)]


func _area() -> String:
	if landscape.is_bridge(Vector2i(player.floor())):
		return "목조 회랑" if player.y<15 else ("중앙 석교" if player.y<30 else "남쪽 부교")
	if player.x<21:
		if player.y>29:
			return "구호원 뒷마당"
		return "구시가" if player.y>16 else "서쪽 길드 거리"
	if player.x<31:
		return "잿물강 부두"
	return "종탑 수도원" if player.y<16 else ("동부 세관" if player.y<30 else "옛 조선소")


# Give a turn at the next obstruction, never reveal unexplored streets on the chart.
func _turn_to(goal: Vector2) -> String:
	var from_cell := Vector2i(player.floor())
	var goal_cell := Vector2i(goal.floor())
	if route_start!=from_cell or route_end!=goal_cell:
		route_start = from_cell
		route_end = goal_cell
		waypoint = goal
		var line := field.directions(goal)
		for i in range(1,line.size()-1):
			var a := Vector2i(line[i-1].floor())
			var b := Vector2i(line[i].floor())
			var c := Vector2i(line[i+1].floor())
			if b-a!=c-b:
				waypoint = line[i]
				break
	if waypoint.distance_to(goal)<1.0 or (player.distance_to(goal)<3.0 and _has_path(player,goal)):
		return _bearing(goal)
	return "다음 모퉁이  " + _bearing(waypoint)


func _update_hud() -> void:
	var title := "체력 %d / %d   ·   동전 %d" % [player_hp, PLAYER_MAX_HP,field.coins]
	var practice := practice_id>0
	guide.text = ""
	controls.visible = not won and player_hp>0 and not in_combat
	if won or player_hp <= 0:
		status.text = "세 봉인을 풀고 북문으로 탈출했다" if won else "쓰러졌다"
		if won:
			guide.text = "강에 다시 배가 뜨고, 마지막 피난민이 떠났다." if field.bells==3 else "물안개 너머에서 누군가 종을 기다린다."
		objective.text = "R  새 여정" if won else "R  마지막 구간에서 다시 시작"
		if practice:
			objective.text = "R  본편으로 돌아가기"
		notice.text = ""
		for label in card_labels:
			label.text = ""
		return
	if in_combat:
		title = "체력 %d / %d    %s %d / %d" % [player_hp,PLAYER_MAX_HP,WARDENS[stage],enemy_hp,24 if practice else STRENGTH[stage]]
		if enemy_windup > 0.0:
			title += "   ·   공격 임박"
	else:
		title += "   ·   " + _area()
	status.text = title
	if practice:
		objective.text = "연습 중   ·   R 본편 복귀   ·   C 카드 변경"
	elif enemy_hp<=0:
		objective.text = "북문 탈출   ·   " + _bearing(EXIT) if stage==2 else "봉인이 풀렸다"
	else:
		objective.text = "%d / 3   %s 처치   ·   %s" % [stage+1, WARDENS[stage], _bearing(enemy) if in_combat else _turn_to(enemy)]
	if field.active("ping"):
		guide.text = field.compass + "  ·  " + _bearing(field.current_target)
	elif field.active("scan") and enemy_hp>0:
		guide.text = "공격까지 %.1f초" % enemy_windup if enemy_windup>0 else "순찰 추적  ·  " + _bearing(enemy)
	elif not in_combat:
		var face := trace(player,Vector2.UP.rotated(angle))
		if face.x<1.5:
			var cell := Vector2i((player+Vector2.UP.rotated(angle)*(face.x+0.01)).floor())
			guide.text = street.buildings.trade_at(cell)
		elif stage==0 and player.distance_to(START)<0.65 and loadout.card_at(1)==null:
			guide.text = "앞쪽 왼편의 보물함에서 레어 카드 획득"
	notice.text = field.prompt
	if not field.pending.is_empty():
		notice.text = "%s 교체  1~5 선택 · Esc 취소" % field.pending.card.title
	elif field.active("message"):
		notice.text = field.message
	elif notice.text.is_empty():
		if hidden_time > 0.0:
			notice.text = "은신 중"
		elif shield_time > 0.0:
			notice.text = "방어막"
		elif haste_time > 0.0:
			notice.text = "가속 중"
		elif field.active("focus"):
			notice.text = "집중   ·   다음 공격 강화"
	for slot in card_labels.size():
		var card := loadout.card_at(slot)
		var label := card_labels[slot]
		label.visible = slot==selected_slot or cooldowns[slot]>0.0
		if slot==selected_slot:
			label.position = Vector2(12,244)
		else:
			label.position = Vector2(12+slot*50,228)
		if card == null:
			label.text = ""
			continue
		var wait := "준비" if cooldowns[slot] <= 0.0 else "%.1f초" % (ceilf(cooldowns[slot] * 10.0) / 10.0)
		var ability: String = card.battle[0] if in_combat else card.explore[0]
		label.text = "%d  %s  ·  %s  ·  %s" % [slot+1,card.title,ability,wait]
		if slot!=selected_slot:
			label.text = "%d  %s" % [slot+1,wait]
		var paper := Color("#e0d3bb") if slot==selected_slot else Color("#bab6ab")
		label.modulate = Color("#a19f9b") if cooldowns[slot]>0.0 else paper.lerp(card.tint,0.21)


func _update_screen() -> void:
	_update_hud()
	var flame := light_rise * smoothstep(0.0, minf(max_light_time, 0.21), light_time)
	street.update_view(render_player, render_angle, render_fov, render_pitch + render_bob, flame)
	field.queue_redraw()
	card_arm.display(selected_slot, active_cast_slot, cast_age + render_fraction if active_cast_slot >= 0 else 0.0)


func _save_checkpoint() -> void:
	var slots := []
	for i in 5:
		slots.append(loadout.card_at(i))
	checkpoint = {"stage":stage, "player":player, "angle":angle, "slots":slots,
		"selected":selected_slot, "items":field.items.duplicate(true), "coins":field.coins, "saved":field.saved,
		"bells":field.bells,"blessing":field.bells==3 and field.active("rescue")}


func _reset_watch() -> void:
	enemy = WATCH[stage]
	previous_enemy = enemy
	enemy_hp = 24 if practice_id>0 else STRENGTH[stage]
	enemy_windup = 0.0
	enemy_recovery = 0.0
	stun_time = 0.0
	slow_time = 0.0
	patrol_pause = 1.5
	in_combat = false
	field.delayed.clear()
	field.tracks.clear()
	field.sites.patrol = [enemy]
	for effect in ["brand","wet","root","blind","blocked","disarmed","scorch_tick"]:
		field.timers.erase(effect)


func _next_watch() -> void:
	if practice_id==0:
		stage += 1
	_reset_watch()
	player_hp = PLAYER_MAX_HP
	if practice_id==0:
		_save_checkpoint()
		field.tell("경계 해제 · 체력 회복 · 재시작 지점 기록",2.4)


func _restore_checkpoint() -> void:
	won = false
	chapter_delay = 0.0
	stage = checkpoint.stage
	player = checkpoint.player
	previous_player = player
	angle = checkpoint.angle
	pitch = 0.0
	velocity = Vector2.ZERO
	player_hp = PLAYER_MAX_HP
	selected_slot = checkpoint.selected
	for i in 5:
		loadout.equip(i,null)
	for i in 5:
		loadout.equip(i,checkpoint.slots[i])
	cooldowns.fill(0.0)
	active_cast_slot = -1
	cast_card = null
	shot_card = null
	shot_duration = 0.0
	for key in ["light_time","light_rise","fire_effect","haste_time","gust_time","hidden_time","shield_time","reveal_time"]:
		set(key,0.0)
	field.timers.clear()
	field.zones.clear()
	field.history.clear()
	field.route.clear()
	field.pending.clear()
	field.saved = checkpoint.saved
	field.items = checkpoint.items.duplicate(true)
	field.coins = checkpoint.coins
	field.bells = checkpoint.bells
	if checkpoint.blessing:
		field.enable("rescue",3600.0)
	field.prompt = ""
	_reset_watch()
	card_arm.queue_redraw()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# Practice has its own world. Keep the active run, map and cooldowns intact.
func _practice(id: int) -> void:
	codex.hide()
	var original: Node = self if practice_parent==null else practice_parent
	var trial: Node = load("res://pixel_city.tscn").instantiate()
	trial.practice_parent = original
	trial.practice_id = id
	trial.sound.muted = sound.muted
	if practice_parent==null:
		process_mode = Node.PROCESS_MODE_DISABLED
		visible = false
		status.get_parent().visible = false
		street.get_parent().render_target_update_mode = SubViewport.UPDATE_DISABLED
	else:
		queue_free()
	get_tree().root.add_child(trial)
	get_viewport().set_input_as_handled()


func _return_from_practice() -> void:
	practice_parent.sound.set_muted(sound.muted)
	practice_parent.visible = true
	practice_parent.status.get_parent().visible = true
	practice_parent.street.get_parent().render_target_update_mode = SubViewport.UPDATE_ALWAYS
	practice_parent.process_mode = Node.PROCESS_MODE_INHERIT
	get_viewport().set_input_as_handled()
	queue_free()
