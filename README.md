# 잿빛 도시 · AshCards

잿빛 안개에 잠긴 도시를 탐험하는 1인칭 픽셀 RPG입니다. 한 번 쓴 카드는 계속 사용할 수 있습니다. 현재 플레이 가능한 카드 **타오르는 빛**은 탐험 중에는 주변을 밝히고 전투 중에는 적에게 화염구를 발사합니다.

## [브라우저에서 플레이](https://beomjun1101.github.io/AshCards/)

PC에서 화면을 클릭하면 마우스로 시점을 돌릴 수 있습니다. 마우스가 풀리면 다시 클릭하세요. 잠금이 지원되지 않으면 마우스 왼쪽 버튼을 누른 채 드래그하거나 Q와 E로 좌우를 돌릴 수 있습니다. 키보드와 마우스가 필요합니다.

## Godot으로 실행

Godot 4.6.1에서 `project.godot`을 열고 리소스 가져오기가 끝나면 F5를 누르세요.

| 키 | 동작 |
| --- | --- |
| WASD 또는 방향키 | 이동 |
| Shift + 이동 | 질주 |
| 마우스 | 시점 변경 |
| 1–5 | 해당 슬롯 카드 사용. 처음에는 1번만 장착 |
| Space | 선택한 카드 사용 |
| Esc 또는 Tab | 마우스 커서 잠금 전환 |
| R | 다시 시작 |

[카드 330종 설계 목록](design/card-catalog.md) · [그래픽 및 조작 참고 자료](design/references.md)

## 테스트

프로젝트 루트에서 다음 명령을 실행합니다. `godot`은 설치한 Godot 실행 파일 경로로 바꿀 수 있습니다.

```sh
godot --headless --editor --import
godot --headless --fixed-fps 60 --quit-after 30 --script res://tests/architecture.gd
godot --headless --fixed-fps 60 --quit-after 500 --script res://tests/gameplay.gd
```

두 테스트가 각각 `PASS`를 출력하는지 확인합니다. 프레임 성능은 그래픽 창이 필요한 별도 테스트로 측정합니다.

```sh
godot --disable-vsync --script res://tests/frame_bench.gd
```


## 사용한 소프트웨어와 글꼴

- [Godot Engine](https://godotengine.org/license/) · MIT
- [Galmuri11](https://github.com/quiple/galmuri) · [SIL Open Font License 1.1](art/fonts/Galmuri-OFL.txt)
