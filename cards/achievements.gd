extends RefCounted

# A district, seal, rescue or bridge occupies a fixed bit. Replaying the same
# site cannot advance a second objective. Only the current crossing is transient.
const Terrain = preload("res://district_terrain.gd")
const OLD_TOWN := [Rect2i(25,8,5,2), Rect2i(22,21,7,3), Rect2i(25,34,5,2)]
const TARGETS := [3,4,4]
const LIMITS := {
	"attuned":63, "direct":511, "crossed":0x7f3f07, "bells":12, "trials":15,
	"evaded":63, "victories":63, "interrupt":1, "mirror":1, "shock":1
}
var record := {}
var bridge := -1
var bank := 0
var last_tile := Vector2i(-1,-1)


func _init() -> void:
	restore({})


func snapshot() -> Dictionary:
	return record.duplicate()


static func valid(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	for key in LIMITS:
		var count = value.get(key)
		if not count is int or count<0 or count>LIMITS[key]:
			return false
	return (value.crossed & ~LIMITS.crossed)==0


func restore(value: Variant) -> void:
	bridge = -1
	bank = 0
	record = {}
	var ok := valid(value)
	for key in LIMITS:
		record[key] = value[key] if ok else 0


func attune(c: Node, seal: int) -> void:
	if c.chapter<3 and seal in [1,2]:
		record.attuned |= seal << (2*c.chapter)


func rescue(c: Node) -> void:
	if c.chapter in [1,2,3] and not c.loot.direct.is_empty():
		record.direct |= 1 << (3*(c.chapter-1)+c.loot.direct.back())


func bell(c: Node) -> void:
	if c.chapter<4:
		record.bells = mini(12,c.bells_rung+c.field.bells)


func trial_win(c: Node) -> void:
	if c.chapter in [1,2,3,4] and c.in_trial and c.practice_id==0:
		record.trials |= 1 << (c.chapter-1)


func _main_boss(c: Node) -> bool:
	return c.practice_id==0 and not c.in_trial and not c.hall.inside and c.fight.arts.boss>=0


func interrupt(c: Node) -> void:
	if _main_boss(c) and c.chapter==0:
		record.interrupt = 1


func perfect(c: Node, shock: bool) -> void:
	if not _main_boss(c) or c.fight.arts.phase!=2 or c.fight.members[c.fight.arts.boss].hp<=0:
		return
	record.evaded |= 1 << c.chapter
	if shock and c.chapter==4:
		record.shock = 1


# The feat is pending until the last escort falls. Death restores all flags
# together, including those from an interrupted second phase.
func boss_win(c: Node, flawless: bool) -> void:
	if not _main_boss(c):
		return
	record.victories |= 1 << c.chapter
	if c.chapter==2 and flawless:
		record.mirror = 1


func _bank(tile: Vector2i, span: Rect2i, horizontal: bool) -> int:
	if horizontal and tile.y>=span.position.y and tile.y<span.end.y:
		return -1 if tile.x<span.position.x else 1
	if not horizontal and tile.x>=span.position.x and tile.x<span.end.x:
		return -1 if tile.y<span.position.y else 1
	return 0


func tick(c: Node) -> void:
	if c.chapter>=3 or c.hall.inside or c.practice_id!=0:
		return
	var before := Vector2i(c.previous_player.floor())
	var now := Vector2i(c.player.floor())
	# Movement cards reset previous_player when they teleport. Do not join
	# partial walks on opposite ends of a bridge across such a jump.
	if bridge>=0 and before!=last_tile:
		bridge = -1
	last_tile = now
	if before==now:
		return
	# Moving straight to another bank with a teleport isn't a crossing.
	if c.previous_player.distance_squared_to(c.player)>1.01:
		bridge = -1
		return
	var spans: Array = OLD_TOWN if c.chapter==0 else Terrain.SPANS[c.chapter]
	for i in spans.size():
		var span: Rect2i = spans[i]
		if span.has_point(before)==span.has_point(now):
			continue
		var horizontal := span.size.x>span.size.y
		if span.size.x==span.size.y:
			horizontal = not c.landscape.is_water(span.position+Vector2i.LEFT)
		var index: int = c.chapter*8+i
		if span.has_point(now):
			bridge = index
			bank = _bank(before,span,horizontal)
		else:
			if bridge==index and bank!=0 and _bank(now,span,horizontal)==-bank:
				record.crossed |= 1 << index
			bridge = -1


func _count(bits: int) -> int:
	var total := 0
	while bits>0:
		total += 1
		bits &= bits-1
	return total


func _crossings(chapter: int) -> int:
	return mini(TARGETS[chapter],_count((record.crossed >> (chapter*8)) & 255))


func _seals(c: Node) -> int:
	var total := 0
	for flags in c.vaults:
		total += _count(flags & 3)
	return total


func _vaults(c: Node) -> int:
	var count := 0
	for i in 3:
		if c.vaults[i]==7 and ((record.attuned >> (2*i)) & 3)==3:
			count += 1
	return count


func unlocked(c: Node) -> Array:
	var ids := []
	if c.practice_id!=0:
		return ids
	var conditions := [
		_vaults(c)==3,
		record.direct==511,
		_crossings(0)==3 and _crossings(1)==4 and _crossings(2)==4,
		_seals(c)>=7, # At two per building this requires at least four interiors.
		record.mirror==1,
		record.bells==12 and _count(record.trials & 7)>=2,
		record.interrupt==1 and (record.trials & 3)==3,
		_count(record.evaded & record.victories)>=3,
		3 in c.gear and record.shock==1 and (record.victories & 16)!=0,
		record.trials==15 and c.rescued==15
	]
	for i in conditions.size():
		if conditions[i]:
			ids.append(321+i)
	return ids


func progress(c: Node, id: int) -> String:
	match id:
		321: return "공명 금고 %d/3  ·  공명 봉인 %d/6" % [_vaults(c),_count(record.attuned)]
		322: return "2~4장 직접 구조 %d/9팀" % _count(record.direct)
		323: return "1장 %d/3  ·  2장 %d/4  ·  3장 %d/4" % [_crossings(0),_crossings(1),_crossings(2)]
		324: return "실내 봉인 %d/7" % mini(7,_seals(c))
		325:
			if record.mirror==1:
				return "거울 사수 2단계 무피격 성공"
			return "기회 종료" if record.victories & 4 else "3장 거울 사수에게 도전"
		326: return "종 %d/12   ·   시련 %d/2" % [record.bells,mini(2,_count(record.trials & 7))]
		327: return "부활 차단 %d/1  ·  시련 %d/2" % [record.interrupt,_count(record.trials & 3)]
		328: return "완벽 회피 후 승리 %d/3" % mini(3,_count(record.evaded & record.victories))
		329: return "장비 +%d  ·  충격파 회피 %d/1" % [c.gear.max(),record.shock]
		330: return "인장 %d/4  ·  구조 %d/15팀" % [_count(record.trials),c.rescued]
	return ""


func warning(c: Node) -> String:
	var chapter: int = c.chapter
	if c.loot.legend_id!=0 or chapter==5:
		return ""
	var missing := PackedStringArray()
	var seals := _seals(c)
	var left := 2-_count(c.vaults[chapter] & 3)
	var resonant := _count((record.attuned >> (2*chapter)) & 3)
	if chapter<3 and _vaults(c)==chapter and c.vaults[chapter]!=7 and left+resonant==2:
		missing.append("공명 금고")
	elif left>0 and seals+2*(5-chapter)<7 and seals+2*(5-chapter)+left>=7:
		missing.append("봉인")
	if chapter<3 and _crossings(chapter)<TARGETS[chapter]:
		var possible := true
		for i in chapter:
			possible = possible and _crossings(i)==TARGETS[i]
		if possible:
			missing.append("다리 %d/%d" % [_crossings(chapter),TARGETS[chapter]])
	# Warn only while one of the three trial achievements is still possible.
	var trials_left := mini(3,4-chapter)
	var needed := 2-_count(record.trials & 7)
	var bells: bool = chapter<4 and c.bells_rung==chapter*3 and trials_left>=needed
	var trial := false
	if chapter>0 and (record.trials & (1 << (chapter-1)))==0:
		var prior := (1 << (chapter-1))-1
		var all_done: bool = (record.trials & prior)==prior
		trial = (bells and trials_left==needed) or (all_done and (
			(chapter<=2 and record.interrupt==1) or c.rescued==3*chapter))
	if c.field.bells<3 and (bells or trial):
		missing.append("종")
	if trial:
		missing.append("시련")
	return "" if missing.is_empty() else "떠나면 놓치는 조건   ·   "+", ".join(missing)
