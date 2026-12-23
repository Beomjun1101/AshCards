extends RefCounted

# A separate, short-lived 3D viewport shares the player's hand and HUD.
# The outdoor simulation stays frozen at the door, including its enemies.
const Art = preload("res://vault_art.gd")
const TITLES := ["장서관","밀수 창고","렌즈 공방","온실 회랑","제련소","왕실 납골당"]
const ROOMS := [
	[
		"###############",
		"#.....#V#.....#",
		"#.............#",
		"#.#.#.....#.#.#",
		"#.#.###.###.#.#",
		"#.............#",
		"#.###.....###.#",
		"#...#.#.#.#...#",
		"#.A...#.#...B.#",
		"#...#.....#...#",
		"#####..S..#####",
		"###############",
	],
	[
		"###############",
		"#A...###...B..#",
		"#..#...#......#",
		"#..#...##.###.#",
		"##...#....#...#",
		"####.####.#.#.#",
		"#..#.#....#.#.#",
		"#..#...####.#.#",
		"#..##..#......#",
		"#V.....#.#.##.#",
		"#....#...#.S..#",
		"###############",
	],
	[
		"###############",
		"#...#..A..#...#",
		"#.#.#.....#.#.#",
		"#.#...###...#.#",
		"#...###.###...#",
		"##..#.....#..##",
		"#...#..V..#...#",
		"#.#.........#.#",
		"#.###.###.###.#",
		"#.....#.#.....#",
		"#.S...#...#..B#",
		"###############",
	],
	[
		"###############",
		"#...A.#...#...#",
		"#.....#.#.#.V.#",
		"#.###...#.#...#",
		"#...###.#..#..#",
		"###...#.##...##",
		"#...#...#.##..#",
		"#.#...#.......#",
		"#.#.#.###.###.#",
		"#...#...#.....#",
		"#.S...#....B..#",
		"###############",
	],
	[
		"###############",
		"#...#.....#..B#",
		"#.V.#.###.#...#",
		"#...#.#...#.#.#",
		"##....#.#...#.#",
		"##.####.#.###.#",
		"#...#...#.....#",
		"#.#.#.#.###.#.#",
		"#.#...#...#.#.#",
		"#...#####.#...#",
		"#.A...#...#.S.#",
		"###############",
	],
	[
		"###############",
		"#.....#V#.....#",
		"#.###.....###.#",
		"#..##.#.#.##..#",
		"#.....#.#.....#",
		"#..#.##.##.#..#",
		"#A.#.......#.B#",
		"#..#.#...#.#..#",
		"##...##.##...##",
		"#..#.......#..#",
		"#....#.S.#....#",
		"###############",
	],
]
const KEYS := ["S","A","B","V"]
const STORED := ["map","footprints","objects","landscape","encounters","fight","field","street",
	"display","START","EXIT","player","angle","stage","in_trial","tracking","destination"]
const GUARDS := [[0,3,1],[3,1,4],[4,0,5],[0,3,4],[5,4,3],[1,5,4]]
const RULE := ["","tide","mirror","briar","brimstone","banner"]
var inside := false
var outdoor := {}
var entry := Vector2.ZERO
var facade := Vector2i(-1,-1)
var normal := Vector2.ZERO
var fixtures := {}
var current := 0
var resonant := false
var aim := "A"
var art: Node3D


func _clear_site(c: Node, at: Vector2) -> bool:
	if c._blocked(at,0.15) or at.distance_to(c.START)<1.45:
		return false
	for point in c.shop.locations:
		if at.distance_to(point)<1.65:
			return false
	for item in c.field.items:
		if at.distance_to(item.pos)<1.56:
			return false
	for prop in c.objects:
		if at.distance_to(prop.position)<0.79:
			return false
	return true


# Find an accessible, unoccupied frontage along the opening streets.
func find_entry(c: Node) -> void:
	var queue := [Vector2i(c.START.floor())]
	var visited := {queue[0]:true}
	var index := 0
	while index<queue.size():
		var cell: Vector2i = queue[index]
		index += 1
		for dir in [Vector2i.UP,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.DOWN]:
			var other: Vector2i = cell+dir
			if c._cell(other)==0:
				if not visited.has(other) and not c.landscape.is_water(other):
					queue.append(other)
					visited[other]=true
				continue
			if other in c.shop.LOTS or c._cell(other) in [9,11]:
				continue
			var at := Vector2(cell)+Vector2(0.5,0.5)+Vector2(dir)*0.16
			if not _clear_site(c,at):
				continue
			entry = at
			facade = other
			normal = -Vector2(dir)
			return
	push_error("No reachable vault entrance")


func mount(c: Node) -> void:
	var door := Art.new()
	c.street.add_child(door)
	door.entrance(c,facade,normal)
	c.street.buildings.trades[facade] = TITLES[c.chapter]


func near(c: Node, at: Vector2) -> bool:
	return c.player.distance_to(at)<0.76 and c._has_path(c.player,at)


func _arrive(c: Node) -> void:
	c.velocity = Vector2.ZERO
	c.pitch = 0.0
	c.render_pitch = 0.0
	c.render_angle = c.angle
	c.previous_player = c.player
	c.render_player = c.player
	c.route_start = Vector2i(-1,-1)
	c.path_hint.clear()
	c.fire_effect = 0.0
	c.explore_fx = 0.0
	c.shot_duration = 0.0
	c.strike_time = 0.0
	c.in_combat = false
	c.active_cast_slot = -1
	c.cast_card = null
	c.view_panel.texture = c.display.get_texture()
	c.display.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	c.sound.cue("page")


func enter(c: Node) -> void:
	if inside or c.in_combat or c.chapter_delay>0 or (c.in_trial and not c.cleared()) or c.practice_id!=0:
		return
	c._save_checkpoint()
	for key in STORED:
		outdoor[key] = c.get(key)
	c.in_trial = false
	inside = true
	current = 0
	fixtures.clear()
	c.tracking = 0
	var plan: Array = ROOMS[c.chapter]
	c.map = PackedByteArray()
	c.map.resize(c.MAP_SIZE.x*c.MAP_SIZE.y)
	c.map.fill(1)
	var boxes: Array[Rect2] = []
	c.footprints = boxes
	c.footprints.resize(c.map.size())
	var props: Array[Dictionary] = []
	c.objects = props
	for y in c.MAP_SIZE.y:
		for x in c.MAP_SIZE.x:
			var i: int = y*c.MAP_SIZE.x+x
			c.footprints[i] = Rect2(x,y,1,1)
			if y>=plan.size() or x>=plan[y].length() or plan[y][x]=="#":
				continue
			c.map[i] = 0
			if plan[y][x] in KEYS:
				fixtures[plan[y][x]] = Vector2(x+0.5,y+0.5)
	c.player = fixtures.S
	c.angle = PI*0.5 if c.chapter==1 else 0.0
	c.START = c.player
	c.EXIT = c.START
	c.landscape = c.Landscape.new()
	c.fight = c.Combat.new()
	for key in ["kills","earned","perfects"]:
		c.fight.set(key,outdoor.fight.get(key))
	c.field = c.DistrictField.new()
	c.field.city = c
	c.field.saved = c.START
	c.field.coins = outdoor.field.coins
	c.field.explored[Vector2i(c.START.floor())] = true
	if outdoor.field.active("rescue"):
		c.field.enable("rescue",3600.0)
	for key in ["A","B","V"]:
		c.field._site("shrine" if key!="V" else "chest",fixtures[key])
	c.encounters = [[0,TITLES[c.chapter],[[0,1,c.START.x,c.START.y]],0,0,false,""]]
	c._reset_watch(0)
	c.fight.members[0].hp = 0
	c.display.render_target_update_mode = SubViewport.UPDATE_DISABLED
	c.display = SubViewport.new()
	c.display.size = outdoor.display.size
	c.display.own_world_3d = true
	c.add_child(c.display)
	art = Art.new()
	c._mount_street()
	_arrive(c)
	choose(c)
	c.field.tell("금고 개방 완료   ·   F 출구" if c.vaults[c.chapter]==7 else "봉인 앞에서 카드 사용 후 F   ·   수호대 기절",3.0)


func leave(c: Node, save := true) -> void:
	if not inside:
		return
	if save:
		for key in ["kills","earned","perfects"]:
			outdoor.fight.set(key,c.fight.get(key))
		outdoor.field.coins = c.field.coins
		if not c.field.active("rescue"):
			outdoor.field.timers.erase("rescue")
	var old: SubViewport = c.display
	for key in STORED:
		c.set(key,outdoor[key])
	outdoor.clear()
	inside = false
	current = 0
	art = null
	_arrive(c)
	old.free()
	if save:
		c.track(0)
		c._save_checkpoint()
		c.field.tell("거리로 돌아왔다   ·   I 장비 강화")


# Preserve partial clears, but always resume on the safe side of the door.
func checkpoint(c: Node) -> void:
	var cp: Dictionary = c.checkpoint
	cp.player_hp = c.player_hp
	cp.flasks = c.flasks
	cp.blessing = cp.blessing and c.field.active("rescue")
	cp.play_time = c.play_time
	cp.battle_time = c.battle_time
	cp.coins = c.field.coins
	cp.kills = c.fight.kills
	cp.perfects = c.fight.perfects
	cp.earned = c.fight.earned
	cp.vaults = c.vaults.duplicate()
	cp.gear = c.gear.duplicate()
	cp.loot = c.loot.snapshot()
	cp.selected = c.selected_slot
	for i in 5:
		cp.slots[i] = c.loadout.card_at(i)
	cp.ore = c.ore
	if c.live and not c.Record.write(cp):
		c.field.tell("이번 실행 중에만 기록됩니다.",4.0)


func obstructed(c: Node, at: Vector2, radius: float) -> bool:
	var mask: int = c.vaults[c.chapter] | current
	for i in 3:
		if (mask & (1<<i))==0 and at.distance_squared_to(fixtures[KEYS[i+1]])<pow(0.204+radius,2):
			return true
	return false


func attune(c: Node) -> void:
	if current!=0:
		return
	var key := nearest(c,1.45)
	if key not in ["A","B","V"]:
		return
	var flags: int = c.vaults[c.chapter]
	if (key=="V" and flags!=3) or flags & {"A":1,"B":2,"V":4}[key]:
		return
	c.field.enable("attune_"+key,15.0)
	c.field.tell("공명 성공   ·   F 도전 시 수호대가 2초간 기절",2.8)
	c.sound.cue("bell")


func name_of(key: String) -> String:
	if key=="S":
		return "거리로"
	if key=="V":
		return "금고"
	return "동쪽 봉인" if (fixtures[key].x>fixtures["B" if key=="A" else "A"].x) else "서쪽 봉인"


func choose(c: Node, key := "") -> void:
	var bits: int = c.vaults[c.chapter]
	if key!="":
		aim = key
	elif bits==7:
		aim = "S"
	elif bits==3:
		aim = "V"
	elif bits==0:
		aim = "A" if c.field.directions(fixtures.A).size()<=c.field.directions(fixtures.B).size() else "B"
	else:
		aim = "B" if bits==1 else "A"
	c.route_start = Vector2i(-1,-1)


func objective(c: Node) -> String:
	if current>0:
		return "수호대 격퇴   ·   "+c._turn_to(c.enemy)
	return name_of(aim)+"   ·   "+c._turn_to(fixtures[aim])


func nearest(c: Node, reach := 0.76) -> String:
	for key in KEYS:
		if c.player.distance_to(fixtures[key])<reach and c._has_path(c.player,fixtures[key]):
			return key
	return ""


func prompt(c: Node) -> String:
	if current>0:
		return ""
	var key := nearest(c)
	if key=="":
		return ""
	var mask: int = c.vaults[c.chapter]
	if key=="S" or (key=="V" and mask==7):
		return "F   거리로 돌아가기"
	if c.field.active("attune_"+key):
		return "F   수호대 소환   ·   공명 기절 2초"
	if key=="V":
		return "F   금고 수호대에 도전" if mask==3 else "두 봉인을 먼저 풀어야 한다"
	return "해제된 봉인" if mask & (1 if key=="A" else 2) else "F   "+name_of(key)+" 해제 · 수호대 출현"


func interact(c: Node) -> void:
	var key := nearest(c)
	if key=="" or current>0:
		return
	var mask: int = c.vaults[c.chapter]
	if key=="S" or (key=="V" and mask==7):
		leave(c)
	elif key=="V" and mask!=3:
		choose(c)
		c.field.tell("봉인 두 곳을 먼저 해제하라")
	elif key=="V" or not (mask & (1 if key=="A" else 2)):
		challenge(c,key)


func challenge(c: Node, key: String) -> void:
	current = {"A":1,"B":2,"V":4}[key]
	var point: Vector2 = fixtures[key]
	var wave := []
	var spaces := []
	# Choose nearby visible cells, prioritising a little breathing room.
	for y in range(-2,3):
		for x in range(-2,3):
			var p := point+Vector2(x,y)
			var d: float = c.player.distance_to(p)
			if d>0.73 and d<2.16 and not c._blocked(p,0.15) and c._has_path(c.player,p):
				spaces.append(p)
	spaces.sort_custom(func(a: Vector2,b: Vector2)->bool: return a.distance_to(c.player)>b.distance_to(c.player))
	var count := 3 if key=="V" else (2 if key=="B" else 1)
	for i in count:
		var k: int = GUARDS[c.chapter][i]
		var pos: Vector2 = spaces[i] if i<spaces.size() else point
		wave.append([k,6+c.chapter*2+(4 if key=="V" else 0),pos.x,pos.y])
	var rule: String = RULE[c.chapter] if key=="V" else ""
	c.encounters = [[0,name_of(key)+" 수호대",wave,0,0,false,rule]]
	c._reset_watch(0)
	resonant = c.field.active("attune_"+key)
	if resonant:
		for m in c.fight.members:
			m.stun = 2.0
		c.field.timers.erase("attune_"+key)
	c.fight.next_swing = 0.72
	c.in_combat = true
	c.fight.alert = 1.0
	c.sound.cue("warning")


func defeated(c: Node) -> void:
	c.vaults[c.chapter] |= current
	if resonant:
		c.loot.feats.attune(c,current)
	if current==4:
		c.ore += 2
		c.field.tell("금고 개방 · 별철 +2   I 장비 강화",4.0)
		c.sound.cue("victory")
	else:
		c.player_hp = mini(c.PLAYER_MAX_HP,c.player_hp+1)
		c.field.tell("봉인 해제 · 체력 +1",2.4)
	current = 0
	choose(c)
	art.sync(c)
	checkpoint(c)
