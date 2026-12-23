extends RefCounted

# Only ordinary values are written. Resources are reconstructed from catalog IDs.
const PATH := "user://ashcards-v1.save"
const VERSION := 5


# Check a distant district's item layout without loading its meshes behind the title.
class Layout extends Node:
	var city: Node
	var items := []

	func _item(kind: String, _at: Vector2, rank := 0) -> void:
		items.append({"kind":kind,"rank":rank})


static func write(state: Dictionary,path := PATH) -> bool:
	var copy := state.duplicate(true)
	copy.version = VERSION
	for i in copy.slots.size():
		var card = copy.slots[i]
		copy.slots[i] = card.catalog_id if card else 0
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
	if not state is Dictionary or state.get("version") not in [1,2,3,4,VERSION]:
		return {}
	if state.version==1:
		# The old northern gate was the end of the original release.
		state.merge({"chapter":0,"trial":false,"seals":0,"flasks":0,"gifts":[],"rescued":0,"bells_rung":0,"play_time":0.0,"battle_time":0.0},true)
	if state.version<3:
		state.merge({"ore":0,"gear":[0,0,0],"vaults":[0,0,0,0,0,0]},true)
	var legacy: bool = state.version<4
	if legacy:
		state.loot = {}
		state.shop = {"chest":-1}
	if state.version<5:
		if not legacy and state.get("loot") is Dictionary:
			state.loot.merge({"drafts":[],"lessons":0})
		if not state.get("items") is Array or not state.get("shop") is Dictionary:
			return {}
		# Keep saved chest positions and translate paid directions to the compact layout.
		var old_index = state.shop.get("chest",-1)
		var kept: Array[Dictionary] = []
		state.shop.chest = -1
		for index in state.items.size():
			var old = state.items[index]
			if not old is Dictionary:
				return {}
			if old.get("kind") in ["coin","trap","ash"]:
				continue
			if index==old_index:
				state.shop.chest = kept.size()
			kept.append(old)
		state.items = kept
		state.version = VERSION
	for key in city.checkpoint:
		if not state.has(key) or typeof(state[key])!=typeof(city.checkpoint[key]):
			return {}
	if state.gear.size()!=3 or state.vaults.size()!=6 or state.ore not in range(19):
		return {}
	for rank in state.gear:
		if rank not in [0,1,2,3]:
			return {}
	for flags in state.vaults:
		if flags not in [0,1,2,3,7]:
			return {}
	if state.flasks not in range(4) or state.rescued not in range(16) or state.bells not in range(4):
		return {}
	if state.chapter not in range(city.Campaign.DISTRICTS.size()) or state.gifts.size()!=state.chapter:
		return {}
	for i in state.gifts.size():
		if state.gifts[i] not in [i*2,i*2+1]:
			return {}
	if not is_finite(state.play_time) or not is_finite(state.battle_time) or state.battle_time<0 or state.play_time<state.battle_time:
		return {}
	var packs: Array = city.Combat.WAVES if state.chapter==0 else city.Campaign.book(state.chapter)
	if state.seals<0 or state.seals>state.chapter:
		return {}
	if state.trial:
		if state.chapter==0 or state.bells!=3 or state.wave<packs.size():
			return {}
		packs.append_array(city.Campaign.trials(state.chapter))
	var layout: Array = city.field.items
	if state.chapter>0:
		var probe := Layout.new()
		probe.city = city
		city.OuterMaps.populate(probe,state.chapter)
		layout = probe.items
		probe.free()
	elif city.chapter!=0 or city.hall.inside:
		layout = city.fresh.items
	if state.wave<0 or state.wave>=packs.size() or state.slots.size()!=5:
		return {}
	if state.items.size()!=layout.size() or state.selected not in range(5):
		return {}
	if state.roster.size()!=packs[state.wave][2].size() or state.player_hp not in range(1,(8 if 1 in state.gifts else 6)+state.gear[1]):
		return {}
	if state.undead.size()!=state.roster.size() or (state.roster.max()==0 and state.wave<packs.size()-1):
		return {}
	for i in state.roster.size():
		var hp = state.roster[i]
		if not hp is int or hp<0 or hp>packs[state.wave][2][i][1] or not state.undead[i] is bool:
			return {}
	if state.weapon not in range(4) or not state.player.is_finite() or not Rect2(Vector2.ONE,Vector2(city.MAP_SIZE)-Vector2(2,2)).has_point(state.player):
		return {}
	if state.chapter==0 and city.chapter==0 and not city.hall.inside and city._blocked(state.player,0.10):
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
		if not item is Dictionary or item.get("kind")!=layout[i].kind or item.get("rank")!=layout[i].rank:
			return {}
		if not item.get("active") is bool or not item.get("pos") is Vector2 or not item.pos.is_finite():
			return {}
		item.erase("reward")
	if legacy:
		_migrate_collection(city,state)
	if not city.Loot.valid(state.loot,state.slots):
		return {}
	var chest = state.shop.get("chest")
	if not chest is int or chest< -1 or chest>=state.items.size():
		return {}
	if chest>=0 and (state.items[chest].kind!="chest" or not state.items[chest].active):
		return {}
	return state


# v1–3 persisted the equipped hand, but no archive or direct rescue history.
# Never count paid rescues as feats or roll old victories a second time.
static func _migrate_collection(city: Node,state: Dictionary) -> void:
	var loot = city.Loot.new()
	var seed_value := hash([state.chapter,state.wave,state.kills,state.slots[0].catalog_id,state.player])
	loot.start(city,state.slots[0].catalog_id,seed_value)
	for card in state.slots:
		if not card:
			continue
		if card.catalog_id not in loot.owned:
			loot.owned.append(card.catalog_id)
			loot.seen.append(card.catalog_id)
		if card.rank==4:
			loot.legend_id = card.catalog_id
	for item in state.items:
		if item.kind=="chest" and not item.active:
			loot.first_chest = false
	loot.boss_done = state.trial or state.roster.max()==0
	if state.chapter<=3:
		loot.feats.record.bells = mini(12,state.bells_rung+state.bells)
	elif state.chapter==4:
		loot.feats.record.bells = mini(12,state.bells_rung)
	var attempts := maxi(0,state.chapter-1)+int(state.trial and state.roster.max()==0)
	if state.seals==attempts:
		loot.feats.record.trials = (1<<mini(4,attempts))-1
	state.loot = loot.snapshot()
