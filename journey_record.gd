extends RefCounted

# Only ordinary values are written. Resources are reconstructed from catalog IDs.
const PATH := "user://ashcards-v1.save"
const VERSION := 1


static func write(state: Dictionary,path := PATH) -> bool:
	var copy := state.duplicate(true)
	copy.version = VERSION
	for i in copy.slots.size():
		var card = copy.slots[i]
		copy.slots[i] = card.catalog_id if card else 0
	for item in copy.items:
		if item.has("reward"):
			item.reward = item.reward.catalog_id
	var stream := FileAccess.open(path+".new",FileAccess.WRITE)
	if not stream:
		return false
	stream.store_var(copy,false)
	stream.flush()
	var valid := stream.get_error()==OK
	stream.close()
	return valid and DirAccess.rename_absolute(path+".new",path)==OK


static func read(city: Node,path := PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var stream := FileAccess.open(path,FileAccess.READ)
	if not stream or stream.get_length()<8 or stream.get_length()>524288:
		return {}
	var state = stream.get_var(false)
	if not state is Dictionary or state.get("version")!=VERSION:
		return {}
	for key in city.checkpoint:
		if not state.has(key) or typeof(state[key])!=typeof(city.checkpoint[key]):
			return {}
	if state.wave<0 or state.wave>=city.Combat.WAVES.size() or state.slots.size()!=5:
		return {}
	if state.items.size()!=city.field.items.size() or state.selected not in range(5):
		return {}
	if state.roster.size()!=city.Combat.WAVES[state.wave][2].size() or state.player_hp not in range(1,city.PLAYER_MAX_HP+1):
		return {}
	if state.undead.size()!=state.roster.size() or (state.roster.max()==0 and state.wave<city.Combat.WAVES.size()-1):
		return {}
	for i in state.roster.size():
		var hp = state.roster[i]
		if not hp is int or hp<0 or hp>city.Combat.WAVES[state.wave][2][i][1] or not state.undead[i] is bool:
			return {}
	if state.weapon not in range(4) or not state.player.is_finite() or city._blocked(state.player,0.10):
		return {}
	var hand = city.CardLoadout.new()
	for i in 5:
		if not state.slots[i] is int or state.slots[i]<0 or state.slots[i]>city.library.COUNT:
			return {}
		state.slots[i] = city.library.by_id(state.slots[i])
		if not hand.equip(i,state.slots[i]):
			return {}
	if not state.slots[0] or not state.slots[state.selected]:
		return {}
	for i in state.items.size():
		var item = state.items[i]
		if not item is Dictionary or item.get("kind")!=city.field.items[i].kind or not item.get("pos") is Vector2:
			return {}
		if item.has("reward"):
			if not item.reward is int:
				return {}
			item.reward = city.library.by_id(item.reward)
			if not item.reward:
				return {}
	for key in ["stock","sold"]:
		if not state.shop.get(key) is Array or state.shop[key].size()!=city.shop.locations.size():
			return {}
		for row in state.shop[key]:
			if not row is Array or row.size()!=4:
				return {}
			if key=="stock":
				for id in row:
					if not id is int or not city.library.by_id(id):
						return {}
	return state
