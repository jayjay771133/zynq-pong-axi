<div align="center">

# zynq-pong-axi

**Verilog로 설계한 Pong 게임 엔진을 Zynq PL에 올리고, AXI4-Lite 커스텀 IP로 PS와 연결한 프로젝트**

![Vivado](https://img.shields.io/badge/Vivado-2025.1-2C5BB4?style=flat-square)
![Vitis](https://img.shields.io/badge/Vitis-2025.1-2C5BB4?style=flat-square)
![Board](https://img.shields.io/badge/Zybo_Z7--20-Zynq--7020-1F7A4D?style=flat-square)
![HDL](https://img.shields.io/badge/Verilog-RTL-D9822B?style=flat-square)
![TB](https://img.shields.io/badge/Testbench-14%2F14_PASS-2EA44F?style=flat-square)

[English](README.md) · **한국어**

[시스템 구조](#1-시스템-구조) · [RTL 계층](#2-rtl-계층) · [레지스터 맵](#3-레지스터-맵) · [CDC](#4-cdc-설계) · [검증](#5-검증) · [실행](#6-실행-방법)

<br>

<img src="DOC/demo.gif" width="440">

<sub>보드에서 동작 중인 게임 (PC 뷰어) · <a href="DOC/demo.mp4">고화질 mp4</a></sub>

<br><br>

| **14** | **14 / 14** | **100 ↔ 25 MHz** | **7** | **59.5 Hz** |
|:---:|:---:|:---:|:---:|:---:|
| RTL 모듈 | TB PASS | 클럭 도메인 CDC | AXI 레지스터 | 게임 프레임 |

</div>

<br>

## 개요

게임 규칙(상태, 이동, 충돌, 점수)은 전부 **PL의 RTL**이 처리합니다.
PS는 AXI로 게임 상태를 읽어 UART로 PC에 보내고, PC의 Python 뷰어가 화면을 그립니다.


| 직접 만든 것 | 내용 |
|---|---|
| **RTL** | 게임 엔진 + AXI4-Lite 슬레이브, 14개 모듈 |
| **CDC** | 2-FF, 펄스 늘리기, toggle 방식을 신호 종류별로 적용 |
| **TB** | 모듈마다 self-checking TB, TCL 한 번으로 전체 실행 |
| **SoC** | IP 패키징, 블록 디자인, XDC, Vitis C, PC 뷰어 |

<br>

## 1. 시스템 구조

Zynq 칩 하나 안에서 **PS(ARM)는 제어와 통신**, **PL(FPGA)은 게임 계산**을 맡습니다.
빨간 영역의 `pong_ip`가 직접 설계한 부분이고, 나머지는 Vivado IP로 연결했습니다.

<p align="center"><img src="DOC/soc_block.png" width="780"></p>

| 블록 | 역할 |
|---|---|
| PS | `M_AXI_GP0`로 pong_ip 레지스터 접근, UART1(MIO 48/49)로 PC와 통신 |
| SmartConnect | PS의 AXI 마스터 → pong_ip 슬레이브 연결 |
| clk_wiz | `FCLK_CLK0` 100 MHz → 게임용 25 MHz |
| Processor System Reset | 도메인마다 1개, 25 MHz 쪽은 `locked` 이후 리셋 해제 |
| pong_ip | `0x43C0_0000` (4K), 버튼 3개는 PL에 직접 연결 |

> 처음에는 HDMI로 화면을 출력했지만 모니터 인식 문제로 표시 기능을 PC 쪽으로 옮겼습니다.
> PL은 게임 상태 계산만 맡고, 표시는 PS · UART · PC가 맡습니다.

<br>

## 2. RTL 계층

`pong_ip` 안의 게임 부분(`game_core_top`)은 **입력 → 판정 → 출력** 세 단계로 나눴습니다.
`input_stage`가 버튼과 AXI 제어 신호를 25 MHz로 받아 정리하고,
`game_engine`이 프레임마다 Pong 규칙을 계산하고,
`status_out`이 결과를 묶어 PS 쪽으로 넘깁니다.

<p align="center"><img src="DOC/core_hierarchy.png" width="700"></p>

<details>
<summary><b>모듈별 설명 보기</b></summary>

```
pong_ip
├── axi_lite_slave            100 MHz · AXI4-Lite 레지스터 · CDC 받는 쪽
└── game_core_top              25 MHz
    ├── input_stage
    │   ├── btn_sync ×6       버튼 3개 + CTRL 3비트 · 2-FF + 엣지 검출
    │   ├── cfg_sync          CONFIG 4비트 · toggle CDC · 단계 → 속도
    │   └── tick_gen          25 MHz / 420,000 → 59.5 Hz enable 펄스
    ├── game_engine
    │   ├── game_fsm          OVER ⇄ PLAY · start / pause / soft_reset / miss / win
    │   ├── paddle_ctrl       버튼 레벨로 이동 · 0 ~ 416 제한
    │   ├── ball_ctrl         위치 + 방향 · 충돌 결과로 반사
    │   ├── collision_detect  벽 · 패들 충돌, miss 판정 (조합 회로)
    │   └── score_counter     패들 hit마다 +1 · 99점이면 win
    └── status_out            프레임마다 48비트 고정 + toggle
```

</details>

`tick_gen`은 클럭을 나누지 않고 **1클럭 enable 펄스**만 만듭니다.
게임 로직은 25 MHz 하나로 돌고, 상태는 프레임마다 한 번 바뀝니다.

<br>

## 3. 레지스터 맵

Base `0x43C0_0000`

| Offset | Name | R/W | Bits |
|:---:|---|:---:|---|
| `0x00` | CTRL | R/W | `[0]` start · `[1]` pause · `[2]` soft_reset |
| `0x04` | STATUS | R | `[1:0]` state — 0 OVER, 1 PLAY |
| `0x08` | SCORE | R | `[15:0]` score |
| `0x0C` | ID | R | `0x504F4E47` — "PONG" |
| `0x10` | BUILD_ID | R | 빌드 parameter |
| `0x14` | CONFIG | R/W | `[1:0]` ball · `[3:2]` paddle — 0:1px 1:5px 2:10px |
| `0x18` | POS | R | `[9:0]` ball_x · `[19:10]` ball_y · `[29:20]` paddle_y |

POS는 같은 프레임의 좌표 3개를 한 워드에 묶어서, 한 번 읽으면 값이 서로 어긋나지 않습니다.

<br>

## 4. CDC 설계

```mermaid
flowchart LR
  subgraph A["100 MHz · axi_lite_slave"]
    CTRL["CTRL<br/>start · pause · soft_reset"]
    CFG["CONFIG 4bit<br/>+ toggle"]
    ST["STATUS · SCORE · POS"]
  end
  subgraph B["25 MHz · game_core_top"]
    BS["btn_sync<br/>2-FF + edge"]
    CS["cfg_sync<br/>toggle sync"]
    SO["status_out<br/>48bit + toggle"]
  end
  CTRL -- "16-clk pulse" --> BS
  CFG -- "data hold, toggle 2-FF" --> CS
  SO -- "data hold, toggle 2-FF" --> ST
```

| 방향 | 신호 | 방식 |
|:---:|---|---|
| 100 → 25 | start, soft_reset | 100 MHz에서 16클럭으로 늘린 펄스 → 2-FF → 엣지 검출 |
| 100 → 25 | pause | 레벨 → 2-FF |
| 100 → 25 | CONFIG 4비트 | 데이터는 고정, toggle 1비트만 동기화한 뒤 한 번에 저장 |
| 25 → 100 | 상태 48비트 | 프레임마다 데이터 고정 + toggle, 받는 쪽에서 한 번에 저장 |
| 외부 → 25 | 버튼 3개 | 2-FF → 레벨 / 엣지 |

여러 비트를 비트마다 2-FF로 받으면 도착 시점이 달라 값이 섞일 수 있습니다.
그래서 멀티비트는 **데이터를 먼저 고정하고 toggle 1비트만 동기화**했습니다.
XDC에서는 두 클럭을 `set_clock_groups -asynchronous`로 분리했습니다.

<br>

## 5. 검증

모듈마다 TB를 하나씩 두고 기대값과 비교해 `[PASS]` / `[FAIL]`을 출력합니다.

| 단계 | Testbench | 확인 내용 |
|---|---|---|
| Input | `tb_tick_gen` · `tb_btn_sync` · `tb_cfg_sync` · `tb_input_stage` | 프레임 주기, 동기화 지연, toggle CDC |
| Engine | `tb_fsm` · `tb_paddle` · `tb_ball` · `tb_collision` · `tb_score` · `tb_game_engine` | 상태 전이, 이동 범위, 반사, 점수 |
| Output | `tb_status_out` | 프레임 고정 + toggle |
| Top | `tb_game` · `tb_axi_lite` · `tb_pong_ip` | AXI 읽기/쓰기, 시작부터 점수까지 |

<details>
<summary><b>시뮬레이션 결과 보기</b></summary>

```
[PASS] tb_tick_gen        [PASS] tb_collision
[PASS] tb_btn_sync        [PASS] tb_score
[PASS] tb_cfg_sync        [PASS] tb_game_engine
[PASS] tb_input_stage     [PASS] tb_status_out
[PASS] tb_fsm             [PASS] tb_game
[PASS] tb_paddle          [PASS] tb_axi_lite
[PASS] tb_ball            [PASS] tb_pong_ip
```

Top TB는 `defparam`으로 `TICK_MAX`를 줄여 시뮬레이션 시간을 줄였습니다.

</details>

<br>

## 6. 실행 방법

<details>
<summary><b>① 시뮬레이션</b></summary>

저장소 루트에서 Vivado Tcl 모드로 실행합니다.

```tcl
source TCL/main.tcl
```

`elab.tcl`로 문법 검사 후 `run_sim.tcl`이 TB 14개를 차례로 돌립니다.

</details>

<details>
<summary><b>② 하드웨어 (Vivado)</b></summary>

1. 프로젝트 생성 (Board: Zybo Z7-20), Settings → IP Repository에 `IP/` 추가
2. Tcl Console에서 `source TCL/design_1_bd.tcl` → Create HDL Wrapper
3. `XDC/zybo_z7_20.xdc` 추가 → Generate Bitstream
4. Export Hardware (Include bitstream) → `.xsa`

</details>

<details>
<summary><b>③ 소프트웨어 (Vitis)</b></summary>

1. XSA로 Platform 생성 (standalone, ps7_cortexa9_0)
2. Application 생성 → `SW/main.c` 추가 → Build
3. 보드 JP5를 **JTAG**로 두고 Run

</details>

<details>
<summary><b>④ PC 뷰어</b></summary>

시리얼 터미널을 닫은 뒤 실행합니다.

```
pip install pyserial pygame
python PY/pong_viewer.py COM3
```

| 입력 | 동작 |
|:---:|---|
| `S` · BTN2 | 시작 |
| BTN0 · BTN1 | 패들 위 · 아래 |
| `P` | 일시정지 |
| `R` | 리셋 |
| `1` `2` `3` | 공 속도 |

</details>

<br>

## 7. 폴더 구성

| 폴더 | 내용 |
|---|---|
| `RTL/` | `axi/` · `core/{input, engine, output}/` · `top/` — Verilog 14개 |
| `TB/` | 모듈별 testbench 14개 |
| `TCL/` | `main.tcl` → `elab.tcl` + `run_sim.tcl`, 블록 디자인 `design_1_bd.tcl` |
| `IP/` | 패키징된 `pong_ip` |
| `XDC/` | 버튼 핀, 클럭 그룹 |
| `SW/` | Vitis standalone `main.c` |
| `PY/` | `pong_viewer.py` |
| `DOC/` | 다이어그램, 데모 영상 |

<br>

## 8. 진행하면서 겪은 문제

| 문제 | 원인 · 해결 |
|---|---|
| HDMI 모니터 인식 안 됨 | 출력을 UART + PC 뷰어로 변경, rgb2dvi 제거 |
| 보드에서 공장 데모만 실행 | JP5가 QSPI → JTAG로 변경 |
| `Cannot halt processor core` | 같은 원인, 데모가 코어를 점유 |
| pong_ip가 `0x4000_0000`에 배정 | Address Editor에서 `0x43C0_0000`으로 수정 |
| Methodology TIMING-4 / 27 | PS 클럭을 clk_wiz 입력으로 쓸 때 생기는 중복 정의, 주기가 같아 영향 없음 |
| `$finish` 후에도 시뮬레이션이 안 끝남 | `xsim.simulate.runtime`을 `all`로 설정하고 `run all` 제거 |
