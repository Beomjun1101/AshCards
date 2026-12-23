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
const OuterMaps = preload("res://outer_maps.gd")
var chapter := 0
var route_points: Array = []
var START := Vector2(10.92, 24.65)
const MAP_SIZE := Vector2i(52, 44)
const WALK_SPEED := 1.28
const SPRINT_SPEED := 2.18
const ENGAGE_RANGE := 2.25
const Campaign = preload("res://campaign.gd")
var gifts: Array = []
var hall := preload("res://vault.gd").new()
var vaults := [0,0,0,0,0,0]
var gear := [0,0,0]
var ore := 0
var view_panel := TextureRect.new()
var rescued := 0
var bells_rung := 0
var play_time := 0.0
var battle_time := 0.0
var flasks := 0
var in_trial := false
var seals := 0
var tracking := 0
var destination := Vector2.ZERO
var path_hint := PackedVector2Array()
var PLAYER_MAX_HP: int:
	get: return (7 if 1 in gifts else 5)+gear[1]
const ENEMY_MAX_HP := 6
const IMPACT_TIME := 0.32
var EXIT := Vector2(42.5, 4.6)
const Combat = preload("res://combat.gd")
var encounters: Array = Combat.WAVES
var display := SubViewport.new()
var fight := Combat.new()
const Loot = preload("res://cards/loot.gd")
const FX = preload("res://cards/spell_fx.gd")
const Links = preload("res://cards/resonance.gd")
var links := Links.new()
var loot := Loot.new()
var collection := preload("res://collection.gd").new()
var left_gate := false
var receipt: Label
var shop := preload("res://shop.gd").new()
var mentor := preload("res://tutorial.gd").new()
var battle_hud := preload("res://combat_hud.gd").new()
const Record = preload("res://journey_record.gd")
var menu := preload("res://journey_menu.gd").new()
var live := false
var fresh := {}
var weapon_level := 0
var crosshair := ColorRect.new()
var strike_from := Vector2.ZERO
var strike_to := Vector2.ZERO
var strike_time := 0.0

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
var slow_time: float:
	get: return fight.current.slow
	set(value): fight.current.slow = value
var stun_time: float:
	get: return fight.current.stun
	set(value): fight.current.stun = value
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
var enemy: Vector2:
	get: return fight.current.pos
	set(value): fight.current.pos = value
var enemy_heading: float:
	get: return fight.current.heading
	set(value): fight.current.heading = value
var player_hp := PLAYER_MAX_HP
var enemy_hp: int:
	get: return fight.current.hp
	set(value): fight.current.hp = value
var enemy_windup: float:
	get: return fight.current.windup
	set(value): fight.current.windup = value
var enemy_recovery: float:
	get: return fight.current.recovery
	set(value): fight.current.recovery = value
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
var render_player := START
var render_enemy := Vector2(11.0, 20.22)
var render_angle := 0.0
var render_pitch := 0.0
var render_fov := 78.0
var render_bob := 0.0
var render_fraction := 0.0


func _ready() -> void:
	add_child(sound)
	sound.setup()
	_build_map()
	fight.begin(self,0)
	field.setup(self)
	cooldowns.resize(CardLoadout.SLOT_COUNT)
	if practice_id > 0:
		loadout.equip(0, library.by_id(practice_id))
	else:
		loadout.equip(0, library.draw_common())
	loot.start(self,loadout.card_at(0).catalog_id)
	shop.setup(self,HUD_FONT)
	_save_checkpoint()
	display.size = Vector2i(StreetView.WIDTH, StreetView.HEIGHT)
	display.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(display)
	_mount_street()
	view_panel.texture = display.get_texture()
	view_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	view_panel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view_panel.size = Vector2(StreetView.WIDTH, StreetView.HEIGHT) * 3
	view_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(view_panel)
	_build_hud()
	_update_screen()
	live = get_tree().current_scene==self and practice_id==0
	if live:
		fresh = checkpoint.duplicate(true)
		loot.seen.clear()
		menu.data = Record.read(self)
		if not menu.data.is_empty():
			loot.seen = menu.data.loot.seen.duplicate()
		fight.begin(self,2)
		for m in fight.members:
			m.heading = -PI*0.5
		menu.open("title")
	elif not OS.has_feature("web"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _mount_street() -> void:
	if not hall.inside and practice_id==0:
		hall.find_entry(self)
	street = StreetView.new()
	street.world = self
	display.add_child(street)
	if not hall.inside:
		shop.build_exterior(street,street.street_material)
		if practice_id==0:
			hall.mount(self)
	display.add_child(field)


# Keep one viewport, HUD, inventory and music player across district changes.
func _build_district(index: int) -> void:
	if index==chapter:
		return
	chapter = index
	in_trial = false
	tracking = 0
	path_hint.clear()
	route_points = OuterMaps.ROUTES[index]
	encounters = Combat.WAVES if index==0 else Campaign.book(index)
	START = Vector2(10.92,24.65) if index==0 else route_points.front()
	EXIT = Vector2(42.5,4.6) if index==0 else route_points.back()
	player = START
	angle = 0.0 if index==0 else (route_points[1]-START).angle()+PI/2
	map.clear()
	objects.clear()
	lamp_positions.clear()
	footprints.clear()
	field.free()
	street.free()
	landscape = Landscape.new()
	field = DistrictField.new()
	shop.exterior = shop.Front.new()
	_build_map()
	fight.begin(self,0)
	field.setup(self)
	shop.setup(self,HUD_FONT)
	_mount_street()


func _cross_gate(choice: int) -> void:
	if not won or chapter>=Campaign.DISTRICTS.size()-1 or choice not in [0,1]:
		return
	gifts.append(chapter*2+choice)
	bells_rung += field.bells
	var purse := field.coins
	_build_district(chapter+1)
	player_hp = PLAYER_MAX_HP
	field.coins = purse
	loot.enter_district()
	_save_checkpoint()
	_restore_checkpoint(false)
	field.tell(Campaign.TASKS[chapter],5.5)
	sound.cue("bell")


func _unhandled_input(event: InputEvent) -> void:
	if won or player_hp <= 0 or collection.visible or codex.visible or shop.visible or menu.visible:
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
			fight.basic()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_request_cast(selected_slot)
		elif event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			var step := 1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1
			for i in 5:
				selected_slot = wrapi(selected_slot+step,0,5)
				if loadout.card_at(selected_slot)!=null:
					break


func at_gate() -> bool:
	return won and menu.visible and not menu.help and menu.mode in ["oath","passage","victory"]


func can_collect() -> bool:
	return practice_id==0 and player_hp>0 and not in_combat and not codex.visible and hall.current==0 and chapter_delay<=0 and active_cast_slot<0 and (at_gate() or (not menu.visible and not won))


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: Key = event.physical_keycode
	if key==KEY_B:
		sound.music_muted = not sound.music_muted
		field.tell("배경음악 꺼짐" if sound.music_muted else "배경음악 켜짐",1.0)
		return
	if key==KEY_M:
		sound.set_muted(not sound.muted)
		field.tell("음소거" if sound.muted else "소리 켜짐",1.0)
		return
	if collection.visible:
		collection.handle(key)
		return
	if key==KEY_K and can_collect() and not at_gate():
		collection.open_storage("shop" if shop.visible else "street")
		return
	if key==KEY_V and can_collect():
		collection.open_rewards()
		return
	if menu.visible:
		menu.handle(key)
		return
	if shop.visible:
		shop.handle_key(key)
		return
	if codex.visible:
		if key in [KEY_C,KEY_ESCAPE]:
			codex.hide()
		else:
			codex.handle_key(key)
		return
	if key==KEY_T and practice_id==0 and player_hp>0 and not won:
		mentor.toggle()
		return
	if key in [KEY_K,KEY_V]:
		field.tell("전투 후 덱과 보상을 열 수 있어요" if in_combat else ("건물을 나가면 덱을 열 수 있어요" if hall.inside else "잠시 후 다시 눌러 주세요"),1.4)
		return
	if key==KEY_I and hall.current==0 and practice_id==0 and not in_combat and player_hp>0 and not won and chapter_delay<=0 and active_cast_slot<0:
		menu.open("gear")
		return
	if key==KEY_G and practice_id==0 and not in_combat and player_hp>0 and not won and chapter_delay<=0:
		menu.open("guide")
		return
	if key==KEY_H and practice_id==0 and player_hp>0 and not won:
		if flasks>0 and player_hp<PLAYER_MAX_HP:
			flasks -= 1
			player_hp = mini(PLAYER_MAX_HP,player_hp+2)
			sound.cue("heal")
			field.tell("뱃사공의 약병 · 체력 회복",1.2)
		else:
			field.tell("남은 약병이 없다" if flasks==0 else "체력이 가득하다",1.2)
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
			if in_combat and player_hp>0:
				fight.dodge()
			else:
				_request_cast(selected_slot)
		KEY_J:
			fight.basic()
		KEY_TAB:
			if in_combat:
				fight.cycle()
			else:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
		KEY_ESCAPE,KEY_P:
			if live:
				menu.open("pause")
			else:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
		KEY_F:
			if not in_combat and active_cast_slot<0 and chapter_delay<=0:
				if hall.inside:
					hall.interact(self)
					return
				if practice_id==0 and (not in_trial or cleared()) and hall.near(self,hall.entry):
					hall.enter(self)
					return
			var nearby := shop.nearby()
			if nearby>=0 and chapter_delay<=0 and active_cast_slot<0:
				shop.open_at(nearby)
			elif not in_combat:
				field.interact()
		KEY_R:
			if practice_parent != null:
				_return_from_practice()
			elif player_hp<=0:
				_restore_checkpoint()
			elif live:
				menu.previous = "pause"
				menu.open("confirm")


func _tick_timers(delta: float) -> void:
	for slot in cooldowns.size():
		cooldowns[slot] = maxf(0.0, cooldowns[slot] - delta)
	gust_time = maxf(0.0, gust_time - delta)
	shield_time = maxf(0.0, shield_time - delta)
	haste_time = maxf(0.0, haste_time - delta)
	hidden_time = maxf(0.0, hidden_time - delta)
	reveal_time = maxf(0.0, reveal_time - delta)
	strike_time = maxf(0.0,strike_time-delta)
	links.tick(delta)
	mentor.recap = maxf(0,mentor.recap-delta)
	field.tick(delta)
	light_time = maxf(0.0, light_time - delta)
	light_rise = move_toward(light_rise, 1.0 if light_time > 0.0 else 0.0, delta * 5.8)
	fire_effect = maxf(0.0, fire_effect - delta)


func _physics_process(delta: float) -> void:
	if won or player_hp <= 0 or collection.visible or codex.visible or shop.visible or menu.visible:
		return
	if practice_id==0:
		play_time += delta
		if not in_combat:
			loot.receipt_time = maxf(0.0,loot.receipt_time-delta)
		if in_combat:
			battle_time += delta
	previous_player = player
	for m in fight.members:
		m.prev = m.pos
	_tick_timers(delta)
	if player_hp>0:
		_update_projectile(delta)
		_move_player(delta)
		if practice_id==0 and not hall.inside:
			loot.feats.tick(self)
		fight.tick(delta)
		if Input.is_physical_key_pressed(KEY_J) or (Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)):
			fight.basic()
	if chapter_delay>0.0 and player_hp>0:
		chapter_delay = maxf(0.0,chapter_delay-delta)
		if chapter_delay<=0.0:
			_next_watch()
			if menu.visible:
				return
	if left_gate and player.distance_to(EXIT)>=0.65:
		left_gate = false
	if player_hp>0 and practice_id==0 and not left_gate and cleared() and player.distance_to(EXIT)<0.55:
		won = true
		sound.cue("victory")
	if won or player_hp <= 0:
		if live:
			menu.open(gate_page() if won else "death")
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
	if live or practice_id>0:
		var paused: bool = collection.visible or codex.visible or (menu.visible and menu.mode!="title")
		sound.score(delta,in_combat and player_hp>0,shop.visible,paused)
		sound.chant.stream_paused = paused or shop.visible
	if collection.visible or codex.visible or shop.visible or menu.visible:
		return
	var interp := clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0)
	render_fraction = interp / Engine.physics_ticks_per_second
	render_player = previous_player.lerp(player, interp)
	fight.project(interp)
	render_enemy = fight.current.render_pos
	var response := 1.0 - exp(-25.0 * delta)
	render_angle = lerp_angle(render_angle, angle, response)
	render_pitch = lerpf(render_pitch, pitch, response)
	render_fov = lerpf(render_fov, fov, response)
	var grounded_bob := sin(step_phase) * 0.15 * velocity.length()
	render_bob = lerpf(render_bob, grounded_bob, 1.0 - exp(-10.0 * delta))
	_update_screen()


func _move_player(delta: float) -> void:
	if fight.dash_time>0:
		fight.step_dash(delta)
		fov = lerpf(fov,88.0,delta*12)
		return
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
	if player!=last and not practice_id:
		loot.lessons |= mentor.WALK
	foot_distance += player.distance_to(last)
	if foot_distance>0.52:
		foot_distance = 0.0
		if not field.active("silence"):
			sound.step(landscape.is_wood(Vector2i(player.floor())))
	fov = lerpf(fov, 84.0 if sprint else 78.0, 1.0 - exp(-11.0 * delta))
	step_phase += velocity.length() * 8.0 * delta


func cleared() -> bool:
	return not hall.inside and practice_id==0 and fight.wave==encounters.size()-1 and fight.alive()==0


func _step_enemy(direction: Vector2, speed: float, delta: float) -> void:
	fight._advance(fight.current,direction,speed,delta)


func _request_cast(slot: int) -> void:
	if active_cast_slot >= 0 or player_hp <= 0 or won or collection.visible or codex.visible or shop.visible or menu.visible:
		return
	var card := loadout.card_at(slot)
	if card == null:
		field.tell("%d번은 빈칸이에요   ·   K 덱 편집" % (slot+1),1.2)
		return
	selected_slot = slot
	if cooldowns[slot] > 0.0:
		field.tell("%s   ·   %.1f초 뒤 사용 가능" % [card.title,cooldowns[slot]],0.7)
		return
	if card.explore.size()==1 and not in_combat:
		field.tell("전투 중에만 사용할 수 있다")
		return
	cooldowns[slot] = card.cooldown-(1.0 if in_combat and 9 in gifts else 0.0)
	active_cast_slot = slot
	cast_card = card
	card_arm.combat_cast = in_combat
	sound.cue("cast")
	cast_age = 0.0


func _release_card() -> void:
	if in_combat:
		fight.pick()
		if not fight.aimable():
			cooldowns[active_cast_slot] = 0.0
			field.tell("적을 바라보세요 · Tab 대상 전환",1.1)
			return
	var targeting := in_combat and enemy_hp>0
	if not targeting:
		if cast_card.explore.size()==1:
			cooldowns[active_cast_slot] = 0.0
			return
		if not practice_id:
			loot.lessons |= mentor.EXPLORE
		field.tell(cast_card.explore[0],1.8)
		if hall.inside:
			hall.attune(self)
		field.run(cast_card.explore,cast_card.rank,false)
		return
	if not practice_id:
		loot.lessons |= mentor.ATTACK
	fight.shot_index = fight.target
	shot_card = cast_card
	shot_tint = cast_card.tint
	shot_damage = cast_card.power + field.shot_bonus() + weapon_level + fight.bonus()
	shot_damage += links.cast(self,cast_card)
	if active_cast_slot==fight.blessed_slot:
		shot_damage += 4
		sound.cue("bell")
	if 4 in gifts and enemy_hp*2<=fight.current.max_hp:
		shot_damage += 3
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
	var plan := shot_card.battle
	sound.spell(plan)
	field.run(plan,shot_card.rank,true)
	_damage_enemy(shot_damage)
	# Secondary hits use the impact point, never apply self buffs twice.
	var spread := 0.0
	if plan.has("storm") or plan.has("shock"):
		spread = 1.8
	elif fiery_shot or plan.has("burst") or plan.has("triple") or plan.has("gust"):
		spread = 1.08
	elif plan.has("freeze") or plan.has("stasis"):
		spread = 0.96
	if spread>0:
		for i in fight.members.size():
			var m := fight.members[i]
			if i==fight.shot_index or m.hp<=0 or m.pos.distance_to(at)>spread or not _has_path(at,m.pos):
				continue
			if plan.has("freeze") or plan.has("stasis"):
				m.stun = maxf(m.stun,1.35)
			var empowered := 8 in gifts and (fiery_shot or plan.has("storm") or plan.has("shock"))
			_damage_enemy(maxi(1,floori(shot_damage*(0.9 if empowered else 0.5))),i)


func _damage_enemy(amount: int, index := -1) -> void:
	var m: Dictionary = fight.current if index<0 else fight.members[index]
	if m.hp<=0:
		return
	if fight.rule=="banner" and m!=fight.members[0] and fight.members[0].hp>0:
		amount = maxi(1,amount-1)
	if m.mirror:
		amount = 1
	m.damage = mini(amount,m.hp)
	m.flash = 0.16
	m.hp -= m.damage
	if m.kind==2:
		fight.interrupt_ritual(m.damage)
	fight.arts.on_damage(m)
	if not in_trial and not hall.inside and practice_id==0 and fight.arts.phase==2:
		loot.phase_two = true
	sound.strike(m.kind,m.damage,m.hp<=0)
	if m.hp>0:
		return
	m.windup = 0.0
	if practice_id==0 and not m.undead:
		fight.kills += 1
		loot.defeat(m)
		if 7 in gifts and fight.kills%3==0:
			player_hp = mini(PLAYER_MAX_HP,player_hp+1)
		var bounty := 2 if m.kind in [0,1,2,5] else 1
		if chapter==0 and fight.wave==0 and not hall.inside:
			bounty += 1
		if field.active("magnet") or field.active("sweep"):
			bounty += 3 if field.active("sweep") else 1
			field.timers.erase("magnet")
			field.timers.erase("sweep")
		field.coins += bounty
		fight.earned += bounty
		field.tell("%s 처치 · 동전 +%d" % [m.name,bounty],1.1)
	if fight.alive()>0:
		if fight.rule=="briar":
			fight.danger(m.pos,0.68,1.2)
		return
	if not hall.inside and chapter>0 and encounters[fight.wave][5]:
		rescued += 1
		player_hp = PLAYER_MAX_HP
		loot.rescue(encounters[fight.wave][3])
	in_combat = false
	fight.orbs.clear()
	fight.hazards.clear()
	fight.alert = 0.0
	sound.cue("bell")
	if hall.inside:
		hall.defeated(self)
		return
	if practice_id>0:
		chapter_delay = 2.0
		return
	if cleared():
		if in_trial:
			seals += 1
			loot.feats.trial_win(self)
			flasks = 3
			field.tell("새벽의 인장 획득 · 약병을 모두 채웠다",4.0)
		else:
			ore += 1
			loot.boss_win()
		_save_checkpoint()
		return
	if chapter==0 and fight.wave in [0,2,4]:
		loot.offer()
	chapter_delay = 1.45
	if chapter>0:
		if encounters[fight.wave+1][3]==encounters[fight.wave][3] and not encounters[fight.wave+1][5]:
			field.tell("증원이 온다 · 재정비하세요",1.45)


func _update_projectile(delta: float) -> void:
	if shot_duration<=0.0:
		return
	var victim := fight.members[fight.shot_index]
	if victim.hp>0 and _has_path(shot_origin,victim.pos):
		shot_target = shot_target.lerp(victim.pos,minf(delta*12,1.0))
	shot_age += delta
	if shot_age<shot_duration:
		return
	shot_duration = 0.0
	if victim.hp>0 and victim.pos.distance_to(shot_target)<0.44 and _has_path(shot_origin,victim.pos):
		fight.actor = fight.shot_index
		_hit_enemy(shot_target)
		fight.actor = -1


func _slide(at: Vector2, motion: Vector2, radius: float) -> Vector2:
	var across := at + Vector2(motion.x, 0)
	if not _blocked(across, radius):
		at = across
	var onward := at + Vector2(0, motion.y)
	if not _blocked(onward, radius):
		at = onward
	return at


func _blocked(at: Vector2, radius: float) -> bool:
	if hall.inside and hall.obstructed(self,at,radius):
		return true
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
	if strike_time>0.0:
		var t := 1.0-strike_time/0.135
		for j in 8:
			var phase := clampf(t*1.7+0.1-j*0.067,0.0,1.0)
			props.append({"position":strike_from.lerp(strike_to,phase),
				"image":SPARK, "tint":Color("#a4d6ff").lerp(Color.WHITE,1.0-j*0.11),
				"height":0.065-j*0.005,"elevation":lerpf(0.395,0.35,phase),
				"opacity":(1.0-t)*(1.0-j*0.10)})
	if fire_effect > 0.0:
		_draw_fire_impact(props)
	return props


func _draw_fire_trail(props: Array[Dictionary]) -> void:
	var t := clampf((shot_age + render_fraction) / shot_duration, 0.0, 1.0)
	if not fiery_shot:
		FX.trail(self,props,t)
		return
	for step in 6:
		var path := t - step * 0.115
		if path < 0.0:
			continue
		var lift := lerpf(0.37, 0.27, path) + sin(path * PI) * 0.075
		var point := shot_origin.lerp(shot_target,path)
		props.append({"position": point,
			"image": FIREBALL if step == 0 else SPARK, "emissive": true, "tint": shot_tint,
			"height": 0.123 if step == 0 else 0.057 - step * 0.008, "elevation": lift,
			"opacity": 1.0 - float(step) * 0.13})


func _draw_fire_impact(props: Array[Dictionary]) -> void:
	var t := clampf(1.0 - (fire_effect - render_fraction) / IMPACT_TIME, 0.0, 1.0)
	if not fiery_shot:
		FX.impact(self,props,t)
		return
	props.append({"position": fire_impact, "image": IMPACT, "emissive": true, "tint": shot_tint,
		"height": lerpf(0.22, 0.48, 1.0 - pow(1.0 - t, 3.0)), "elevation": 0.15,
		"opacity": pow(1.0 - t, 1.6)})
	var count := 9+shot_card.rank+shot_card.catalog_id%3
	for index in count:
		var direction := Vector2.from_angle(index * TAU / count + shot_card.catalog_id*0.22)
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
			elif x==18 and y==20:
				style = 7
			elif x==35 and y==24:
				style = 5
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
	landscape.configure(chapter)
	map.resize(MAP_SIZE.x * MAP_SIZE.y)
	_block(0, 0, MAP_SIZE.x, 1, 6)
	_block(0, MAP_SIZE.y - 1, MAP_SIZE.x, 1, 6)
	_block(0, 1, 1, MAP_SIZE.y - 2, 4)
	_block(MAP_SIZE.x - 1, 1, 1, MAP_SIZE.y - 2, 4)
	if chapter>0:
		OuterMaps.build(self,chapter)
		return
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
	receipt = _label(layer,Vector2(12,194),Color("#f7d497"))
	for slot in 5:
		card_labels.append(_label(layer, Vector2(12, 244 if slot==0 else 228)))
	controls = _label(layer, Vector2.ZERO, Color("#c6c7c6"))
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	controls.text = "WASD 이동   1~5 카드   F 조사   T 안내"
	controls.text += "\nK 덱  G 길  I 장비  C 도감  V 보상"
	controls.position = Vector2(468.0 - controls.get_combined_minimum_size().x, 10)
	card_arm = CardArm.new()
	card_arm.loadout = loadout
	card_arm.mouse_filter = Control.MOUSE_FILTER_PASS
	card_arm.slot_pressed.connect(_request_cast)
	layer.add_child(card_arm)
	card_arm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	crosshair.position = Vector2(239, 127)
	crosshair.size = Vector2(2, 2)
	crosshair.color = Color("#f2e1b5")
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(crosshair)
	layer.add_child(battle_hud)
	battle_hud.setup(self,HUD_FONT)
	layer.add_child(mentor)
	mentor.setup(self,HUD_FONT)
	layer.add_child(shop)
	shop.visibility_changed.connect(_shop_changed)
	layer.add_child(codex)
	codex.setup(library,HUD_FONT,loot)
	codex.practice.connect(_practice)
	var cover := CanvasLayer.new()
	cover.layer = 4
	cover.transform = layer.transform
	add_child(cover)
	cover.add_child(menu)
	menu.setup(self,HUD_FONT)
	cover.add_child(collection)
	collection.setup(self,HUD_FONT)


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
	if hall.inside:
		return hall.TITLES[chapter]
	if chapter>0:
		return Campaign.DISTRICTS[chapter]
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
		path_hint = line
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


func nearest_stop(which: int) -> Vector2:
	if which==4:
		return shop.target_chest()
	if which==3:
		return hall.entry
	var options := []
	if which==1:
		for item in field.items:
			if item.kind=="bell" and item.active:
				options.append(item.pos)
	else:
		options = shop.locations
	var shortest := 9999
	var result := Vector2.INF
	for at: Vector2 in options:
		var steps := field.directions(at).size()
		if steps<shortest:
			result = at
			shortest = steps
	return result


func track(which: int) -> void:
	tracking = which
	route_start = Vector2i(-1,-1)
	if which>0:
		destination = nearest_stop(which)
		if not destination.is_finite():
			tracking = 0


func _update_hud() -> void:
	var title := "체력 %d / %d   ·   동전 %d" % [player_hp, PLAYER_MAX_HP,field.coins]
	if flasks>0:
		title += "   ·   H 약병 %d" % flasks
	var practice := practice_id>0
	var plain := not in_combat or won or player_hp<=0
	status.visible = plain
	objective.visible = plain
	guide.visible = plain
	crosshair.visible = plain and player_hp>0 and not won
	guide.text = ""
	controls.visible = not won and player_hp>0 and not in_combat
	receipt.text = ""
	if controls.visible and not practice:
		if loot.receipt_time>0:
			receipt.text = loot.receipt
		elif not loot.drafts.is_empty() and chapter_delay<=0 and not mentor.lesson():
			receipt.text = "K   새 카드 3장 중 한 장 선택   ·   남은 선택 %d회" % loot.drafts.size()
		elif loot.awaiting_choice() or not loot.options(4).is_empty():
			receipt.text = "V   받을 수 있는 카드가 있다"
	if won or player_hp <= 0:
		status.text = Campaign.DISTRICTS[chapter]+" 통과" if won else "쓰러졌다"
		objective.text = "" if won else "R  마지막 구간에서 다시 시작"
		if practice:
			objective.text = "R  본편으로 돌아가기"
		notice.text = ""
		for label in card_labels:
			label.text = ""
		return
	status.text = title + "   ·   " + _area()
	if practice:
		objective.text = "연습 중   ·   R 본편 복귀   ·   C 카드 변경"
	elif hall.inside:
		objective.text = hall.objective(self)
	elif tracking!=0 and not in_combat:
		var label := "뱃사공의 종 %d / 3" % field.bells if tracking==1 else "상점"
		if tracking==3:
			label = hall.TITLES[chapter]
		elif tracking==4:
			label = "보물함"
		objective.text = label+"   ·   "+_turn_to(destination)+"    G 복귀"
	elif cleared():
		objective.text = Campaign.GATES[chapter]+"   ·   " + _turn_to(EXIT)
	elif fight.alive()==0:
		objective.text = fight.title+"  ·  격퇴"
	elif not in_combat:
		var sector := "%d / %d" % [fight.wave+1,encounters.size()]
		if in_trial:
			sector = Campaign.TRIALS[chapter]
		elif chapter>0:
			sector = "%d장   %d / 12" % [chapter+1,encounters[fight.wave][3]]
		objective.text = sector+"   "+fight.title+"   ·   "+_turn_to(enemy)
	if HUD_FONT.get_string_size(objective.text,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x>305.0:
		objective.text = objective.text.replace("다음 모퉁이  ","")
	if HUD_FONT.get_string_size(objective.text,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x>305.0:
		objective.text = objective.text.replace("  "," ").replace("구출전 · ","구출 ")
	if field.active("ping"):
		guide.text = field.compass + "  ·  " + _bearing(field.current_target)
	elif field.active("scan") and enemy_hp>0:
		guide.text = "공격까지 %.1f초" % enemy_windup if enemy_windup>0 else "순찰 추적  ·  " + _bearing(enemy)
	elif hall.inside:
		var bits: int = vaults[chapter]
		guide.text = "금고 개방 완료" if bits==7 else "봉인   %d / 2" % ((bits&1)+((bits>>1)&1))
	elif not in_combat:
		var face := trace(player,Vector2.UP.rotated(angle))
		if face.x<1.5:
			var cell := Vector2i((player+Vector2.UP.rotated(angle)*(face.x+0.01)).floor())
			guide.text = street.buildings.trade_at(cell)
		elif stage==0 and player.distance_to(START)<0.65 and loadout.card_at(1)==null:
			guide.text = "왼쪽 상점  ·  오른쪽 무료 보물함"
	notice.text = field.prompt if not in_combat else ""
	var near := shop.nearby()
	var prompt: String = hall.prompt(self) if hall.inside and not in_combat else ""
	if not prompt.is_empty() and (not field.active("message") or ("수호대" in prompt and not "공명" in field.message)):
		notice.text = prompt
	elif not hall.inside and practice_id==0 and not in_combat and (not in_trial or cleared()) and chapter_delay<=0 and hall.near(self,hall.entry):
		notice.text = "F   "+hall.TITLES[chapter]+" 들어가기   ·   "+("탐색 완료" if vaults[chapter]==7 else "별철 +2")
	elif near>=0 and chapter_delay<=0:
		notice.text = "F   " + shop.TITLES[near] + " 들어가기"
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
	mentor.queue_redraw()
	card_arm.display(selected_slot, active_cast_slot, cast_age + render_fraction if active_cast_slot >= 0 else 0.0)


func _start_new() -> void:
	if hall.inside:
		hall.leave(self,false)
	_build_district(0)
	play_time = 0.0
	battle_time = 0.0
	checkpoint = fresh.duplicate(true)
	checkpoint.slots[0] = library.draw_common()
	loot.start(self,checkpoint.slots[0].catalog_id)
	checkpoint.loot = loot.snapshot()
	field.explored = checkpoint.explored.duplicate()
	field._chart_count = -1
	_restore_checkpoint()
	shop.setup(self,HUD_FONT)
	_save_checkpoint()


func _save_checkpoint() -> void:
	if hall.inside:
		hall.checkpoint(self)
		return
	var slots := []
	for i in 5:
		slots.append(loadout.card_at(i))
	var roster := []
	var undead := []
	for m in fight.members:
		roster.append(m.hp)
		undead.append(m.undead)
	checkpoint = {"loot":loot.snapshot(),"gear":gear.duplicate(),"ore":ore,"vaults":vaults.duplicate(),
		"chapter":chapter,"gifts":gifts.duplicate(),"rescued":rescued,"bells_rung":bells_rung,
		"flasks":flasks,"trial":in_trial,"seals":seals,"play_time":play_time,"battle_time":battle_time,"roster":roster,"undead":undead,"ritual":fight.ritual_used,"player_hp":player_hp,"explored":field.explored.duplicate(),
		"wave":fight.wave,"kills":fight.kills,"perfects":fight.perfects,"earned":fight.earned,
		"shop":shop.snapshot(),"weapon":weapon_level, "player":player, "angle":angle, "slots":slots,
		"selected":selected_slot, "items":field.items.duplicate(true), "coins":field.coins, "saved":field.saved,
		"bells":field.bells,"blessing":field.bells==3 and field.active("rescue")}
	if live and not Record.write(checkpoint):
		field.tell("이 기기에 저장할 수 없어 이번 실행 중에만 기록됩니다.",4.0)


func _shop_changed() -> void:
	if not shop.visible and practice_id==0 and not won and player_hp>0 and chapter_delay<=0:
		if tracking==2:
			track(0)
		_save_checkpoint()
		card_arm.queue_redraw()


func _reset_watch(index: int) -> void:
	fight.begin(self,index)
	render_enemy = enemy
	strike_time = 0.0
	shot_duration = 0.0
	field.delayed.clear()
	field.sites.patrol = [enemy]
	for key: String in field.timers.keys():
		if key.begins_with("@"):
			field.timers.erase(key)


func _next_watch() -> void:
	if chapter>0:
		if encounters[fight.wave+1][5]:
			menu.open("rescue")
			return
		_advance_site(fight.wave+1)
		return
	_reset_watch(fight.wave+1 if practice_id==0 else 0)
	player_hp = PLAYER_MAX_HP if fight.wave in [0,1,3,5] else mini(PLAYER_MAX_HP,player_hp+1)
	if practice_id==0:
		_save_checkpoint()
		field.tell("구간 기록 · 다음 전투   "+fight.title,2.0)


func rescue_choice(choice: int) -> bool:
	if menu.mode!="rescue" or not encounters[fight.wave+1][5]:
		return false
	if choice==1:
		if field.coins<Campaign.SUPPLIES:
			sound.cue("trap")
			return false
		field.coins -= Campaign.SUPPLIES
		rescued += 1
		sound.cue("coin")
	elif choice==2:
		player_hp = PLAYER_MAX_HP
	_advance_site(fight.wave+(1 if choice==0 else 2))
	return true


func gate_page() -> String:
	if chapter>0 and not in_trial and field.bells==3:
		return "oath"
	return "victory" if chapter==Campaign.DISTRICTS.size()-1 else "passage"


func accept_trial() -> void:
	if not won or gate_page()!="oath":
		return
	won = false
	in_trial = true
	var index := encounters.size()
	encounters.append_array(Campaign.trials(chapter))
	track(0)
	cooldowns.fill(0)
	player_hp = PLAYER_MAX_HP
	_advance_site(index)
	field.tell("종의 시련 · 공명하는 카드는 피해 +4",4.5)


func leave_trial() -> void:
	# Leave only on a deliberate opt-out. The district boss stays defeated.
	_restore_checkpoint()
	encounters = Campaign.book(chapter)
	in_trial = false
	_reset_watch(encounters.size()-1)
	for m in fight.members:
		m.hp = 0
	player = EXIT
	previous_player = player
	won = true
	_save_checkpoint()


func _advance_site(index: int) -> void:
	var new_site: bool = encounters[index][3]!=encounters[fight.wave][3]
	_reset_watch(index)
	var recovery := (2 if new_site else 1)+(1 if 3 in gifts else 0)
	player_hp = mini(PLAYER_MAX_HP,player_hp+recovery)
	if encounters[index][3]==12:
		player_hp = PLAYER_MAX_HP
	if not new_site:
		fight.next_swing = 1.0
		shield_time = maxf(shield_time,0.8)
	else:
		field.tell("구간 기록  ·  "+fight.title,2.2)
	_save_checkpoint()


func _restore_checkpoint(retry := true) -> void:
	if hall.inside:
		hall.leave(self,false)
	gear = checkpoint.gear.duplicate()
	ore = checkpoint.ore
	vaults = checkpoint.vaults.duplicate()
	_build_district(checkpoint.chapter)
	seals = checkpoint.seals
	if checkpoint.trial and not in_trial:
		encounters.append_array(Campaign.trials(chapter))
	in_trial = checkpoint.trial
	gifts = checkpoint.gifts.duplicate()
	rescued = checkpoint.rescued
	flasks = checkpoint.flasks
	tracking = 0
	path_hint.clear()
	bells_rung = checkpoint.bells_rung
	if not retry:
		field.explored = checkpoint.explored.duplicate()
		play_time = checkpoint.play_time
		battle_time = checkpoint.battle_time
	won = false
	left_gate = false
	loot.restore(checkpoint.loot)
	chapter_delay = 0.0
	weapon_level = checkpoint.weapon
	shop.restore(checkpoint.shop)
	fight.kills = checkpoint.kills
	fight.perfects = checkpoint.perfects
	fight.earned = checkpoint.earned
	player = checkpoint.player
	# A newly cut channel may occupy a pre-expansion save position.
	if _blocked(player,0.10):
		player = START
		player = field._safe(checkpoint.player)
		if _blocked(player,0.11):
			player = START
	previous_player = player
	angle = checkpoint.angle
	pitch = 0.0
	velocity = Vector2.ZERO
	player_hp = PLAYER_MAX_HP if retry else checkpoint.player_hp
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
	field.saved = field._safe(checkpoint.saved)
	field.items = checkpoint.items.duplicate(true)
	for item in field.items:
		if _blocked(item.pos,0.105):
			item.pos = field._safe(item.pos)
	if shop.target_chest().is_finite():
		track(4)
	field.coins = checkpoint.coins
	field.bells = checkpoint.bells
	if checkpoint.blessing:
		field.enable("rescue",3600.0)
	field.prompt = ""
	_reset_watch(checkpoint.wave)
	fight.ritual_used = checkpoint.ritual
	for i in checkpoint.roster.size():
		if checkpoint.undead[i]:
			fight.awaken(fight.members[i])
		fight.members[i].hp = checkpoint.roster[i]
		fight.arts.on_damage(fight.members[i])
	fight.pick()
	field._chart_count = -1
	route_start = Vector2i(-1,-1)
	card_arm.queue_redraw()
	if not OS.has_feature("web"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# Practice has its own world. Keep the active run, map and cooldowns intact.
func _practice(id: int) -> void:
	codex.hide()
	var original: Node = self if practice_parent==null else practice_parent
	var trial: Node = load("res://pixel_city.tscn").instantiate()
	trial.practice_parent = original
	trial.practice_id = id
	trial.sound.muted = sound.muted
	trial.sound.music_muted = sound.music_muted
	sound.suspend()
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
	practice_parent.sound.music_muted = sound.music_muted
	practice_parent.sound.resume()
	practice_parent.visible = true
	practice_parent.status.get_parent().visible = true
	practice_parent.street.get_parent().render_target_update_mode = SubViewport.UPDATE_ALWAYS
	practice_parent.process_mode = Node.PROCESS_MODE_INHERIT
	get_viewport().set_input_as_handled()
	queue_free()
