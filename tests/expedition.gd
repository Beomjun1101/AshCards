extends "res://tests/playthrough.gd"

# Long benchmark. Use the same starter, shop upgrades and real input events
# as the northern gate regression. Exclude all menu/reading time. No warping.
var route := PackedVector2Array()
var next := 0
var turn_keys := "--turn-keys" in OS.get_cmdline_user_args()
var trials := "--trials" in OS.get_cmdline_user_args()
var vaults := "--vaults" in OS.get_cmdline_user_args()
var all_bells := trials or "--bells" in OS.get_cmdline_user_args()
var failures := 0
var last_wave := -1
var wave_ticks := 0
var previous_goal := Vector2.ZERO


func _danger_late() -> bool:
	for trap in fight.hazards:
		if trap.left<0.16 and city.player.distance_to(trap.at)<trap.radius:
			return true
	var art = fight.arts
	if art.remaining>0.0 and art.remaining<0.16 and art.style in [1,3,5] and art._inside(city.player):
		return true
	if art.style==4 and art.after>0 and not art.wave_hit and absf(city.player.distance_to(art.origin)-art.radius)<0.43:
		return true
	for m in fight.members:
		if m.hp>0 and m.windup>0.0 and m.windup<0.16 and not m.ranged and m.pos.distance_to(city.player)<1.02:
			return true
	for orb in fight.orbs:
		if city.player.distance_to(orb.pos)<0.39:
			return true
	return false


# Optional keyboard route uses the same physical Q/E bindings as the browser.
func _steer(dest: Vector2) -> float:
	if not turn_keys or city.chapter==0:
		_face(dest)
		return 0.0
	var turn := wrapf((dest-city.player).angle()+PI*0.5-city.angle,-PI,PI)
	_key(KEY_Q,turn < -0.025)
	_key(KEY_E,turn > 0.025)
	return absf(turn)


func _approach(dest: Vector2) -> void:
	if next>=route.size() or (next==route.size()-1 and previous_goal.distance_to(dest)>0.4):
		previous_goal=dest
		route=city.field.directions(dest)
		next=1 if route.size()>1 and city._blocked(route[0],0.11) else 0
	while next<route.size()-1 and city.player.distance_to(route[next])<0.125:
		next += 1
	# A dodge can end between a wall and a lamppost. Back out around the
	# post before following the tile centres again.
	var target := route[next]
	for prop in city.objects:
		var p: Vector2 = prop.position
		if city.player.distance_to(p)>prop.collider+0.155:
			continue
		if Geometry2D.get_closest_point_to_segment(p,city.player,target).distance_to(p)<prop.collider+0.108:
			var away: Vector2 = (city.player-p).normalized()
			var side := away.orthogonal()
			if side.dot(target-p)<0:
				side = -side
			var detour: Vector2 = city.player+side*0.16+away*0.06
			if city._blocked(detour,0.11):
				detour = city.player-side*0.16+away*0.06
			target = detour
			break
	var turn := _steer(target)
	_key(KEY_W,turn<0.35)


func _bells() -> bool:
	if city.field.bells==3:
		return false
	if city.tracking!=1:
		_press(KEY_G)
		_press(KEY_DOWN)
		_press(KEY_ENTER)
		route.clear()
		assert(city.tracking==1)
	if city.player.distance_to(city.destination)<0.56 and city._has_path(city.player,city.destination):
		_key(KEY_W,false)
		_press(KEY_F)
		route.clear()
	else:
		_approach(city.destination)
	return true


func _walk(at: Vector2) -> bool:
	if at==city.EXIT and vaults:
		if not _raid():
			return false
	if at==city.EXIT and (all_bells or vaults):
		for i in 15000:
			if city.player_hp<=0:
				return false
			if not all_bells or not _bells():
				_approach(city.EXIT)
			_step()
			if city.won:
				_key(KEY_W,false)
				return not all_bells or city.field.bells==3
		return false
	return super._walk(at)


func _act() -> void:
	if city.menu.visible:
		assert(city.menu.mode=="rescue")
		_key(KEY_W,false)
		_press(KEY_ENTER)
		return
	if city.player_hp<=0:
		failures += 1
		_key(KEY_W,false)
		_press(KEY_R)
		route.clear()
		return
	if city.player_hp<=2 and city.flasks>0:
		_press(KEY_H)
	if city.cleared():
		if all_bells and _bells():
			return
		_approach(city.EXIT)
		return
	if fight.alive()==0:
		_key(KEY_W,false)
		return
	if not city.in_combat:
		_approach(city.enemy)
		return
	var victim := Vector2.INF
	var best := INF
	for i in fight.members.size():
		var m: Dictionary = fight.members[i]
		if m.hp<=0 or not city._has_path(city.player,m.pos):
			continue
		var score: float = city.player.distance_to(m.pos)
		if score>4.48:
			continue
		if i==0 and (fight.rule=="banner" or fight.chanting):
			score-=6
		if score<best:
			best=score
			victim=m.pos
	if not victim.is_finite():
		_approach(city.enemy)
		return
	route.clear()
	_key(KEY_W,false)
	var turn := _steer(victim)
	if fight.dodge_cd<=0 and _danger_late():
		_press(KEY_SPACE)
	if turn>0.28 or city.active_cast_slot>=0:
		return
	if fight.attack_cd<=0.0:
		_press(KEY_J)
	if fight.alive()==0 or fight.current.mirror:
		return
	for i in range(4,-1,-1):
		if city.cooldowns[i]<=0 and city.loadout.card_at(i):
			_press(KEY_1+i)
			return


func _finish() -> void:
	print("North gate at ",city.Campaign.clock(city.play_time))
	for chapter in range(1,6):
		assert(city.won)
		city.menu.open("passage")
		if city.loot.awaiting_choice():
			_press(KEY_V)
			for pick in 2:
				if city.loot.awaiting_choice():
					_press(KEY_ENTER)
					_press(KEY_ENTER)
			_press(KEY_ESCAPE)
			assert(not city.loot.awaiting_choice() and not city.collection.visible)
		if chapter in [1,2,4,5]:
			_press(KEY_DOWN)
		_press(KEY_ENTER)
		assert(city.chapter==chapter and not city.won)
		last_wave=-1
		var start: float = city.play_time
		if vaults and not _raid():
			quit(1)
			return
		for pack in city.encounters:
			expected+=pack[2].size()
		while not city.won:
			if fight.wave!=last_wave:
				route.clear()
				last_wave=fight.wave
				wave_ticks=0
			wave_ticks+=1
			if wave_ticks>(20000 if all_bells and city.cleared() else 9600) or failures>=35:
				print("Blocked in ",chapter," wave ",last_wave," at ",city.player," hp ",city.player_hp," foe ",city.enemy," route ",next,"/",route.size(), " velocity ",city.velocity," combat ",city.in_combat," retries ",failures," clock ",city.play_time)
				quit(1)
				return
			_act()
			_step()
			if turn_keys and (fight.alive()==0 or city.menu.visible):
				_key(KEY_Q,false)
				_key(KEY_E,false)
			if trials and city.won and city.gate_page()=="oath":
				_key(KEY_W,false)
				city.menu.open(city.gate_page())
				_press(KEY_ENTER)
				assert(city.in_trial and not city.won)
				for pack in city.Campaign.trials(chapter):
					expected+=pack[2].size()
		_key(KEY_W,false)
		assert(fight.kills==expected and city.rescued==chapter*3)
		print(city.Campaign.DISTRICTS[chapter]," ",city.Campaign.clock(city.play_time-start)," cumulative seconds ",int(city.play_time)," battles ",city.encounters.size()," kills ",fight.kills," retries ",failures)
	if all_bells:
		assert(city.bells_rung+city.field.bells==18)
	if trials:
		assert(city.seals==5)
	if vaults:
		assert(city.vaults==[7,7,7,7,7,7])
		print("6 vaults, gear ",city.gear," ore ",city.ore)
	print("PASS: full campaign, ",city.seals," seals, ",city.bells_rung+city.field.bells," bells, 15 rescues, ",expected," unique enemies, ",city.Campaign.clock(city.play_time)," active, ",city.Campaign.clock(city.battle_time)," combat, ",failures," retries")
	quit()


func _raid() -> bool:
	route.clear()
	for i in 15000:
		if city.player_hp<=0:
			print("Lost in ",city.chapter," room ",city.hall.current)
			return false
		if city.hall.inside and city.hall.current>0:
			_act()
		else:
			var goal: Vector2 = city.hall.entry
			if city.hall.inside:
				goal = city.hall.fixtures[city.hall.aim]
			if city.player.distance_to(goal)>0.53 or not city._has_path(city.player,goal):
				_approach(goal)
			else:
				_key(KEY_W,false)
				_key(KEY_Q,false)
				_key(KEY_E,false)
				route.clear()
				_press(KEY_F)
				fight=city.fight
				if not city.hall.inside and city.vaults[city.chapter]==7:
					expected+=6
					_press(KEY_I)
					assert(city.menu.mode=="gear")
					for slot in [1,2,0]:
						while city.menu.choice!=slot:
							_press(KEY_DOWN)
						if city.gear[slot]<3:
							_press(KEY_ENTER)
					_press(KEY_I)
					return true
		_step()
	print("Vault blocked in ", city.chapter," at ",city.player," seal ",city.hall.current," goal ",city.hall.aim," enemy ",city.enemy)
	return false
