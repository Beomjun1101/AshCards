# 1인칭 도시와 카드 레퍼런스

- **Gloomwood**의 어두운 도시는 가까운 조명과 먼 진입 지점을 함께 보여 준다. 잿빛 도시에서는 앞쪽 가로등, 중간의 석조 아치, 먼 광장으로 거리 감각을 나눴다. [공식 스크린샷](https://store.steampowered.com/app/1150760/Gloomwood/)
- **HROT**는 실재 장소를 참고한 레벨과 해상도가 낮은 표면을 사용한다. 가까이 스치는 문틀과 창턱에는 두께를 주고, 먼 벽에서는 큰 면을 먼저 읽히게 했다. [공식 스크린샷과 설명](https://store.steampowered.com/app/824600/HROT/)
- **Dishonored 2** 제작진은 건축 자료를 조사해 이동할 수 있는 높이가 다른 도시를 만들었다. 교차로를 지상과 샛길 양쪽에서 알아볼 수 있도록 장면을 설계할 때 참고했다. [Arkane의 도시 제작 설명](https://bethesda.net/en-EU/news/dishonored-2-creating-karnaca)
- **에든버러 연립주택 기록 사진**의 아치, 중정, 돌길, 난간을 보고 시작 구역에 아치를 통과하는 폭과 정면 장식의 깊이를 따로 잡았다. [스코틀랜드 국립도서관 사진](https://commons.wikimedia.org/wiki/File:Backview_of_four_storey_tenement._(4617884247).jpg)
- **Friends vs Friends**는 1인칭 조작 중 카드가 화면에서 차지하는 면적을 비교할 때 활용했다. 이 프로젝트에서는 손 옆에서 카드를 고르고, 사용할 때 한 장의 앞면이 드러난다. [공식 스크린샷](https://store.steampowered.com/app/1785150/Friends_vs_Friends/)
- **카드를 집는 손**은 실제 사진에서 엄지가 앞면에 닿고 검지가 뒤를 받치는 위치를 확인했다. 화면에는 손목과 소매가 한 덩어리로 들어오게 했다. [카드 그립 사진](https://unsplash.com/photos/a-person-holding-a-playing-card-in-their-hand-mAIBbrE-JN0) · [1인칭으로 등불을 든 화면](https://steamcommunity.com/app/1150760)

## 픽셀 밀도와 표면

- **Dread Delusion**의 화면에서 단순한 큰 형태와 픽셀 단위 표면 무늬가 함께 읽히는 구도를 참고했다. 초기 3D 시제품에서는 벽돌, 회벽, 노면, 목재, 철판을 서로 다른 64×64 텍스처로 제작했다. [스팀 스크린샷](https://steamcommunity.com/app/1574240/screenshots/)
- 초기 시제품에서는 **Godot 표준 3D 재질 문서**의 월드 트라이플래너와 최근접 필터를 사용했다. 서로 다른 크기의 표면에서도 벽돌과 포석 간격을 일정하게 유지하고, 원경은 밉맵으로 정리한다. [Godot 3D 재질 문서](https://docs.godotengine.org/en/4.5/tutorials/3d/standard_material_3d.html)

## 픽셀 배경과 입체 오브젝트

- **Dread Delusion**과 **Lunacid**의 1인칭 화면을 보고, 저해상도 화면에서도 가까운 소품의 윗면과 옆면을 읽을 수 있도록 구분했다. 잿빛 도시의 집 정면은 픽셀 그림을 원근 투영하고, 가로등·통·순찰자는 돌려 볼 수 있는 입체 면을 같은 화면에 투영한다. [Dread Delusion](https://store.steampowered.com/app/1574240/Dread_Delusion/) · [Lunacid](https://store.steampowered.com/app/1745510/Lunacid/)
- **The Level Design Book**의 스케일 작업 방식에 따라 눈높이, 문, 사람, 가로등을 동일한 척도로 놓고 비교했다. 1칸을 3.2m로 놓으면 눈높이는 약 1.63m, 순찰자는 약 1.81m, 가로등은 약 2.78m, 현 버전에서 지붕까지의 높이는 약 6.1~10.8m다. [Level Design Book — Metrics](https://book.leveldesignbook.com/process/blockout/metrics)
- 배경과 입체 면의 픽셀 크기를 맞추려고 320×180 뷰포트에 함께 그린 뒤 최근접 필터로 확대한다. [Godot 뷰포트 문서](https://docs.godotengine.org/en/stable/tutorials/rendering/viewports.html)

## 움직임과 불꽃

- 바닥은 가까운 픽셀을 유지하고, 멀리 있는 포석은 밉맵과 거리색으로 묶어 화면이 움직일 때 고운 무늬가 깜박이는 현상을 줄였다. 카메라와 적은 물리 위치 사이를 보간하고, 걷는 동안의 흔들림은 별도로 부드럽게 줄인다. [Godot 보간 설명](https://docs.godotengine.org/en/stable/tutorials/physics/interpolation/physics_interpolation_introduction.html)
- **Wizordum**의 1인칭 주문에서 발사와 충돌을 따로 읽을 수 있는 구성에 주목했다. 타오르는 빛은 카드 앞면의 불씨, 앞으로 날아가는 화염구, 적에 닿는 순간의 불티로 이어진다. 탐험에서 같은 카드는 불씨가 주변 조명으로 퍼진다. [Wizordum 공식 게임 화면](https://store.steampowered.com/app/1715590/Wizordum/)

## 첫 지구의 입체 건축

- [모듈식 중세 도시 제작 사례](https://80.lv/articles/vertical-slice-building-a-medieval-city)를 참고해 외벽을 창턱, 아치, 처마, 발코니로 나눴다. 철문은 뒤쪽의 어두운 벽과 앞쪽의 쇠창살 사이에 공간이 있다.
- 건물은 같은 구조와 폭을 공유하는 집을 묶어 [MultiMesh](https://docs.godotengine.org/en/stable/classes/class_multimesh.html)로 그린다. 포석과 건물, 순찰자에 같은 거리 안개를 적용한 뒤 320×180 화면을 확대한다.

## 잿물강과 세 개의 다리

- [프라하 관광청의 카를교 기록](https://prague.eu/en/objevujte/charles-bridge-karluv-most)을 참고해 석교의 진입부와 석조 아치, 난간의 실루엣을 잡았다. 북쪽은 지붕이 있는 나무 통로로 만들고 남쪽은 낮은 널판과 밧줄을 놓아 안개 속에서도 구분할 수 있게 했다.

## 집단 전투와 소리

- [Fatshark의 적 설계 기록](https://forums.fatsharkgames.com/t/darktide-101-enemy-design-and-prototyping-dev-blog/98452)을 참고했다. 도적은 옆으로 파고들고 철갑 보초는 느리게 접근한다. 공격 준비 동작이 동시에 시작되지 않도록 간격을 뒀다.
- [PlayStation의 궁수 공격 예고 사례](https://www.playstation.com/en-us/editorial/ghost-of-tsushima-beginners-guide/)를 참고해 활을 당길 때와 화살을 놓을 때 서로 다른 소리를 낸다. 화면 밖 공격은 가장자리에도 표시한다.
- [Godot 오디오 스트림](https://docs.godotengine.org/en/4.6/tutorials/audio/audio_streams.html)과 [웹 재생 문서](https://docs.godotengine.org/en/4.6/tutorials/export/exporting_for_web.html#audio-playback)를 참고했다. 음악 세 곡은 Ogg 스트림으로 전환하고 짧은 효과음은 여러 채널에서 함께 재생한다. 이번에 추가한 음악과 녹음 효과음은 Sound로 생성해 게임용으로 편집했다.

## 북문 이후의 여정

- [게임 속 진행 속도와 완급](https://www.gamedeveloper.com/design/pacing-problems-in-game-design)을 참고해 지역마다 세 번씩 전투를 이어갈지 쉬어 갈지 선택하게 했다. 종을 찾아 여는 시련은 건너뛸 수 있다.
- [근접전의 적 설계](https://www.gamedeveloper.com/design/enemy-design-and-enemy-ai-for-melee-combat-systems)를 참고했다. 보스마다 공격 전에 다른 동작을 하고 바닥의 위험 표시와 실제 피격 범위는 같은 좌표에서 계산한다.
- [그단스크 항구의 기중기](https://nmm.pl/en/crane/historia-obiektu/)와 [메트로폴리탄 미술관의 장미창 도안](https://www.metmuseum.org/art/collection/search/17499)을 참고해 부두의 목조 설비와 길드 정면의 원형 창 형태를 잡았다.
