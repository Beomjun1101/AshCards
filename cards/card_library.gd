extends RefCounted

const CardData = preload("res://cards/card_data.gd")
const Explore = preload("res://cards/exploration_book.gd")
const Battle = preload("res://cards/combat_book.gd")
const Advanced = preload("res://cards/advanced_book.gd")
const CardFace = preload("res://cards/common_face.gd")

# Pigments only. Both abilities are indexed by the individual catalog ID.
const PALETTE := {
	"fire": Color("#ee9349"),
	"frost": Color("#98c4d1"),
	"echo": Color("#b79abe"),
	"veil": Color("#9997b6"),
	"dash": Color("#89b494"),
	"gust": Color("#83b6ac"),
	"guard": Color("#c9a46b"),
	"heal": Color("#cf7375"),
	"sight": Color("#dcbd88"),
	"spark": Color("#e2cb80"),
}

# Index 0 is unused. The remaining indices are stable common card IDs.
const COMMON := [
	[],
	# 1–10
	["타오르는 빛", "fire"],
	["서리 손길", "frost"],
	["메아리", "echo"],
	["짓눌린 등심지", "spark"],
	["굴뚝 재", "veil"],
	["숯점", "sight"],
	["불빛의 반사", "spark"],
	["유리 성에", "frost"],
	["마른 장작", "fire"],
	["황동 심지", "fire"],
	# 11–20
	["배수로의 흔적", "sight"],
	["이슬 방울", "frost"],
	["작은 소용돌이", "gust"],
	["소금 고리", "heal"],
	["비막", "guard"],
	["밀물의 냄새", "sight"],
	["개울 돌", "guard"],
	["물잔의 진동", "echo"],
	["기름막", "frost"],
	["갈라진 수통", "frost"],
	# 21–30
	["빨랫줄", "frost"],
	["버려진 난간", "guard"],
	["발뒤꿈치", "dash"],
	["먼 벽 짚기", "dash"],
	["낮은 몸", "dash"],
	["손목 균형", "guard"],
	["모퉁이 턴", "dash"],
	["수직 손잡이", "dash"],
	["구두 밑창", "veil"],
	["천천히 착지", "dash"],
	# 31–40
	["골목 바람", "gust"],
	["바람개비", "gust"],
	["문풍지", "veil"],
	["버들 바람", "gust"],
	["급정거", "guard"],
	["직선 질주", "dash"],
	["공중 돌개", "gust"],
	["연에 묶인 쪽지", "echo"],
	["뒤집힌 우산", "guard"],
	["계단 바람", "gust"],
	# 41–50
	["삼각 받침", "guard"],
	["벽돌 한 장", "guard"],
	["철판 접기", "guard"],
	["느슨한 못", "spark"],
	["낡은 미장", "spark"],
	["경첩 윤활", "veil"],
	["문고리 잡기", "guard"],
	["분필 봉합", "sight"],
	["고무 받침", "veil"],
	["철분 군것질", "spark"],
	# 51–60
	["낡은 쥐덫", "frost"],
	["천장 딸랑이", "echo"],
	["돌 하나", "spark"],
	["삑삑이", "echo"],
	["쪽지 던지기", "veil"],
	["바닥 노크", "echo"],
	["경보 끈", "echo"],
	["노랫가락", "echo"],
	["한 음 틀리기", "echo"],
	["고양이 발자국", "veil"],
	# 61–70
	["젖은 외투", "veil"],
	["창문 얼룩", "veil"],
	["문틈 천", "veil"],
	["주머니 모래", "gust"],
	["저녁빛", "guard"],
	["발자국 덮기", "veil"],
	["잘못 놓인 모자", "veil"],
	["몸 낮춘 광원", "fire"],
	["벽과 같은 천", "veil"],
	["고른 숨", "heal"],
	# 71–80
	["빨간 실", "sight"],
	["작은 곁눈", "sight"],
	["떠도는 나침반", "sight"],
	["부스러진 지도", "sight"],
	["보행자 표식", "sight"],
	["모퉁이 메모", "spark"],
	["철창 개수", "sight"],
	["창틀의 그림자", "veil"],
	["건물 번호표", "sight"],
	["모래시계 반눈금", "echo"],
	# 81–90
	["작은 붕대", "heal"],
	["씁쓸한 차", "heal"],
	["소금 사탕", "heal"],
	["무릎 덧댐", "guard"],
	["손가락 보호대", "guard"],
	["뜨거운 주머니", "heal"],
	["검은 연고", "heal"],
	["이마 물수건", "heal"],
	["긴 숨", "heal"],
	["무딘 통증", "heal"],
	# 91–100
	["마찰 방패", "guard"],
	["손등 튕김", "guard"],
	["얕은 참호", "guard"],
	["지붕 받치기", "guard"],
	["간격 유지", "guard"],
	["가죽 덮개", "guard"],
	["전등 호박", "spark"],
	["문설주 숨기", "veil"],
	["낮은 울타리", "guard"],
	["비옷 급정지", "frost"],
	# 101–110
	["칠 벗기기", "sight"],
	["물먹은 종이", "frost"],
	["깃 없는 깃대", "spark"],
	["빈 현판", "sight"],
	["빛바랜 유리열쇠", "sight"],
	["먹지 복사", "veil"],
	["기울어진 액자", "sight"],
	["근무 명찰", "sight"],
	["새긴 눈금", "sight"],
	["그을린 모서리", "fire"],
	# 111–120
	["작은 풀씨", "frost"],
	["빗물 꽃", "echo"],
	["가시 깃", "frost"],
	["담쟁이 매듭", "frost"],
	["잎그늘", "veil"],
	["나뭇잎 수신기", "sight"],
	["민들레 홀씨", "gust"],
	["갈대 묶음", "echo"],
	["빨간 이끼", "dash"],
	["돌쐐기 뿌리", "guard"],
	# 121–130
	["자잘한 불티", "fire"],
	["뜨거운 금속자", "fire"],
	["스침 불꽃", "fire"],
	["부채눈", "gust"],
	["냉각 발판", "frost"],
	["먼지의 무게", "frost"],
	["눈금 튀기기", "spark"],
	["조용한 정전기", "spark"],
	["부서진 얼음비", "frost"],
	["휜 소매바람", "gust"],
	# 131–140
	["우체함 열기", "frost"],
	["물레 구르기", "gust"],
	["잔돈 반환", "gust"],
	["멈춘 태엽", "frost"],
	["신호기의 금박", "spark"],
	["높이 조절편", "dash"],
	["사다리 걸쇠", "dash"],
	["슬쩍 넣는 고리", "frost"],
	["나사 간격", "sight"],
	["한 칸 후진", "gust"],
	# 141–150
	["잔향 주머니", "echo"],
	["잃어버린 성냥", "fire"],
	["시곗바늘 자국", "echo"],
	["어제의 노면", "sight"],
	["정지 사진", "frost"],
	["잠깐의 지연", "frost"],
	["망설인 발", "sight"],
	["시간표 찢기", "echo"],
	["반복되는 금", "echo"],
	["빈 주머니 표식", "sight"],
	# 151–160
	["먼지 털개", "gust"],
	["반사 띠", "spark"],
	["눈 감고 세 걸음", "dash"],
	["절반 전망", "sight"],
	["장식 손전등", "spark"],
	["손가락 그늘", "veil"],
	["나무 껍질 글씨", "sight"],
	["먼 소금빛", "spark"],
	["빈 병 관측", "sight"],
	["창문 표본", "sight"],
	# 161–170
	["낡은 벙어리장갑", "guard"],
	["금박 동전", "spark"],
	["두 칸짜리 밧줄", "dash"],
	["얇은 종이봉투", "veil"],
	["병뚜껑 방울", "echo"],
	["빈 의자", "guard"],
	["열린 서랍", "gust"],
	["찬 통로", "frost"],
	["울리는 전선", "spark"],
	["남겨 둔 의류", "veil"],
	# 171–180
	["돌기둥 분필선", "sight"],
	["축축한 신문", "gust"],
	["썩은 널빤지", "guard"],
	["남은 톱밥", "veil"],
	["찍힌 드럼통", "echo"],
	["반쪽 사다리", "dash"],
	["먼 곳의 종이꽃", "spark"],
	["흰 벽 긁기", "spark"],
	["빗물 홈", "frost"],
	["쉰 경적", "echo"],
	# 181–190
	["등불 받침", "fire"],
	["작은 검댕", "veil"],
	["이삿짐 표", "sight"],
	["넋두리 녹음", "echo"],
	["구겨진 장갑짝", "sight"],
	["굴러간 단추", "gust"],
	["초침 소리", "echo"],
	["검은 점멸", "veil"],
	["안쪽 고리", "sight"],
	["깊이 새긴 못", "spark"],
	# 191–200
	["마른 발자국", "dash"],
	["두 줄 전구", "spark"],
	["묶인 신발끈", "dash"],
	["옷핀 열기", "spark"],
	["밖의 의자 등받이", "guard"],
	["움직이는 그늘막", "gust"],
	["흩날린 목탄", "veil"],
	["돌아오는 바늘", "spark"],
	["다음 정류장", "heal"],
	["정리된 벽돌", "guard"],
]
const COMMON_COUNT := 200

const COUNT := 330
const STARTS := [1, 201, 276, 306, 321, COUNT + 1]

var _cache: Dictionary = {}


func by_id(id: int) -> CardData:
	if id < 1 or id > COUNT:
		return null
	if _cache.has(id):
		return _cache[id]
	var entry: Array = COMMON[id] if id <= COMMON_COUNT else Advanced.PLANS[id]
	var card := CardData.new()
	card.catalog_id = id
	card.title = entry[0]
	var key: String = entry[1]
	for rank in 5:
		if id < STARTS[rank + 1]:
			card.rank = rank
			break
	card.power = 2 + card.rank
	card.explore = Explore.PLANS[id] if id <= COMMON_COUNT else entry[2]
	card.battle = Battle.PLANS[id] if id <= COMMON_COUNT else entry[3]
	card.description = "%s / %s" % [card.explore[0], card.battle[0]]
	card.tint = PALETTE[key]
	card.face_art = CardFace.make(id, key, card.tint)
	_cache[id] = card
	return card


func draw_common(excluded: Array = []) -> CardData:
	return draw_rank(0, excluded)


func draw_rank(rank: int, excluded: Array = []) -> CardData:
	if rank < 0 or rank >= 5:
		return null
	var candidates: Array[int] = []
	for id in range(STARTS[rank], STARTS[rank + 1]):
		if not excluded.has(id):
			candidates.append(id)
	if candidates.is_empty():
		return null
	return by_id(candidates.pick_random())
