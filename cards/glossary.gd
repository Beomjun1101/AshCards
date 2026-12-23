extends RefCounted

# Explain the same ordered actions that DistrictField.run executes. Include
# immediate vs. next-hit damage so a conditional strike isn't a flat bonus.
const Field = preload("res://district_field.gd")
const EFFECTS := {
	"light": "1초 동안 내 주위를 밝힌다",
	"citymap": "도시 지도에 발견한 물건과 적을 표시한다",
	"recall": "저장한 귀환점으로 돌아간다",
	"longjump": "정면으로 멀리 도약한다",
	"barrier": "앞을 막아 적의 접근과 공격을 차단한다",
	"disarm": "적의 공격을 끊고 잠시 무장을 해제한다",
	"pull": "적을 내 쪽으로 끌어당긴다",
	"purge": "주변의 물웅덩이와 잿불, 덫을 없앤다",
	"magnet": "주변 동전을 모두 줍는다",
	"sweep": "먼 곳의 동전까지 한꺼번에 줍는다",
	"splash": "잿불을 끄고 적을 밀어낸다",
	"shield": "다음 피해를 한 번 막는다",
	"heal": "체력을 1 회복한다",
	"fullheal": "체력을 모두 회복한다",
	"refresh": "다른 카드를 즉시 다시 쓸 수 있다",
	"haste": "이동 속도가 빨라진다",
	"veil": "모습을 숨겨 전투를 벗어난다",
	"clear": "짙은 안개를 걷어 낸다",
	"reveal": "숨어 있는 적의 위치를 드러낸다",
	"track": "적의 위치와 발자취를 표시한다",
	"slow": "적의 이동 속도를 크게 늦춘다",
	"freeze": "공격을 끊고 적을 잠시 얼린다",
	"stasis": "공격을 끊고 적을 오랫동안 멈춘다",
	"cleanse": "발목을 풀고 잠시 바닥의 위험을 피한다",
	"reverse": "적을 조금 전 위치로 되돌린다",
	"brake": "즉시 멈춰 미끄러짐을 막는다",
	"blink": "다음 피해를 피하며 뒤로 물러난다",
	"focus": "다음 공격의 피해가 1 늘어난다",
	"thorns": "근접 공격을 받을 때마다 피해 1을 돌려준다",
	"rescue": "사망 시 한 번 부활하고 보호막을 얻는다",
	"charge": "근접 피격 시 선택 카드를 다시 쓸 수 있다",
	"brand": "적에게 낙인을 찍어 다음 공격 피해 +2",
	"runheal": "잠시 달리면 체력을 1 회복한다",
	"parry": "근접 공격을 막고 적에게 기절과 피해 2를 준다",
	"rest": "잠시 멈춰 서면 체력을 1 회복한다",
	"high": "시야를 높이고 바닥의 위험을 피한다",
	"crouch": "몸을 낮춰 천천히 움직이며 기척을 줄인다",
	"zoom": "멀리 있는 풍경을 확대한다",
	"scan": "적의 체력과 공격 시점을 읽는다",
	"silence": "소리를 죽여 적의 감지 범위를 줄인다",
	"stride": "앞으로 움직일 때 더 빨라진다",
	"ward": "물웅덩이와 잿불, 덫을 무시한다",
	"bridge": "물웅덩이에서도 느려지지 않는다",
	"anchor": "밀려나지 않고 덫에 걸리지 않는다",
	"wallhide": "벽에 붙으면 적의 눈을 피한다",
	"wet": "적을 적셔 속도를 늦추고 감전을 유도한다",
	"root": "적의 발을 묶어 이동을 막는다",
	"burn": "불을 붙여 잠시 후 피해 1을 더 준다",
	"push": "적을 멀리 밀쳐 낸다",
	"close": "적의 코앞까지 파고든다",
	"gust": "돌풍으로 안개를 걷고 적을 밀친다",
	"stagger": "적을 잠깐 기절시킨다",
	"interrupt": "적의 공격을 끊으면 피해 1을 더 준다",
	"delay": "적의 다음 공격을 늦춘다",
	"flash": "섬광으로 눈을 멀게 해 공격을 끊는다",
	"bash": "적을 짧게 밀치고 공격을 끊는다",
	"shock": "젖었거나 가까운 적에게 감전 피해 +1",
	"echo": "잠시 후 한 번 더 때려 피해 1을 준다",
	"burst": "곧바로 한 번 더 때려 피해 1을 준다",
	"frenzy": "연이어 강타해 피해 2를 더 준다",
	"storm": "폭풍이 세 번에 걸쳐 피해를 1씩 준다",
	"triple": "두 번 더 연사해 피해를 1씩 준다",
	"ricochet": "벽에 튕긴 마법이 피해 1을 더 준다",
	"fireball": "적을 향해 타오르는 화염구를 쏜다",
	"instant": "적에게 즉시 피해를 준다",
}
const CONDITIONS := {
	"wallstrike": "적 뒤가 벽이면",
	"lowstrike": "젖거나 가까운 적",
	"revenge": "내가 다쳤으면",
	"farstrike": "적이 멀면",
	"ambush": "공격 준비 전이면",
	"pierce": "공격 직후나 낙인 시",
}


static func explain(action: String, combat: bool) -> String:
	var op := action.get_slice(":", 0)
	if CONDITIONS.has(op):
		if not combat:
			return EFFECTS.focus
		return CONDITIONS[op] + " +1, 그 외엔 다음 타격 +1"
	if not action.contains(":"):
		return EFFECTS[op]
	var key := action.get_slice(":", 1)
	var place: String = Field.NAMES[key]
	if key == "enemy":
		place = "적의 위치"
	# Korean direction particle uses 로 after both a vowel and final ㄹ.
	var last := (place.unicode_at(place.length() - 1) - 0xac00) % 28
	var toward := place + ("로" if last == 0 or last == 8 else "으로")
	var obj := place + ("를" if last == 0 else "을")
	match op:
		"ping": return place + " 방향과 거리를 알려 준다"
		"path": return place + "까지 가는 길을 그린다"
		"map": return "도시 지도에 " + place + " 방향을 표시한다"
		"mark": return obj + " 귀환점으로 저장한다"
		"swap": return obj + " 저장하고 이전 귀환점으로 간다"
		"warp": return place + " 쪽으로 순간 이동한다"
		"step": return toward + " 재빨리 한 걸음 옮긴다"
		"beacon": return place + "에 빛나는 표식을 남긴다"
		"lamp": return place + " 주변을 환하게 밝힌다"
		"lure": return "적을 " + toward + " 유인한다"
		"spring": return place + "에 체력 1을 채워 주는 샘을 만든다"
		"screen": return place + "에 몸을 숨기는 연막을 펼친다"
		"trap", "snare": return place + "에 적을 기절시키는 덫을 놓는다"
		"scorch": return place + "에 초당 피해 1을 주는 불길을 낸다"
		"take": return "가까운 " + obj + " 한 개 줍는다"
		"open": return "가까운 " + obj + " 무료로 연다"
		"disarm": return "가까운 " + obj + " 없앤다"
		"pull": return "가까운 " + obj + " 내 앞으로 끌어온다"
		"side": return "적을 " + toward + " 밀친다"
	push_error("Missing card description: " + action)
	return ""
