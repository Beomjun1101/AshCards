extends Control

const Links = preload("res://cards/resonance.gd")
const WALK := 1
const EXPLORE := 2
const ARRANGE := 4
const PICK := 8
const HIDDEN := 16
const ATTACK := 32

var city: Node
var font: Font
var recap := 0.0


func setup(owner_city: Node, typeface: Font) -> void:
	city = owner_city
	font = typeface
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(480,270)


func toggle() -> void:
	city.loot.lessons ^= HIDDEN
	recap = 6.0
	city.field.tell("길잡이 접음   ·   T 다시 보기" if city.loot.lessons & HIDDEN else "길잡이 켜짐   ·   Esc 조작법")
	if city.can_collect():
		city._save_checkpoint()


func lesson() -> Array:
	var steps: int = city.loot.lessons
	if steps & HIDDEN or city.hall.inside or city.in_trial or city.tracking!=0:
		return []
	if city.in_combat:
		if not steps & ATTACK:
			return ["첫 전투","적 조준 후 1~5 카드 사용"]
		if recap>0 or (city.chapter==0 and city.fight.wave<2):
			return ["공격과 회피","J 연사   ·   이동 + Space 회피"]
		return []
	if city.chapter_delay>0 or city.active_cast_slot>=0:
		return []
	if not city.loot.drafts.is_empty():
		return ["승리 보상","K로 세 장을 비교하고 내 덱에 넣을 한 장을 고르세요."]
	if city.chapter!=0 or city.fight.wave>2:
		if recap>0:
			return ["거리 조작","K 덱 편집   ·   Q로 교체 비교   ·   G 길 안내   ·   V 보상"]
		return []
	if not steps & WALK:
		return ["첫걸음","WASD로 이동하고 마우스나 Q · E로 둘러보세요."]
	if city.loot.first_chest and city.fight.wave==0 and city.player.distance_to(city.START)<3.8:
		return ["첫 레어 카드","출발 지점 오른쪽의 보물함에 다가가 F로 여세요."]
	if not steps & EXPLORE:
		for i in 5:
			var card = city.loadout.card_at(i)
			if card and card.explore.size()>1:
				return ["탐험   ·   카드는 사라지지 않아요","%d번을 눌러 %s 사용   ·   %s" % [i+1,card.title,card.explore[0]]]
	if not steps & ARRANGE and city.loadout.card_at(1):
		return ["덱 편집","K로 덱을 열고 장착한 카드를 골라 다른 번호와 바꿔 보세요."]
	if not steps & ATTACK:
		return ["첫 전투 준비","위쪽 방향 안내를 따라가세요. 적이 보이면 J로 공격하세요."]
	if steps & PICK and city.fight.wave==1:
		return ["카드 연계","K에서 연계 번호를 확인하고 전투 중 4초 안에 이어 쓰세요."]
	return []


func _draw() -> void:
	if not city or city.menu.visible or city.shop.visible or city.collection.visible or city.codex.visible or city.player_hp<=0 or city.won or city.practice_id:
		return
	var chain = city.links
	if city.in_combat and chain.flash>0:
		_panel("카드 연계",chain.note,Color("#f3cf8d"))
		return
	if city.in_combat and chain.remaining>0:
		var slots := Links.partners(city,chain.last,true)
		if slots:
			var style := Links.style(chain.last.battle)
			_panel("연계 가능   ·   %.1f초" % chain.remaining,"%s번   ·   %s" % [slots,Links.BONUSES[style>>1]],Links.COLORS[style])
			return
	if city.fire_effect>0 or city.explore_fx>0 or city.active_cast_slot>=0:
		return
	var hint := lesson()
	if hint:
		_panel(hint[0]+"     ·     T 접기",hint[1],Color("#e6bf82"))


func _panel(title: String, line: String, accent: Color) -> void:
	var width := clampf(font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x+20,158,317)
	draw_rect(Rect2(12,149,width,39),Color("#101218ec"))
	draw_rect(Rect2(12,149,2,39),accent)
	draw_string(font,Vector2(21,164),title,HORIZONTAL_ALIGNMENT_LEFT,-1,11,accent)
	draw_string(font,Vector2(21,180),line,HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color("#f4ecdc"))
