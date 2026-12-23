extends RefCounted

# Card identity is always the catalog ID. The hand and the journal are views of
# the journey's collection, never a source of rolls.
const Ranks = preload("res://cards/card_ranks.gd")
const RARE := [
	[201,204,216,218,220,231,233,235,238,243],
	[206,208,210,211,212,213,214,215,217,226],
	[202,203,205,207,209,225,241,242,244,252],
	[246,248,249,250,256,257,258,259,260,273],
	[222,229,230,251,253,261,262,263,264,265],
	[232,234,237,245,266,267,268,269,270,275],
	[219,221,223,224,227,228,236,239,240,247,254,255,271,272,274]
]
const EPIC := [
	[281,302],
	[279,283],
	[284,288],
	[277,293],
	[287,303],
	[286,294],
	[280,296],
	[297,299],
	[298,300],
	[276,282],
	[278,301],
	[285,291],
	[289,295],
	[292,304],
	[290,305]
]
const UNIQUE := [
	[306,312],
	[307,314],
	[310,317,319],
	[313,315],
	[308,309,311],
	[316,318,320]
]
const LEGEND := [
	"장서관·밀수 창고·렌즈 공방에서 두 봉인 모두 카드로 공명시킨 뒤 수호대를 이기고 금고 3곳을 개방한다.",
	"2~4장에서 매 장 주민 3팀을 모두 직접 구출한다. 호위대 고용은 제외한다.",
	"1장 다리 3곳과 2장 잔교 4곳, 3장 다리 4곳을 각각 끝에서 끝까지 건넌다. 같은 다리는 한 번만 센다.",
	"서로 다른 실내 4곳을 탐험하며 봉인 7개를 해제한다. 한 건물에 봉인은 2개씩 있다.",
	"유리 공방에서 거울 사수의 2단계에 진입한 뒤 피해를 받지 않고 보스전을 끝낸다. 2단계 진입 전에 처치하면 제외한다.",
	"1~4장의 종을 모두 울리고 2~4장의 종의 시련 중 서로 다른 두 곳에서 7연전을 완주한다.",
	"1장 종지기의 부활 주문을 직접 차단하고 2장과 3장의 종의 시련을 모두 완주한다.",
	"서로 다른 지역 보스 3명의 2단계에서 각각 완벽 회피 후 해당 전투에 승리한다. 시험용 보스와 시련의 재등장은 제외한다.",
	"장비 하나를 +3으로 강화하고 5장 용광로 기사의 2단계 안쪽 충격파를 한 번 완벽 회피한 뒤 보스전을 끝낸다.",
	"2~5장 시련 인장 4개를 모으고 6장 마지막 등불까지 총 15팀 구조를 마친다. 이 조건은 호위대 고용도 인정한다."
]
const QUESTS := [
	"소금 창고",
	"좌초한 바지선",
	"바닷바람 여관",
	"견습공의 신호",
	"반쪽 거울",
	"빛 없는 나루",
	"약초상들의 뜰",
	"장미의 울타리",
	"씨앗을 지키는 이들",
	"돌아가지 않는 풍차",
	"화약고의 잔불",
	"투구를 벗은 병사들",
	"버려진 역마차",
	"왕실 기록실",
	"마지막 등불"
]
const BOSSES := [
	"마지막 종지기",
	"닻을 끄는 자",
	"거울 사수",
	"가시의 미망인",
	"용광로 기사",
	"재의 섭정"
]
const REGIONS := [
	"잿물강 구시가",
	"염전 부두",
	"유리 공방",
	"가시 정원",
	"잿불 성채",
	"황혼 왕도"
]

const EPIC_CHANCE := [0,25,60,100]
const UNIQUE_CHANCE := [30,60,100]
const KEYS := ["run_seed","owned","seen","first_chest","common_misses","rare_misses",
	"unique_misses","direct","epic_roll","epic_claimed","unique_ready","unique_claimed",
	"boss_done","phase_two","phase_hit","legend_id","defeated","drafts","lessons"]
const Achievements = preload("res://cards/achievements.gd")

var city: Node
var feats := Achievements.new()
var run_seed := 0
var owned := []
var seen := []
var common_misses := 0
var rare_misses := 0
var unique_misses := 0
var first_chest := true
var direct := []
var epic_roll := 1
var epic_claimed := false
var unique_ready := false
var unique_claimed := false
var boss_done := false
var phase_two := false
var phase_hit := false
var legend_id := 0
var defeated := {}
var drafts := []
# Tutorial flags are shared across checkpoints. 4 = arranged, 8 = picked.
var lessons := 0
var receipt := ""
var receipt_time := 0.0


func start(world: Node, starter: int, seed_value := randi()) -> void:
	city = world
	run_seed = seed_value
	drafts = []
	lessons = 0
	owned = [starter]
	if starter not in seen:
		seen.append(starter)
	first_chest = true
	common_misses = 0
	rare_misses = 0
	unique_misses = 0
	legend_id = 0
	feats.restore({})
	enter_district()


func enter_district() -> void:
	epic_roll = _rng("epic").randi_range(1,100)
	direct.clear()
	epic_claimed = false
	unique_ready = false
	unique_claimed = false
	boss_done = false
	phase_two = false
	phase_hit = false
	defeated.clear()
	receipt_time = 0.0


# A killed enemy or an opened chest keeps the same die and candidate order
# after a checkpoint reload, regardless of unrelated combat or audio RNG.
func _rng(key: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run_seed,city.chapter,key])
	return rng


func _draw(pool: Array, rng: RandomNumberGenerator) -> int:
	var eligible := []
	for id in pool:
		if id not in owned and not drafts.any(func(row): return id in row):
			eligible.append(id)
	return 0 if eligible.is_empty() else eligible[rng.randi_range(0,eligible.size()-1)]


func _acquire(id: int) -> bool:
	if id==0 or id in owned:
		return false
	var card = city.library.by_id(id)
	if not card:
		return false
	owned.append(id)
	if id not in seen:
		seen.append(id)
	var where := "보관함"
	for i in 5:
		if not city.loadout.card_at(i) and city.loadout.equip(i,card):
			where = "%d번 장착" % (i+1)
			if not city.in_combat and city.active_cast_slot<0:
				city.selected_slot = i
			city.card_arm.queue_redraw()
			break
	receipt = "%s   %s   ·   %s" % [Ranks.INFO[card.rank].label,card.title,where]
	receipt_time = 4.2
	return true


func defeat(m: Dictionary) -> void:
	if city.practice_id>0 or m.undead or m.kind==2 or m.elite>0:
		return
	var wave: int = city.fight.wave
	var vault: int = city.hall.current if city.hall.inside else 0
	var key := "enemy/%d/%d/%d" % [vault,wave,city.fight.members.find(m)]
	if defeated.has(key):
		return
	defeated[key] = true
	var rng := _rng(key)
	var first: bool = city.chapter==0 and wave==0 and vault==0
	if not first and common_misses<49 and rng.randi_range(1,100)>2:
		common_misses += 1
		return
	if _acquire(_draw(range(1,201),rng)):
		common_misses = 0
		city.sound.cue("chest")


# Each offer has a partner for the current hand and two ways to pivot.
func offer() -> void:
	var rng := _rng("offer/%d" % city.fight.wave)
	var pool := range(1,201)
	var choices := []
	var groups := []
	var hand := []
	for i in 5:
		var card = city.loadout.card_at(i)
		if card:
			hand.append(city.Links.group(card))
	while choices.size()<3:
		var id := _draw(pool,rng)
		if not id:
			break
		pool.erase(id)
		var family: int = city.Links.style(city.library.Battle.PLANS[id]) >> 1
		if family in groups or (choices.is_empty() and family not in hand):
			continue
		choices.append(id)
		groups.append(family)
	if choices.size()==3:
		drafts.append(choices)


func choose(id: int) -> bool:
	if not city.can_collect() or drafts.is_empty() or id not in drafts[0] or not _acquire(id):
		return false
	drafts.pop_front()
	lessons |= 8
	city._save_checkpoint()
	return true


func chest(index: int, remote: bool) -> void:
	var rng := _rng("chest/%d" % index)
	var hit := first_chest or rare_misses>=5 or rng.randi_range(1,100)<=15
	first_chest = false
	if hit:
		var local: int = city.chapter
		var pool: int = local if rng.randi_range(1,100)<=75 else 6
		var id := _draw(RARE[pool],rng)
		if id==0:
			id = _draw(RARE[local if pool==6 else 6],rng)
		if _acquire(id):
			rare_misses = 0
			return
	rare_misses = mini(5,rare_misses+1)
	var coins := 4 if remote else 2
	city.field.coins += coins
	city.fight.earned += coins
	city.field.tell("보물함   ·   동전 +%d   ·   %s" % [coins,"다음 레어 확정" if rare_misses==5 else "레어까지 최대 %d개" % (6-rare_misses)])


func rescue(site: int) -> void:
	var quest := int(site/3)-1
	if quest in direct or quest not in range(3) or city.chapter==0 or city.in_trial:
		return
	direct.append(quest)
	feats.rescue(city)
	var result := "구조 성공   ·   체력 회복"
	if not epic_claimed:
		result += "   ·   V 에픽 선택" if not options(2).is_empty() else "   ·   에픽 누적 %d%%" % EPIC_CHANCE[direct.size()]
	city.field.tell(result,3.6)


func boss_win() -> void:
	if city.in_trial or city.practice_id>0 or city.hall.inside or boss_done:
		return
	boss_done = true
	var flawless := phase_two and not phase_hit
	feats.boss_win(city,flawless)
	var chance: int = mini(100,UNIQUE_CHANCE[unique_misses]+(20 if flawless else 0))
	unique_ready = _rng("boss").randi_range(1,100)<=chance
	unique_misses = 0 if unique_ready else mini(2,unique_misses+1)
	var result := "V 유니크 선택" if unique_ready else "다음 유니크 %d%%" % UNIQUE_CHANCE[unique_misses]
	city.field.tell("별철 +1   ·   "+("2단계 무피격   ·   " if flawless else "")+result,4.5)


func options(rank: int) -> Array:
	var pool := []
	match rank:
		2:
			if city.chapter>0 and not epic_claimed and epic_roll<=EPIC_CHANCE[direct.size()]:
				for index in direct:
					pool.append_array(EPIC[(city.chapter-1)*3+index])
		3:
			if unique_ready and not unique_claimed:
				pool.append_array(UNIQUE[city.chapter])
		4:
			if legend_id==0:
				pool.append_array(feats.unlocked(city))
	return pool.filter(func(id): return id not in owned)


func awaiting_choice() -> bool:
	return not options(2).is_empty() or not options(3).is_empty()


func claim(id: int) -> bool:
	var card = city.library.by_id(id)
	if not city.can_collect() or not card or id not in options(card.rank) or not _acquire(id):
		return false
	match card.rank:
		2: epic_claimed = true
		3:
			unique_ready = false
			unique_claimed = true
		4: legend_id = id
	city._save_checkpoint()
	return true


func equip(id: int, slot: int) -> bool:
	if not city.can_collect() or not (city.shop.visible or city.at_gate() or city.collection.editing()) or id not in owned or slot not in range(5):
		return false
	var card = city.library.by_id(id)
	for i in 5:
		if city.loadout.card_at(i)==card:
			return swap_slots(i,slot)
	if not city.loadout.equip(slot,card):
		return false
	lessons |= 4
	city.selected_slot = slot
	city.card_arm.queue_redraw()
	receipt_time = 0.0
	city._save_checkpoint()
	return true


func swap_slots(a: int,b: int) -> bool:
	var other = city.loadout.card_at(b)
	if a==b or not other:
		return false
	var hand = city.loadout
	var card = hand.card_at(a)
	hand.equip(a,null)
	hand.equip(b,card)
	hand.equip(a,other)
	var wait: float = city.cooldowns[a]
	city.cooldowns[a] = city.cooldowns[b]
	city.cooldowns[b] = wait
	city.selected_slot = b
	lessons |= 4
	city.card_arm.queue_redraw()
	city._save_checkpoint()
	return true


func snapshot() -> Dictionary:
	var values := {"feats":feats.snapshot()}
	for key in KEYS:
		values[key] = get(key)
	return values.duplicate(true)


func restore(state: Dictionary) -> void:
	var values := state.duplicate(true)
	var journal := seen
	for key in KEYS:
		set(key,values[key])
	for id in journal:
		if id not in seen:
			seen.append(id)
	feats.restore(values.feats)
	receipt_time = 0.0


static func valid(state: Dictionary, slots: Array) -> bool:
	if not state.get("drafts") is Array or state.drafts.size()>3 or not state.get("lessons") is int:
		return false
	var reserved := {}
	for row in state.drafts:
		if not row is Array or row.size()!=3:
			return false
		for id in row:
			if not id is int or id<1 or id>200 or reserved.has(id):
				return false
			reserved[id] = true
	for key in ["run_seed","common_misses","rare_misses","unique_misses","epic_roll","legend_id"]:
		if not state.get(key) is int:
			return false
	for key in ["first_chest","epic_claimed","unique_ready","unique_claimed","boss_done","phase_two","phase_hit"]:
		if not state.get(key) is bool:
			return false
	if not Achievements.valid(state.get("feats")) or not state.get("defeated") is Dictionary:
		return false
	if state.common_misses not in range(50) or state.rare_misses not in range(6) or state.unique_misses not in range(3) or state.epic_roll not in range(1,101):
		return false
	for key in ["seen","owned","direct"]:
		if not state.get(key) is Array:
			return false
		var ids := {}
		var minimum := 0 if key=="direct" else 1
		var maximum := 2 if key=="direct" else 330
		for id in state[key]:
			if not id is int or ids.has(id) or id<minimum or id>maximum:
				return false
			ids[id] = true
	for card in slots:
		if card and card.catalog_id not in state.owned:
			return false
	for id in state.owned:
		if id not in state.seen or reserved.has(id):
			return false
	return state.legend_id==0 or (state.legend_id in range(321,331) and state.legend_id in state.owned)
