extends RefCounted

const Maps = preload("res://outer_maps.gd")
const DISTRICTS := ["잿물강 구시가","염전 부두","유리 공방","가시 정원","잿불 성채","황혼 왕도"]
const GATES := ["북문","염전 수문","유리 나루","덩굴 아치","황동 성문","새벽의 제단"]
const LORDS := ["마지막 종지기","닻을 끄는 자","거울 사수","가시의 미망인","용광로 기사","재의 섭정"]
const ACCOUNT := [
	"죽은 자를 부르는 종이 멎었다. 강 건너에 불빛이 보인다.",
	"묶여 있던 배가 떠난다. 등대의 유리는 모두 깨져 있다.",
	"깨진 렌즈에 왕궁의 정원이 비친다. 검은 뿌리가 꿈틀댄다.",
	"뿌리 아래서 쇳물이 흐른다. 성채에서 강을 태우고 있다.",
	"식은 갑옷 안에는 아무도 없다. 왕도의 종이 홀로 울린다."
]
const TASKS := [
	"종지기를 쓰러뜨리고 북문에 도달하라.",
	"부두의 쇠사슬을 풀고 피난선을 띄워라.",
	"거울 사수가 지키는 등대의 렌즈를 되찾아라.",
	"미망인의 가시덩굴을 넘어 불길의 근원을 찾아라.",
	"강을 불태우는 용광로를 멈춰라.",
	"재의 섭정을 몰아내고 새벽의 제단에 불을 밝혀라."
]
# A pair of keepsakes at each crossing. One choice lasts through the whole run.
const GIFTS := [
	["강철 깃","기본 공격 피해가 1 증가한다."],["조개 부적","최대 체력이 2 증가하고 즉시 회복한다."],
	["감긴 태엽","회피를 0.35초 더 자주 쓸 수 있다."],["어부의 매듭","새 무리를 만날 때 체력을 1 더 회복한다."],
	["금 간 렌즈","체력이 절반 이하인 적에게 카드 피해 +3."],["은빛 눈","완벽 회피 시 모든 카드 대기 시간을 2초 더 줄인다."],
	["녹슨 가시","근접 공격을 받으면 적에게 피해 3을 돌려준다."],["수액 병","적 셋을 처치할 때마다 체력을 1 회복한다."],
	["검은 심지","화염과 번개의 범위 피해가 90%로 오른다."],["재의 인장","전투 중 카드 재사용 시간이 1초 줄어든다."]
]
const STORIES := [
	[],
	[["소금 창고","소금 포대 사이에 짐꾼들이 숨었다. 창문에 화살이 박힌다."],
	 ["좌초한 바지선","얕은 여울에서 뱃사람들이 빈 양동이로 물을 퍼낸다."],
	 ["바닷바람 여관","빗장 뒤로 부둣가 사람들의 낮은 기도가 들린다."]],
	[["견습공의 신호","녹은 유리에 갇힌 견습공들이 벽을 세 번 두드렸다."],
	 ["반쪽 거울","장인들이 반사경으로 피난길을 비추다 발각됐다."],
	 ["빛 없는 나루","불 꺼진 등대 아래서 길 잃은 나룻배가 맴돈다."]],
	[["약초상들의 뜰","뿌리가 약초상들의 수레를 옥죈다. 어둠 속에서 발소리가 난다."],
	 ["장미의 울타리","길잡이들이 가시를 헤치고 있다. 뒤쪽은 무방비다."],
	 ["씨앗을 지키는 이들","사라진 꽃의 씨앗을 품은 정원사들이 포위됐다."]],
	[["돌아가지 않는 풍차","성채의 수문공들이 물길을 열려다 붙잡혔다."],
	 ["화약고의 잔불","갱도에 남은 광부들이 검은 연기 사이로 손을 흔든다."],
	 ["투구를 벗은 병사들","무기를 버린 수비대가 출구를 찾는다. 추격대가 보인다."]],
	[["버려진 역마차","다리가 부러진 마부를 두고 일행은 떠나지 못했다."],
	 ["왕실 기록실","서기관들이 죽은 자들의 이름을 필사하고 있다."],
	 ["마지막 등불","성벽에 몰린 사람들이 텅 빈 왕좌를 향해 손을 뻗는다."]]
]
const SUPPLIES := 22
# Site, encounter composition, and tactic. The last squad at sites 3/6/9 is optional.
# w warden, p polearm, d knife, a bow, s shield, n necromancer. A capital is a lord.
const ROUTES := [
	[],
	[
		["바람막이 둑","dda pa",""],
		["뱃사람의 골목","pdd daa","rush"],
		["소금 창고","ssa pdaa","banner"],
		["만조의 부두","www dpa","tide"],
		["작살잡이 초소","pap pda","volley"],
		["좌초한 바지선","wda ssda","tide"],
		["북쪽 어시장","dad pdwa","rush"],
		["그물 수선소","paa sdad","banner"],
		["바닷바람 여관","wsa ddd sapa","volley"],
		["창백한 조선소","spd wdaa","tide"],
		["썩은 밧줄","ppw aadd spd","rush"],
		["닻을 끄는 자","Pda",""]
	],
	[
		["깨진 거울길","aad adwa","volley"],
		["방울 유리 골목","dww sda","mirror"],
		["붉은 가마","sap adda","banner"],
		["빈 진열장","pwd wpaa","mirror"],
		["검은 창문","ssa apd","volley"],
		["은박 정제소","add pws apda","rush"],
		["납빛 회랑","aap paad","mirror"],
		["광학 길드","wda dwa apsd","banner"],
		["빛 없는 나루","sda sadd","tide"],
		["파편의 광장","wdd daaw","mirror"],
		["등대 수비대","pasa aad ppda","volley"],
		["거울 사수","Asd",""]
	],
	[
		["들장미 소로","wwd sdd","briar"],
		["말라붙은 우물","wpa ddda","rush"],
		["약초상들의 뜰","swa ppaw","briar"],
		["회색 온실","wad sddw","banner"],
		["수목의 무덤","pdw daaw","mirror"],
		["장미의 울타리","swp ddd awpw","briar"],
		["버섯 등불","add pwwa","volley"],
		["벌집 정원","wwwa ddsp","rush"],
		["종자 보관소","sdd apwa","banner"],
		["이끼 분수대","spsa wwd","tide"],
		["상복의 행렬","wwd asaw pdwd","briar"],
		["가시의 미망인","Wdda",""]
	],
	[
		["성벽의 파수꾼","psa psda","brimstone"],
		["고철 수레","sdp aadp","banner"],
		["수문공 막사","ppd wpsa","tide"],
		["풀무 광장","ssw dadp","brimstone"],
		["성벽 위 사수","ada ddap","volley"],
		["붕괴한 화약고","spa pdd ssaa","brimstone"],
		["무너진 방책","wwds sdda","rush"],
		["성채 감옥","ssap aad psd","mirror"],
		["탈영병의 계단","wsa psad","banner"],
		["시뻘건 물길","aadd sspw","tide"],
		["대장장이의 무덤","spp dwa ppaa","brimstone"],
		["용광로 기사","Spda",""]
	],
	[
		["무너진 개선문","wadp swwa","banner"],
		["까마귀 광장","sdad wpap","volley"],
		["잿더미 마구간","ddap sswa","rush"],
		["월식 대로","aap swdd ppaw","mirror"],
		["호위대의 맹세","spas spda","banner"],
		["불타는 기록실","pwa dawa ssap","brimstone"],
		["왕비의 연못","spd adwp","tide"],
		["적막의 행진","wwad ppsa","briar"],
		["빈 왕좌","pwwa sdsa awdp","mirror"],
		["재판관의 길","ssaa pwwa","volley"],
		["왕실 근위대","psaw ddda sspp","brimstone"],
		["재의 섭정","Nsap",""]
	]
]
const OFFSETS := [Vector2(0,0.2),Vector2(-0.82,-0.30),Vector2(0.80,-0.44),Vector2(0,-0.95)]
const CLASSES := {"w":0,"p":1,"n":2,"d":3,"a":4,"s":5}
const RULES := {
	"rush":"돌격대 · 홀로 남은 적이 빨라진다",
	"banner":"기수 생존 중 호위가 피해를 1 덜 받는다",
	"volley":"궁수가 화살을 두 갈래로 쏜다",
	"mirror":"거울 갑옷 · 기본 공격으로 먼저 깨뜨려라",
	"tide":"밀물 · 푸른 원에서 벗어나라",
	"briar":"가시 · 쓰러진 자리에서 물러나라",
	"brimstone":"낙화 · 불타는 지면을 피하라"
}


static func book(chapter: int) -> Array:
	var packs := []
	for i in 12:
		var row: Array = ROUTES[chapter][i]
		var units: PackedStringArray = row[1].split(" ")
		var at: Vector2 = Maps.ROUTES[chapter][i+1]
		var path: Vector2 = at-Maps.ROUTES[chapter][i]
		for j in units.size():
			var actors := []
			var rescue := (i+1) in [3,6,9] and j==units.size()-1
			for k in units[j].length():
				var code := units[j][k]
				var elite := code.to_lower()!=code
				var kind: int = CLASSES[code.to_lower()]
				var hp: int = [8,12,18,7,7,14][kind]+chapter*2+(2 if rescue else 0)
				if elite:
					hp = [0,54,63,76,86,108][chapter]
				var slot: Vector2 = OFFSETS[k]
				# Face the approach, switching flanks for reinforcements.
				var point := at+slot.rotated(path.angle()-PI/2+j*1.77)
				actors.append([kind,hp,point.x,point.y,chapter if elite else 0])
			var name: String = row[0]
			if rescue:
				name = "구출전 · "+name
			elif units.size()>1:
				name += "   %d" % (j+1)
			packs.append([chapter+2,name,actors,i+1,j,rescue,row[2]])
	return packs


static func clock(seconds: float) -> String:
	return "%02d:%02d" % [floori(seconds/60.0),floori(fmod(seconds,60.0))]


# Seven optional watches at the old arena, unlocked by the three local bells.
# The opener and nearer flanks change each round. Every duel has an empowered slot.
const TRIALS := ["","잠긴 닻의 노래","무너진 거울방","뿌리 아래의 밤","불침번의 서약","왕관의 그림자"]
const ECHOES := [
	[],
	["psdd banner","addp tide","aaps volley","Pddw rush","wwps briar","saap mirror","Papd tide"],
	["adap volley","sdsa mirror","pdds banner","Appd tide","asaw rush","paaw briar","Asap mirror"],
	["wdws briar","Pawd tide","ppww rush","Wasa banner","awad volley","sdsa mirror","Wwad briar"],
	["spsp brimstone","ppaa volley","Wddd briar","Ssad banner","asps mirror","Apwd rush","Spap brimstone"],
	["Pasa tide","Apsd mirror","Wawp briar","Sppd brimstone","pasa banner","aass volley","Nspa rush"]
]


static func trials(chapter: int) -> Array:
	var rounds := []
	var at: Vector2 = Maps.ROUTES[chapter][12]
	for j in ECHOES[chapter].size():
		var spec: PackedStringArray = ECHOES[chapter][j].split(" ")
		var actors := []
		for i in spec[0].length():
			var code := spec[0][i]
			var kind: int = CLASSES[code.to_lower()]
			var elite: int = [3,1,5,0,2,4][kind] if code.to_upper()==code else 0
			var hp: int = (49+chapter*6 if elite else [13,17,19,11,12,18][kind]+chapter*2)
			var offset: Vector2 = OFFSETS[i]
			var p := at+offset.rotated(j*2.22)
			actors.append([kind,hp,p.x,p.y,elite])
		rounds.append([chapter+2,"종의 시련   %d / 7" % (j+1),actors,13,j,false,spec[1]])
	return rounds
