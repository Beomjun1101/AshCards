extends "res://field_overlay.gd"

# The same spatial queries drive scouting cards, relics and enemy diversions.
const Ranks = preload("res://cards/card_ranks.gd")
const DIRECTIONS := [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]
const NAMES := {
	"pool":"물웅덩이", "ash":"잿불", "trap":"덫", "coin":"동전", "chest":"보물함",
	"shrine":"성소", "bridge":"나무다리", "lamp":"등불", "darklamp":"꺼진 등불", "barrel":"나무통",
	"gate":"철문", "inn":"여관", "shop":"시장", "tower":"종탑", "forge":"대장간", "arch":"주랑",
	"window":"창문", "wall":"외벽", "patrol":"순찰지", "unknown":"미답지", "fork":"갈림길",
	"deadend":"막힌 길", "start":"출발점", "exit":"출구", "enemy":"그림자", "lastenemy":"적의 잔상",
	"previous":"이전 위치", "me":"내 위치", "mark":"귀환점", "front":"정면", "rear":"뒤쪽", "left":"왼쪽", "right":"오른쪽"
}
const COLORS := {"pool":Color("#6498b5"),"ash":Color("#c06e4d"),"trap":Color("#d5726a"),
	"bell":Color("#dbbd6b"),"coin":Color("#dbb25b"),"chest":Color("#d1954a"),"shrine":Color("#7bcea8"),
	"spring":Color("#8ebfa1"),"snare":Color("#ad998a"),"lure":Color("#ae9bc6"),
	"ember":Color("#f6955d"),"scorch":Color("#ed7945"),"screen":Color("#514c60"),"barrier":Color("#948782"),
	"bridge":Color("#9b8265"),"mark":Color("#d19660"),"lamp":Color("#f0b66a")}
var elapsed := 0.0
var city: Node
var items: Array[Dictionary] = []
var zones: Array[Dictionary] = []
var sites := {}
var recovery_progress := 0.0
var timers := {}
var saved: Vector2
var history: Array[Vector2] = []
var tracks: Array[Vector2]:
	get: return city.fight.current.tracks
var sample_timer := 0.0
var explored := {}
var route := PackedVector2Array()
var map_point := Vector2.ZERO
var compass := ""
var message := ""
var prompt := ""
var coins := 0
var bells := 0
var pending := {}
var source_rank := 0
var delayed: Array[Dictionary] = []
var current_target := Vector2.ZERO
var target_key := ""
var sticky_beacon := Vector2.ZERO
var range_scale := 1.0


func setup(game: Node) -> void:
	city = game
	saved = city.START
	explored[Vector2i(city.player.floor())] = true
	for at in city.landscape.crossings():
		_site("bridge",at)
	_site("patrol", city.enemy)
	for prop in city.objects:
		var kind: String = prop.model
		if kind == "lamp" and not prop.dim:
			kind = "darklamp"
		_site(kind, prop.position)
	for y in range(1, city.MAP_SIZE.y-1):
		for x in range(1, city.MAP_SIZE.x-1):
			var cell := Vector2i(x,y)
			if city._cell(cell) != 0 or city.landscape.is_water(cell):
				continue
			var middle := Vector2(cell) + Vector2(0.5,0.5)
			var doors := 0
			for d in DIRECTIONS:
				var style: int = city._cell(cell+d)
				if style == 0:
					if not city.landscape.is_water(cell+d):
						doors += 1
					continue
				var p := middle + Vector2(d)*0.22
				_site("wall",p)
				if style != 9:
					_site("window",p)
				var category: String = {2:"inn",3:"forge",7:"shop",9:"gate",10:"tower",11:"arch"}.get(style,"")
				if category != "":
					_site(category,p)
			if doors >= 3 and (x+y)%3 == 0:
				_site("fork",middle)
			if doors <= 2:
				_site("deadend",middle)
			_site("unknown",middle)
	if city.chapter>0:
		city.OuterMaps.populate(self,city.chapter)
		return
	for p in [Vector2(11.45,24.15),Vector2(9.1,22.43),Vector2(13.16,21.67),
			Vector2(10.48,16.88),Vector2(12.9,13.2),Vector2(9.1,12.6),Vector2(15.2,17.5),
			Vector2(11,26.7),Vector2(5.4,22.6),Vector2(18.1,18.7),Vector2(6.8,13.7)]:
		_item("coin",p)
	_item("chest",Vector2(11.52,23.35),1)
	_item("chest",Vector2(11.58,26.55),2)
	_item("chest",Vector2(7.38,22.46),3)
	_item("chest",Vector2(22.8,8.39),4)
	_item("shrine",Vector2(10.56,25.9))
	_item("shrine",Vector2(12.79,17.59))
	_item("shrine",Vector2(7.54,12.73))
	# Three old ferrymen's bells, one by each crossing.
	for p in [Vector2(24.44,9.7),Vector2(21.54,22.86),Vector2(24.38,34.26)]:
		_item("bell",p)
	# Distinct risk and reward on the covered bridge, quay and south detour.
	_item("chest",Vector2(33.2,34.61),4)
	_item("chest",Vector2(20.73,17.38),2)
	_item("chest",Vector2(39.58,21.4),3)
	_item("chest",Vector2(46.57,10.27),2)
	_item("chest",Vector2(9.74,37.51),3)
	_item("chest",Vector2(31.73,28.73),2)
	_item("chest",Vector2(4.46,8.54),1)
	for p in [Vector2(17.15,21.24),Vector2(42.65,15.38),Vector2(32.75,9.59),Vector2(16.74,34.8),Vector2(30.4,22.7)]:
		_item("shrine",p)
	for p in [Vector2(19.67,22.47),Vector2(10.29,32.5),Vector2(14.35,35.16),Vector2(21.56,34.53),
			Vector2(26.59,35.3),Vector2(38.05,34.55),Vector2(39.4,33.33),Vector2(46.55,29.34),
			Vector2(30.5,21.44),Vector2(35.47,22.63),Vector2(42.46,19.7),Vector2(41.47,11.68),
			Vector2(21.1,9.5),Vector2(24.62,8.54),Vector2(33.36,8.95),Vector2(37.27,9.47),
			Vector2(11.48,8.57),Vector2(11.48,6.5),Vector2(8.45,6.22),Vector2(5.53,9.6)]:
		_item("coin",p)
	for p in [Vector2(10.59,21.58),Vector2(11.74,18.52),Vector2(14.0,13.38),Vector2(8.2,22.47),Vector2(30.62,30.5),Vector2(36.57,21.61)]:
		_item("pool",p)
		_item("bridge",p+Vector2(0.12,0.39))
	for p in [Vector2(11.83,22.89),Vector2(9.12,18.44),Vector2(11.35,14.6),Vector2(12.46,10.38),Vector2(41.56,17.3),Vector2(43.78,11.68),Vector2(41.6,7.37),Vector2(32.74,35.38)]:
		_item("ash",p)
	for p in [Vector2(11.56,20.9),Vector2(12.33,15.5),Vector2(10.78,11.14),Vector2(15.43,21.57),Vector2(23.7,8.6),Vector2(41.64,18.67),Vector2(32.45,34.35),Vector2(38.4,22.5)]:
		_item("trap",p)


func _site(kind: String, at: Vector2) -> void:
	if not sites.has(kind):
		sites[kind] = []
	sites[kind].append(at)


func _item(kind: String, at: Vector2, rank := 0) -> void:
	if city._blocked(at,0.116):
		at = _safe(at)
	items.append({"kind":kind, "pos":at, "rank":rank, "active":true})


func _safe(at: Vector2) -> Vector2:
	if not city._blocked(at,0.116):
		return at
	for distance in [0.19,0.38,0.6,0.9,1.4,2.0]:
		for j in 12:
			var point: Vector2 = at + Vector2.from_angle(j*PI/6.0)*distance
			if not city._blocked(point,0.116):
				return point
	return city.player


func _nearest(kind: String) -> Dictionary:
	var best := {}
	var dist := INF
	for item in items:
		if item.active and item.kind == kind:
			var d: float = city.player.distance_squared_to(item.pos)
			if d < dist:
				dist = d
				best = item
	return best


func _direction(key: String) -> Vector2:
	var angle: float = {"rear":PI,"left":-PI/2,"right":PI/2}.get(key,0.0)
	return Vector2.UP.rotated(city.angle+angle)


func _travel(at: Vector2, motion: Vector2, radius := 0.11) -> Vector2:
	var n := maxi(1, ceili(motion.length()/0.065))
	for j in n:
		at = city._slide(at,motion/n,radius)
	return at


func target(key: String) -> Vector2:
	match key:
		"me": return city.player
		"start": return city.START
		"exit": return city.EXIT
		"enemy": return city.enemy
		"previous": return history.front() if not history.is_empty() else city.START
		"lastenemy": return tracks.front() if not tracks.is_empty() else sites.patrol[0]
		"mark": return saved
		"front","rear","left","right": return _travel(city.player,_direction(key)*1.25)
		"wall":
			var ray := _direction("front")
			return _safe(city.player+ray*maxf(0.0,city.trace(city.player,ray).x-0.19))
	if sites.has(key):
		var nearest: Vector2 = city.player
		var dist := INF
		for pos: Vector2 in sites[key]:
			if key == "unknown" and explored.has(Vector2i(pos.floor())):
				continue
			var d: float = city.player.distance_squared_to(pos)
			if d < dist:
				dist = d
				nearest = pos
		return nearest
	var item := _nearest(key)
	return item.get("pos",city.player)


func _path(destination: Vector2) -> void:
	route = directions(destination)
	enable("path",10.0)


func crossable(a: Vector2,b: Vector2) -> bool:
	if city.chapter==0 and (maxf(a.x,b.x)<22 or minf(a.x,b.x)>31):
		return true
	var steps := maxi(1,ceili(a.distance_to(b)*4))
	for i in range(1,steps):
		if city.landscape.is_water(Vector2i(a.lerp(b,float(i)/steps).floor())):
			return false
	return true


func directions(destination: Vector2,origin := Vector2.ZERO) -> PackedVector2Array:
	var line := PackedVector2Array()
	# Route around solid lots, not through buildings.
	var start := Vector2i(city.player.floor() if origin==Vector2.ZERO else origin.floor())
	var goal := Vector2i(destination.floor())
	var queue := [start]
	var parent := {start:start}
	var index := 0
	while index < queue.size() and not parent.has(goal):
		var cell: Vector2i = queue[index]
		index += 1
		for d in DIRECTIONS:
			var next: Vector2i = cell + d
			if parent.has(next) or city.landscape.is_water(next) or (city._cell(next) and next != goal):
				continue
			parent[next] = cell
			queue.append(next)
	line.append(destination)
	if parent.has(goal):
		while goal != start:
			goal = parent[goal]
			line.append(Vector2(goal) + Vector2(0.5,0.5))
	line.reverse()
	return line


func _timer_key(key: String) -> String:
	if key in ["root","brand","wet","disarmed","blocked","blind","scorch_tick"]:
		var index: int = city.fight.actor if city.fight.actor>=0 else city.fight.target
		return "@%d/%s" % [index,key]
	return key


func active(key: String) -> bool:
	return timers.get(_timer_key(key),0.0)>0.0


func enable(key: String, seconds: float) -> void:
	key = _timer_key(key)
	timers[key] = maxf(timers.get(key,0.0),seconds)


func tell(text: String, duration := 2.5) -> void:
	message = text
	timers["message"] = duration


func give(card: Resource) -> bool:
	for i in 5:
		if city.loadout.card_at(i) == null and city.loadout.equip(i,card):
			city.selected_slot = i
			city.card_arm.queue_redraw()
			tell("%d번  %s · %s" % [i+1,Ranks.INFO[card.rank].label,card.title],4.0)
			return true
	tell("빈 슬롯이나 등급 한도가 부족하다")
	return false


func _chest(item: Dictionary, free := false) -> void:
	var cost: int = 0 if free else item.rank-1
	if coins < cost:
		tell("동전 %d개가 더 필요하다" % (cost-coins))
		return
	if not item.has("reward"):
		item.reward = city.library.draw_rank(item.rank)
	var reward = item.reward
	if give(reward):
		city.sound.cue("chest")
		coins -= cost
		item.active = false
	else:
		pending = {"card":reward,"item":item,"cost":cost,"origin":city.player}


func exchange(slot: int) -> void:
	if pending.is_empty():
		return
	if city.loadout.equip(slot,pending.card):
		coins -= pending.cost
		pending.item.active = false
		city.sound.cue("chest")
		city.selected_slot = slot
		city.card_arm.queue_redraw()
		tell("%s 장착" % pending.card.title)
	else:
		tell("등급 한도 초과 · 같은 등급의 카드를 선택하세요")
	pending.clear()


func interact() -> void:
	if city.won or city.player_hp<=0 or not pending.is_empty():
		return
	for kind in ["chest","shrine","bell"]:
		var item := _nearest(kind)
		if item.is_empty() or city.player.distance_to(item.pos)>0.85 or not city._has_path(city.player,item.pos):
			continue
		if kind == "chest":
			_chest(item)
		elif kind=="bell":
			bells += 1
			item.active = false
			city.sound.cue("bell")
			coins += 1
			city.flasks = mini(3,city.flasks+1)
			if city.tracking==1:
				city.track(1)
			if bells==3:
				tell("뱃사공들이 깨어났다 · 치명상 한 번 방어",5.0)
				enable("rescue",3600.0)
			else:
				tell("뱃사공의 종 %d / 3 · H 약병 %d / 3" % [bells,city.flasks],4.5)
			if city.live and city.chapter_delay<=0.0:
				city._save_checkpoint()
		elif city.player_hp < city.PLAYER_MAX_HP:
			city.player_hp = city.PLAYER_MAX_HP
			item.active = false
			city.sound.cue("heal")
			tell("성소에서 체력 회복")
		else:
			tell("이미 체력이 가득하다")
		return


func _zone(kind: String, pos: Vector2, seconds: float) -> void:
	zones.append({"kind":kind, "pos":pos, "life":seconds, "duration":seconds,"owner":_recipient()})


func _recipient() -> int:
	return city.fight.actor if city.fight.actor>=0 else city.fight.target


func _dot(delay: float, damage := 1) -> void:
	delayed.append({"time":delay,"damage":damage,"owner":_recipient()})


func _shift_enemy(direction: Vector2, amount: float) -> void:
	city.enemy = _travel(city.enemy,direction*amount,0.15)


func _damage(amount: int) -> void:
	if city.enemy_hp > 0:
		city._damage_enemy(amount)


func _walk_to(at: Vector2, limit: float) -> void:
	var offset: Vector2 = at-city.player
	var dest := _safe(city.player+offset.limit_length(limit))
	city.player = dest
	city.previous_player = dest
	city.velocity = Vector2.ZERO


func run(plan: Array, rank: int, combat: bool) -> void:
	source_rank = rank
	range_scale = [1.0,1.25,1.55,2.0,2.6][rank]
	if plan.size()==1:
		return
	for i in range(1,plan.size()):
		var parts: PackedStringArray = plan[i].split(":")
		_action(parts[0],parts[1] if parts.size()>1 else "",combat)


func _action(op: String, key: String, combat: bool) -> void:
	var at := target(key) if key != "" else Vector2.ZERO
	var away: Vector2 = (city.enemy-city.player).normalized()
	var duration := 3.0 * range_scale
	match op:
		"light":
			city.max_light_time = 1.0
			city.light_time = 1.0
			city.light_rise = 0.38
			city.light_tint = city.cast_card.tint if city.cast_card else city.shot_tint
		"ping":
			compass = NAMES[key]
			current_target = at
			target_key = key
			enable("ping",8.0)
		"path": _path(at)
		"map","citymap":
			map_point = at if op=="map" else city.EXIT
			enable(op,9.0)
		"mark":
			saved = at
			enable("mark",120.0)
		"recall": _walk_to(saved,99.0)
		"swap":
			var old := saved
			saved = at
			_walk_to(old,99.0)
			enable("mark",120.0)
		"warp": _walk_to(at,3.0*range_scale)
		"longjump": _walk_to(city.player+_direction("front")*4.0,4.0)
		"step": city.player = _travel(city.player,_direction(key)*0.79*range_scale)
		"beacon":
			sticky_beacon = at
			enable("beacon",8.0)
		"lamp": _zone("lamp",at,5.0*range_scale)
		"lure","spring","screen","trap","snare","scorch":
			_zone("snare" if op=="trap" else op, at, duration+2.0)
		"barrier": _zone("barrier",city.player+away*0.4,duration)
		"take","open","disarm","pull":
			if key=="":
				if op=="pull":
					_shift_enemy(-away,0.57)
				else:
					enable("disarmed",duration)
					city.enemy_windup = 0.0
				return
			var item := _nearest(key)
			if item.is_empty() or city.player.distance_to(at)>4.5*range_scale:
				tell("근처에 %s 없음" % NAMES[key])
				return
			match op:
				"open": _chest(item,true)
				"take":
					item.active = false
					coins += 1
				"pull": item.pos = _travel(city.player,_direction("front")*0.32)
				"disarm":
					item.active = false
					tell(NAMES[key]+" 제거")
		"purge","magnet","sweep","splash":
			for item in items:
				if not item.active or city.player.distance_to(item.pos) > (6.0 if op=="sweep" else 3.5):
					continue
				if item.kind=="coin" and op in ["sweep","magnet"]:
					item.active = false
					coins += 1
				if item.kind in ["pool","ash","trap"] and (op=="purge" or (op=="splash" and item.kind=="ash")):
					item.active = false
			if op=="splash" and combat:
				_shift_enemy(away,0.35)
		"shield": city.shield_time = 4.0*range_scale
		"heal": city.player_hp = mini(city.player_hp+1,city.PLAYER_MAX_HP)
		"fullheal": city.player_hp = city.PLAYER_MAX_HP
		"refresh":
			for i in 5:
				if i != city.active_cast_slot and (not combat or city.loadout.card_at(i) != city.shot_card):
					city.cooldowns[i] = 0.0
		"haste": city.haste_time = duration
		"veil": city.hidden_time = duration
		"clear": city.gust_time = duration+1.0
		"reveal","track":
			city.reveal_time = 7.0*range_scale
			if op=="track":
				enable("track",7.0)
		"slow": city.slow_time = duration+0.5
		"freeze","stasis":
			city.stun_time = 7.0 if op=="stasis" else 2.0
			city.enemy_windup = 0.0
		"cleanse":
			for effect in ["mired","hurt","caught"]:
				timers[effect] = 0.0
			enable("cleanse",2.0)
		"reverse": city.enemy = _safe(target("lastenemy"))
		"brake":
			city.velocity = Vector2.ZERO
			enable("brake",0.32)
		"blink","focus","thorns","rescue","charge","brand","runheal","parry","rest":
			enable(op,{"parry":1.7,"rescue":90.0,"focus":12.0,"brand":9.0}.get(op,6.0))
		"high","crouch","zoom","scan","silence","stride","ward","bridge","anchor","wallhide","wet","root":
			enable(op,duration+1.0)
		"burn":
			_zone("ember",city.enemy,1.3)
			_dot(1.3)
		"push": _shift_enemy(away,0.88*range_scale)
		"side": _shift_enemy(away.orthogonal()*(1 if key=="left" else -1),0.74)
		"close": city.player = _travel(city.player,away*maxf(0,city.player.distance_to(city.enemy)-0.36))
		"gust":
			city.gust_time = duration
			_shift_enemy(away,0.53)
		"stagger": city.stun_time = maxf(city.stun_time,0.84)
		"interrupt":
			if city.enemy_windup>0.0:
				_damage(1)
			city.enemy_windup = 0.0
			city.enemy_recovery = 1.9
		"delay":
			city.enemy_recovery += 1.45
			if city.enemy_windup>0:
				city.enemy_windup += 0.78
		"flash":
			city.enemy_windup = 0.0
			enable("blind",2.1)
			_zone("lamp",city.enemy,0.45)
		"bash":
			_shift_enemy(away,0.23)
			city.enemy_windup = 0.0
		"shock":
			if active("wet") or city.player.distance_to(city.enemy)<0.9:
				_damage(1)
			_zone("pulse",city.enemy,0.46)
		"wallstrike","lowstrike","revenge","farstrike","ambush","pierce":
			var distance: float = city.player.distance_to(city.enemy)
			var bonus: bool = {
				"wallstrike": city.trace(city.enemy,away).x < 0.93,
				"lowstrike": active("wet") or distance<1.15,
				"revenge": city.player_hp<city.PLAYER_MAX_HP,
				"farstrike":distance>1.36, "ambush":city.enemy_windup<=0.0,
				"pierce":city.enemy_recovery>0 or active("brand")
			}[op]
			if not combat:
				enable("focus",12.0)
			elif bonus:
				_damage(1)
			else:
				enable("focus",7.0)
		"echo": _dot(1.12)
		"burst": _dot(0.24)
		"frenzy": _dot(0.4,2)
		"storm":
			for i in 3:
				_dot(0.6+i*0.67)
		"triple":
			_dot(0.18)
			_dot(0.42)
		"ricochet":
			_zone("pulse",target("wall"),0.31)
			_dot(0.6)
		"fireball","instant": pass # Special launch paths in PixelCity.
		_: push_error("Unknown card action: " + op)


func magic_lights() -> PackedVector2Array:
	var off := Vector2(-100,-100)
	var points := PackedVector2Array([off,off,off])
	var i := 0
	if active("beacon"):
		points[0] = sticky_beacon
		i += 1
	for zone in zones:
		if zone.kind in ["lamp","scorch","pulse","ember"]:
			points[i] = zone.pos
			i += 1
			if i == 3:
				break
	return points


func _touch_items() -> void:
	prompt = ""
	if not pending.is_empty() and (city.in_combat or city.player.distance_to(pending.origin)>1.5):
		pending.clear()
	var protected := active("ward") or active("cleanse") or active("high")
	var on_planks := false
	for item in items:
		if item.active and item.kind=="bridge" and city.player.distance_squared_to(item.pos)<0.08:
			on_planks = true
			break
	for item in items:
		if not item.active:
			continue
		var d: float = city.player.distance_to(item.pos)
		if d>0.85:
			continue
		if item.kind in ["chest","shrine","bell"] and city._has_path(city.player,item.pos):
			if item.kind=="chest":
				var fee: String = "무료" if item.rank==1 else "동전 %d" % (item.rank-1)
				prompt = "F   %s 보물함 열기 · %s" % [Ranks.INFO[item.rank].label,fee]
			elif prompt.is_empty():
				prompt = "F   성소에서 회복" if item.kind=="shrine" else "F   뱃사공의 종 울리기 · %d / 3" % bells
		if d>0.32:
			continue
		match item.kind:
			"coin":
				coins += 1
				item.active = false
				city.sound.cue("coin")
				tell("동전 +1",1.15)
			"pool":
				if not protected and not on_planks and not active("bridge"):
					enable("mired",0.55)
			"ash":
				if not protected and not active("hurt"):
					wound(false)
					enable("hurt",2.0)
					tell("잿불을 피하세요")
			"trap":
				if not protected and not active("anchor"):
					item.active = false
					city.velocity = Vector2.ZERO
					city.sound.cue("trap")
					enable("caught",1.1)
					tell("발목이 덫에 걸렸다",1.1)


func _tick_zones(delta: float) -> void:
	for i in range(delayed.size()-1,-1,-1):
		var hit := delayed[i]
		hit.time -= delta
		if hit.time<=0.0:
			delayed.remove_at(i)
			city._damage_enemy(hit.damage,hit.owner)
	for i in range(zones.size()-1,-1,-1):
		var zone := zones[i]
		zone.life -= delta
		var near_player: bool = city.player.distance_to(zone.pos)<0.46
		if zone.kind=="ember" and zone.owner<city.fight.members.size():
			zone.pos = city.fight.members[zone.owner].pos
		if zone.kind=="spring" and near_player and city.player_hp<city.PLAYER_MAX_HP:
			city.player_hp += 1
			zone.life = 0.0
		if zone.kind=="screen" and near_player:
			enable("obscured",0.15)
		if zone.kind in ["screen","barrier","scorch","snare"]:
			for index in city.fight.members.size():
				var m: Dictionary = city.fight.members[index]
				if m.hp<=0 or m.pos.distance_to(zone.pos)>=0.46:
					continue
				city.fight.actor = index
				match zone.kind:
					"snare":
						m.stun = maxf(m.stun,2.8)
						m.windup = 0.0
						zone.life = 0.0
					"scorch":
						if not active("scorch_tick"):
							_damage(1)
							enable("scorch_tick",1.0)
					"screen": enable("blind",0.2)
					"barrier": enable("blocked",0.15)
				city.fight.actor = -1
		if zone.life<=0.0:
			zones.remove_at(i)


func tick(delta: float) -> void:
	elapsed += delta
	for key in timers:
		timers[key] = maxf(0.0,timers[key]-delta)
	if active("ping") and target_key == "enemy":
		current_target = city.enemy
	explored[Vector2i(city.player.floor())] = true
	sample_timer -= delta
	if sample_timer<=0.0:
		sample_timer = 0.2
		history.append(city.player)
		for m in city.fight.members:
			m.tracks.append(m.pos)
			if m.tracks.size()>10:
				m.tracks.pop_front()
		if history.size()>10:
			history.pop_front()
	if active("runheal") or active("rest"):
		var speed: float = city.velocity.length()
		if (active("runheal") and speed>=1.9) or (active("rest") and speed<0.03):
			recovery_progress += delta
			if recovery_progress>=0.85:
				city.player_hp = mini(city.PLAYER_MAX_HP,city.player_hp+1)
				timers["rest"] = 0.0
				timers["runheal"] = 0.0
				recovery_progress = 0.0
		else:
			recovery_progress = 0.0
	_tick_zones(delta)
	_touch_items()


func movement(speed: float, forward: bool) -> float:
	if active("caught") or active("brake"):
		return 0.0
	if active("mired"):
		speed *= 0.41
	if active("crouch"):
		speed *= 0.7
	if active("stride") and forward:
		speed *= 1.46
	return speed


func aggro_radius() -> float:
	var scale := 1.0
	if active("silence"):
		scale *= 0.46
	if active("crouch"):
		scale *= 0.62
	return city.ENGAGE_RANGE * scale


func divert(delta: float) -> bool:
	if active("blocked") or active("blind"):
		city.enemy_windup = 0.0
		if active("blind"):
			city.enemy_heading += delta*2.2
		return true
	for zone in zones:
		if zone.kind != "lure":
			continue
		var v: Vector2 = zone.pos-city.enemy
		city.enemy_windup = 0.0
		city.enemy_heading = atan2(v.x,-v.y)
		if v.length()>0.11:
			city._step_enemy(v.normalized(),0.88,delta)
		return true
	if active("obscured") or (active("wallhide") and city._blocked(city.player,0.29)):
		city.in_combat = false
		city.enemy_windup = 0.0
		return true
	return false


func wound(melee: bool) -> void:
	if city.fight.iframe>0 or city.fight.hurt>0 or city.player_hp<=0:
		return
	if melee and (active("thorns") or 6 in city.gifts):
		_damage((1 if active("thorns") else 0)+(3 if 6 in city.gifts else 0))
	if melee and active("charge"):
		city.cooldowns[city.selected_slot] = 0.0
		timers["charge"] = 0.0
	if melee and active("parry"):
		_damage(2)
		city.stun_time = 1.2
		timers["parry"] = 0.0
		city.sound.cue("parry")
		tell("받아치기")
		return
	if active("blink"):
		city.sound.cue("dodge")
		timers["blink"] = 0.0
		city.player = _travel(city.player,_direction("rear")*0.47)
		return
	if city.shield_time>0.0:
		city.sound.variant("steel",-8,1.04)
		city.shield_time = 0.0
		return
	if melee and not active("anchor"):
		city.player = _travel(city.player,(city.player-city.enemy).normalized()*0.16)
	city.fight.hurt = 0.36
	city.sound.cue("hurt")
	city.player_hp = maxi(0,city.player_hp-1)
	if city.player_hp == 0 and active("rescue"):
		timers["rescue"] = 0.0
		city.player_hp = city.PLAYER_MAX_HP
		city.shield_time = 2.0
		tell("구원의 문장이 되살아났다")


func shot_bonus() -> int:
	var bonus := 0
	for key in ["focus","brand"]:
		if active(key):
			bonus += 1 if key=="focus" else 2
			timers[_timer_key(key)] = 0.0
	return bonus
