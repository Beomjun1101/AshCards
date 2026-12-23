extends SceneTree

const Ranks = preload("res://cards/card_ranks.gd")
const COMBAT_ONLY := [64, 90, 91, 92, 95, 97, 123, 127, 128, 129]
const ENEMY := Vector2(11.0, 23.15)
var city: Node
var field: Node
var initial_items: Array[Dictionary]


func _initialize() -> void:
	call_deferred("_run")


# Use the same world for all casts, but no timers, treasure or damage from the
# previous plan. A hurt player, winding-up enemy and position history make
# healing, counters and rewinds observable without advancing the renderer.
func _reset(card: Resource, battle: bool) -> void:
	city.loot.restore(city.fresh.loot)
	city.cast_card = card
	city.shot_card = card
	city.in_combat = battle
	city.player = city.START
	city.previous_player = city.START
	city.player_hp = 1
	city.velocity = Vector2.ZERO
	city.angle = 0.0
	city.enemy = ENEMY
	city.enemy_hp = city.ENEMY_MAX_HP
	city.enemy_windup = 0.35
	city.enemy_recovery = 0.0
	city.cooldowns.fill(3.0)
	city.active_cast_slot = 0
	for slot in range(1, 5):
		city.loadout.equip(slot, null)
	for key in ["light_time", "light_rise", "gust_time", "haste_time", "shield_time",
			"reveal_time", "stun_time", "hidden_time", "slow_time"]:
		city.set(key, 0.0)
	field.timers.clear()
	field.zones.clear()
	field.route.clear()
	field.delayed.clear()
	field.history.clear()
	field.history.append(city.START + Vector2.DOWN * 0.7)
	field.tracks.clear()
	field.tracks.append(ENEMY + Vector2.UP * 0.5)
	field.saved = city.START + Vector2.DOWN
	field.map_point = Vector2.ZERO
	field.sticky_beacon = Vector2.ZERO
	field.current_target = Vector2.ZERO
	field.target_key = ""
	field.compass = ""
	field.message = ""
	field.coins = 0
	for i in initial_items.size():
		field.items[i].active = initial_items[i].active
		field.items[i].pos = initial_items[i].pos


# Ignore labels, order, duplicate ops, rank, damage and duration. Actions
# affecting a different object or position still have different outcomes.
func _signature(plan: Array) -> String:
	var actions := PackedStringArray()
	for index in range(1, plan.size()):
		var action: String = plan[index].replace("trap:", "snare:")
		if not actions.has(action):
			actions.append(action)
	actions.sort()
	return "|".join(actions)


func _changed() -> bool:
	if not field.zones.is_empty() or not field.delayed.is_empty() or field.coins > 0:
		return true
	for key in field.timers:
		if key != "message" and field.active(key):
			return true
	for key in ["light_time", "gust_time", "haste_time", "shield_time", "reveal_time",
			"stun_time", "hidden_time", "slow_time"]:
		if city.get(key) > 0:
			return true
	if city.player != city.START or city.enemy != ENEMY or city.player_hp != 1:
		return true
	if city.enemy_hp != city.ENEMY_MAX_HP or city.enemy_windup != 0.35 or city.enemy_recovery > 0:
		return true
	for i in initial_items.size():
		if field.items[i].active != initial_items[i].active or field.items[i].pos != initial_items[i].pos:
			return true
	return city.cooldowns[1] == 0.0


func _run() -> void:
	city = load("res://pixel_city.tscn").instantiate()
	root.add_child(city)
	city.set_physics_process(false)
	city.set_process(false)
	field = city.field
	city.fresh=city.checkpoint.duplicate(true)
	initial_items = field.items.duplicate(true)
	var chests := {}
	for item in initial_items:
		if item.kind == "chest":
			chests[item.rank] = true
	assert(chests.size() == 4 and chests.has(1) and chests.has(4))
	var counts := [0, 0, 0, 0, 0]
	var signatures := [{}, {}]
	var skipped: Array[int] = []
	var executed := 0
	for id in range(1, 331):
		var card: Resource = city.library.by_id(id)
		assert(card != null and card.catalog_id == id)
		assert(card.cooldown > 0 and card.power > 0)
		counts[card.rank] += 1
		for mode in 2:
			var battle := mode == 1
			var plan: Array = card.battle if battle else card.explore
			assert(not plan.is_empty() and not plan[0].is_empty())
			_reset(card, battle)
			field.run(plan, card.rank, battle)
			if plan.size() == 1:
				assert(not battle and id in COMBAT_ONLY and not _changed())
				skipped.append(id)
				continue
			var key := _signature(plan)
			var seen: Dictionary = signatures[mode]
			assert(not seen.has(key), "Repeated action set %s, cards %d and %d" % [key, seen.get(key, 0), id])
			seen[key] = id
			executed += 1
			# The launch path resolves these two ops in PixelCity.
			if key not in ["fireball", "instant"]:
				assert(_changed(), "No state change for card %d (%s)" % [id, key])
			assert(city.player.is_finite() and city.enemy.is_finite())
			assert(city.player_hp > 0 and city.player_hp <= city.PLAYER_MAX_HP)
			assert(field.source_rank == card.rank)
			if battle:
				match id:
					2: assert(city.slow_time > 0.0)
					7: assert(field.active("parry") and field.zones[0].kind == "lure")
					19: assert(city.enemy.x != ENEMY.x and city.slow_time > 0.0)
					59: assert(city.enemy_windup == 0.0 and not field.delayed.is_empty())
					330: assert(field.active("rescue") and field.delayed.size() >= 3)
			else:
				match id:
					1: assert(city.light_time > 0.0)
					3: assert(field.active("map") and field.active("ping") and field.target_key == "deadend")
					13: assert(field.active("magnet") and field.coins==0)
					23: assert(city.player.y > city.START.y and field.active("blink"))
					46: assert(city.loadout.card_at(1) != null)
					74: assert(field.route.size() > 1 and field.route[-1] == city.EXIT)
					330: assert(field.active("citymap") and city.player_hp == city.PLAYER_MAX_HP)
		if id == 200:
			assert(signatures[0].size() == 190 and signatures[1].size() == 200)
	for rank in counts.size():
		assert(counts[rank] == Ranks.INFO[rank].target)
	assert(skipped == COMBAT_ONLY)
	assert(signatures[0].size() == 320 and signatures[1].size() == 330 and executed == 650)
	_check_casts()
	print("PASS: 330 cards, 320 exploration and 330 battle plans, 10 combat-only, 4 chest finishes, 330 combat casts")
	quit()


# Exercise both launch paths. Check the actual card and damage at impact,
# independent of the dictionary-level uniqueness test.
func _check_casts() -> void:
	for id in range(1,331):
		var card = city.library.by_id(id)
		_reset(card,true)
		city.enemy_hp = 24
		city.active_cast_slot = -1
		city.shot_card = null
		city.shot_duration = 0.0
		city.cooldowns.fill(0.0)
		assert(city.loadout.equip(0,card))
		city._request_cast(0)
		assert(city.active_cast_slot==0 and city.cooldowns[0]==5.0)
		city._release_card()
		assert(city.shot_card==card and (city.shot_duration==0.0)==card.battle.has("instant"))
		city._update_projectile(0.5)
		assert(city.impact_card==card and city.fire_effect>0.0)
		assert(city.enemy_hp<=24-card.power,"No impact from card %d" % id)
		assert(city.loadout.card_at(0)==card and city.cooldowns[0]>0.0)
		for plan in [card.explore,card.battle]:
			for i in range(1,plan.size()):
				assert(not city.codex.Glossary.explain(plan[i],plan==card.battle).is_empty())
