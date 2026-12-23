extends RefCounted

# Neighbouring pairs are compatible in either order. The effect follows the
# first relevant action in the plan, not the ink colour of the illustration.
const NAMES := ["불꽃","서리","번개","돌풍","수호","생명","그림자","메아리"]
const COLORS := [Color("#ff9250"),Color("#8de8ff"),Color("#fff392"),Color("#a1e6d9"),
	Color("#9abaff"),Color("#90e997"),Color("#c299eb"),Color("#f6bea6")]
const BONUSES := ["피해 +2","회피 즉시 준비","체력 +1","다른 카드 대기 -1초"]
const TYPES := [
	["fireball","burn","scorch","light","lamp","brand"],
	["freeze","slow","wet","splash","bridge","stasis"],
	["storm","shock","flash","charge","interrupt","stagger","burst","triple","ricochet"],
	["push","pull","gust","side","step","stride","haste","close","high","longjump","warp","swap","blink"],
	["shield","parry","anchor","barrier","ward","thorns","brake","bash"],
	["heal","fullheal","spring","cleanse","rest","runheal","rescue","refresh","root","purge"],
	["veil","ambush","snare","trap","screen","silence","wallhide","disarm","crouch","delay"]
]

static func style(plan: Array) -> int:
	for i in range(1,plan.size()):
		var op: String = plan[i].get_slice(":",0)
		for group in TYPES.size():
			if op in TYPES[group]:
				return group
	return 7


static func group(card: Resource) -> int:
	return style(card.battle) >> 1


static func partners(city: Node, card: Resource, ready_only := false) -> String:
	var slots := PackedStringArray()
	for i in 5:
		if ready_only and city.cooldowns[i]>0:
			continue
		var other = city.loadout.card_at(i)
		if other and other!=card and group(other)==group(card):
			slots.append(str(i+1))
	return "·".join(slots)


var last: Resource
var remaining := 0.0
var note := ""
var flash := 0.0


func clear() -> void:
	last = null
	remaining = 0.0
	flash = 0.0


func tick(delta: float) -> void:
	remaining = maxf(0,remaining-delta)
	flash = maxf(0,flash-delta)


func cast(city: Node, card: Resource) -> int:
	var bonus := 0
	if remaining>0 and last!=card and group(last)==group(card):
		var kind := group(card)
		match kind:
			0: bonus = 2
			1: city.fight.dodge_cd = 0.0
			2: city.player_hp = mini(city.PLAYER_MAX_HP,city.player_hp+1)
			3:
				for i in 5:
					if i!=city.active_cast_slot:
						city.cooldowns[i] = maxf(0,city.cooldowns[i]-1.0)
		note = "연계 성공   ·   "+BONUSES[kind]
		flash = 1.2
		city.sound.cue("bell")
	last = card
	remaining = 4.0
	return bonus
