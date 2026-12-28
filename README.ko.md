# Logic Pro용 MPC Studio 2 컨트롤 서피스

[English](README.md) · **한국어**

[![커피 한 잔 사주기](https://img.shields.io/badge/%E2%98%95_%EC%BB%A4%ED%94%BC_%ED%95%9C_%EC%9E%94_%EC%82%AC%EC%A3%BC%EA%B8%B0-orbitn.n3-FFDD00?labelColor=333)](https://buymeacoffee.com/orbitn.n3)

**Akai MPC Studio 2 (mk2)** 를 Logic Pro의 MIDI 컨트롤 서피스로 쓰게 해 주는 스크립트입니다. 재생과 녹음, 트랙, 볼륨과 팬, 확대/축소, 벨로시티 패드, 버튼 불빛과 화면까지 연결합니다. 따로 켜 둘 앱 없이 Logic이 직접 읽습니다.

![MPC 화면](tools/lcd_ko.png)

> **베타입니다.** MPC Studio 2 한 대와 Logic Pro 13.0, macOS 26에서만 직접 써 봤습니다. 문제가 있으면 [Issues](https://github.com/orbitn-n3/mpc-studio-2-logic-pro-control-surface/issues)에 알려 주세요.

## 패드로 샘플까지 자르고 싶다면: OrbitChop

**[OrbitChop](https://github.com/orbitn-n3/OrbitChop)** 은 이 스크립트와 함께 쓰도록 만든 무료 샘플러입니다. 음악을 들으면서 패드를 치면 치는 순간마다 잘립니다. 파형이 MPC 화면에 나오고, 조그 휠로 다듬고, Note Repeat와 16 Level도 MPC처럼 쓸 수 있습니다.

다른 기능에는 OrbitChop이 필요 없습니다. 설치하지 않으면 아래 표에서 OrbitChop이라고 적힌 기능만 쓸 수 없습니다.

## 설치

1. [Releases](https://github.com/orbitn-n3/mpc-studio-2-logic-pro-control-surface/releases)에서 `MPC-Studio-2-Control-Surface-0.9.3.pkg`를 내려받습니다.
2. 프로젝트를 저장하고 Logic Pro를 종료합니다.
3. 설치 파일을 엽니다. 아직 Apple 공증을 받지 않아 macOS가 막습니다. **시스템 설정 > 개인정보 보호 및 보안** 맨 아래에서 **그래도 열기**를 누르세요.
4. MPC를 연결하고 Logic Pro를 엽니다. Logic Pro > 컨트롤 서피스 > 설정에 **MPC Studio**가 자동으로 나타납니다.

MPC 소프트웨어(MPC 3, MPC Beats)는 같은 불빛을 제어하므로 함께 켜지 마세요.

**직접 복사하려면:** `MIDI Device Scripts/Akai Professional` 폴더를 `~/Music/Audio Music Apps/MIDI Device Scripts/`에 복사하고 Logic을 다시 시작합니다.

**제거:** `~/Music/Audio Music Apps/MIDI Device Scripts/Akai Professional/MPC Studio.device`를 휴지통에 버리고 Logic을 다시 시작합니다.

## 조작

### 버튼

| 버튼 | 기본 | Shift + |
|---|---|---|
| Play | 재생 | – |
| Play Start | 처음부터 재생 | 왼쪽 로케이터부터 재생 |
| Stop | 정지 | 처음으로 이동 |
| Rec | 녹음 | 플래시백 캡처(방금 연주한 것 되살리기) |
| Overdub | 사이클 | 오토펀치 |
| << / >> | 되감기 / 앞으로 | 이전 / 다음 마커 |
| < / > | 디비전 단위 이동 | 선택 리전 넛지 |
| Locate | 마커 생성 | 선택 영역으로 사이클 |
| TC On/Off | 메트로놈 | 카운트인 |
| Tap Tempo | 탭 템포 | 저지연 모드 |
| Undo | 실행 취소 | 다시 실행 |
| Copy | 리전 반복 | 복사 |
| Erase | 삭제 | OrbitChop 조각 삭제 |
| Quantize | 퀀타이즈 | 퀀타이즈 해제 |
| Note Repeat | (누르는 동안) OrbitChop 노트 리피트 | Logic 노트 리피트 |
| Sample Start / End | 왼쪽 / 오른쪽 로케이터 설정 | 펀치 인 / 아웃 설정 |
| Pad Mute | 선택 트랙 뮤트 | 선택 트랙 솔로 |
| Track Select | (누른 채 조그) 트랙 선택 | 녹음 활성화 |
| Automation R/W | 오토메이션 Read | 오토메이션 Touch |
| + / − | 다음 / 이전 트랙 | 다음 / 이전 패치 |
| Program Select | 악기 창 (누른 채 조그: 패드 음정) | 모든 플러그인 창 |
| Main | 믹서 | Smart Controls |
| Browse | 브라우저 | 인스펙터 |
| Mode | 피아노 롤 | 스텝 시퀀서 |
| Sample Select | OrbitChop 차핑 모드 | OrbitChop 녹음 |
| Tune | OrbitChop 재생/정지 | 오디오 트랙 편집기 |

### 조그 휠

| 조작 | 기능 |
|---|---|
| 돌리기 | 되감기 / 앞으로 |
| Shift + 돌리기 | 디비전 단위 이동 |
| Track Select + 돌리기 | 트랙 선택 |
| Zoom + 돌리기 | 가로 확대/축소 |
| Shift + Zoom + 돌리기 | 세로 확대/축소 |
| 누르기 | 화면 맞춤 (Shift: 재생/정지) |

### 패드 · 터치 스트립 (스크립트가 직접 처리)

- 패드 1~16 = C1(36)부터 반음 순서. 드럼 머신 디자이너 기본 배열과 같습니다.
- Pad Bank A/B/C/D: 16음씩 위로 이동. 뱅크마다 패드 색이 다릅니다.
- Full Level: 벨로시티 127 고정. 16 Level: 마지막에 친 음을 16단계 벨로시티로 연주(Shift와 함께 누르면 OrbitChop 16레벨 튠).
- 터치 스트립: 선택 트랙 볼륨. Touch Strip 버튼을 누를 때마다 볼륨 → 팬 → 센드 1 → 센드 2 순서로 바뀝니다.

### 화면

- 위쪽: 방금 누른 기능 이름과 상태(켜짐/꺼짐). 터치 스트립을 만지면 볼륨, 팬, 센드 값과 막대.
- 위쪽(OrbitChop을 쓰는 동안): 녹음 파형, 자른 자리, 지금 친 조각.
- 아래쪽: 패드 뱅크, FULL, 16, SHIFT, 터치 스트립이 조절하는 항목.

## 바꾸기

- Logic 안에서: Logic Pro > 컨트롤 서피스 > 컨트롤러 할당
- 스크립트에서: `config.lua`의 `MAP` 표. `keyCmd`는 Logic 키 명령 번호입니다(Logic Pro 13.0에서 확인). 새 버전을 설치하면 고친 파일은 `config.lua.previous`로 남습니다.

## 언어

화면은 한국어나 영어로 나옵니다. OrbitChop을 쓰면 그 언어를 따르고, 아니면 설치할 때 Mac의 언어를 따릅니다. 고정하려면 `config.lua`의 `LANGUAGE`를 `'ko'`나 `'en'`으로 바꾸세요.

## 테스트

```
lua tests/test.lua "MIDI Device Scripts/Akai Professional/MPC Studio.device/config.lua"
installer/build.sh          # 설치 파일을 dist/에 만듭니다
```

`LABEL` 표의 글자를 바꾼 뒤에는 `python3 tools/make_font.py "<config.lua 경로>"`를 실행합니다. 새 글자를 화면 글꼴에 추가하며, [D2Coding](https://github.com/naver/d2codingfont) 글꼴과 Pillow가 필요합니다.

하드웨어 번호 출처: [bcrowe306/MPC-Studio-Mk2-Midi-Sysex-Charts](https://github.com/bcrowe306/MPC-Studio-Mk2-Midi-Sysex-Charts)

## 후원

무료로 쓸 수 있습니다. 도움이 되었다면 [커피 한 잔 사주기 ☕](https://buymeacoffee.com/orbitn.n3)로 응원해 주세요.

## 라이선스

[GNU AGPL v3](LICENSE)를 따르는 자유 소프트웨어이며 보증은 없습니다. 글꼴 정보는 [THIRD_PARTY_NOTICES.txt](THIRD_PARTY_NOTICES.txt)에 있습니다.

Akai Professional, inMusic, Apple과 관계없는 프로그램입니다. Akai, MPC, Logic Pro는 각 회사의 상표이며, 호환되는 제품을 설명하는 데에만 썼습니다.
