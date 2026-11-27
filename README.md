<div align="center">

# zynq-pong-axi

**A Pong game engine written in Verilog, running on the Zynq PL and connected to the PS through a custom AXI4-Lite IP**

![Vivado](https://img.shields.io/badge/Vivado-2025.1-2C5BB4?style=flat-square)
![Vitis](https://img.shields.io/badge/Vitis-2025.1-2C5BB4?style=flat-square)
![Board](https://img.shields.io/badge/Zybo_Z7--20-Zynq--7020-1F7A4D?style=flat-square)
![HDL](https://img.shields.io/badge/Verilog-RTL-D9822B?style=flat-square)
![TB](https://img.shields.io/badge/Testbench-14%2F14_PASS-2EA44F?style=flat-square)

**English** · [한국어](README.ko.md)

[Architecture](#1-system-architecture) · [RTL Hierarchy](#2-rtl-hierarchy) · [Register Map](#3-register-map) · [CDC](#4-cdc-design) · [Verification](#5-verification) · [Build & Run](#6-build--run)

<br>

<img src="DOC/demo.gif" width="440">

<sub>Running on the board (PC viewer) · <a href="DOC/demo.mp4">HD mp4</a></sub>

<br><br>

| **14** | **14 / 14** | **100 ↔ 25 MHz** | **7** | **59.5 Hz** |
|:---:|:---:|:---:|:---:|:---:|
| RTL modules | TB PASS | clock-domain CDC | AXI registers | game frame rate |

</div>

<br>

## Overview

All game rules — state, movement, collision and score — are handled by **RTL in the PL**.
The PS reads the game state over AXI and streams it to a PC over UART, where a Python viewer draws the screen.

| What I built | Details |
|---|---|
| **RTL** | Game engine + AXI4-Lite slave, 14 modules |
| **CDC** | 2-FF, pulse stretching and toggle handshake, chosen per signal type |
| **TB** | One self-checking testbench per module, all run from a single TCL script |
| **SoC** | IP packaging, block design, XDC, Vitis C application, PC viewer |

<br>

## 1. System Architecture

Inside one Zynq chip, the **PS (ARM) handles control and communication** and the **PL (FPGA) computes the game**.
The red `pong_ip` block is the custom RTL; everything else is connected with Vivado IP.

<p align="center"><img src="DOC/soc_block_en.png" width="780"></p>

| Block | Role |
|---|---|
| PS | Accesses pong_ip registers via `M_AXI_GP0`, talks to the PC over UART1 (MIO 48/49) |
| SmartConnect | Connects the PS AXI master to the pong_ip slave |
| clk_wiz | `FCLK_CLK0` 100 MHz → 25 MHz game clock |
| Processor System Reset | One per clock domain; the 25 MHz reset is released after `locked` |
| pong_ip | `0x43C0_0000` (4K); the three buttons go straight into the PL |

> The project started with HDMI output, but the monitor did not recognize the signal, so display moved to the PC side.
> The PL only computes the game state; display is handled by the PS, UART and PC.

<br>

## 2. RTL Hierarchy

The game part of `pong_ip` (`game_core_top`) is split into three stages: **input → rules → output**.
`input_stage` brings buttons and AXI control signals into the 25 MHz domain,
`game_engine` applies the Pong rules once per frame,
and `status_out` packs the results and hands them to the PS side.

<p align="center"><img src="DOC/core_hierarchy_en.png" width="700"></p>

<details>
<summary><b>Module details</b></summary>

```
pong_ip
├── axi_lite_slave            100 MHz · AXI4-Lite registers · CDC receive side
└── game_core_top              25 MHz
    ├── input_stage
    │   ├── btn_sync ×6       3 buttons + 3 CTRL bits · 2-FF + edge detect
    │   ├── cfg_sync          4-bit CONFIG · toggle CDC · level → speed
    │   └── tick_gen          25 MHz / 420,000 → 59.5 Hz enable pulse
    ├── game_engine
    │   ├── game_fsm          OVER ⇄ PLAY · start / pause / soft_reset / miss / win
    │   ├── paddle_ctrl       moves on button level · clamped to 0 ~ 416
    │   ├── ball_ctrl         position + direction · bounces on collision
    │   ├── collision_detect  wall / paddle hit, miss (combinational)
    │   └── score_counter     +1 per paddle hit · win at 99
    └── status_out            latches 48 bits per frame + toggle
```

</details>

`tick_gen` does not divide the clock; it only produces a **one-cycle enable pulse**.
All game logic runs on a single 25 MHz clock and updates once per frame.

<br>

## 3. Register Map

Base `0x43C0_0000`

| Offset | Name | R/W | Bits |
|:---:|---|:---:|---|
| `0x00` | CTRL | R/W | `[0]` start · `[1]` pause · `[2]` soft_reset |
| `0x04` | STATUS | R | `[1:0]` state — 0 OVER, 1 PLAY |
| `0x08` | SCORE | R | `[15:0]` score |
| `0x0C` | ID | R | `0x504F4E47` — "PONG" |
| `0x10` | BUILD_ID | R | build parameter |
| `0x14` | CONFIG | R/W | `[1:0]` ball · `[3:2]` paddle — 0:1px 1:5px 2:10px |
| `0x18` | POS | R | `[9:0]` ball_x · `[19:10]` ball_y · `[29:20]` paddle_y |

POS packs all three coordinates from the same frame into one word, so a single read is always consistent.

<br>

## 4. CDC Design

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

| Direction | Signal | Method |
|:---:|---|---|
| 100 → 25 | start, soft_reset | Stretched to 16 cycles at 100 MHz → 2-FF → edge detect |
| 100 → 25 | pause | Level → 2-FF |
| 100 → 25 | CONFIG 4 bits | Data held stable, only a 1-bit toggle is synchronized, then captured at once |
| 25 → 100 | 48-bit status | Data latched every frame + toggle, captured at once on the receive side |
| ext → 25 | 3 buttons | 2-FF → level / edge |

Synchronizing each bit of a bus with its own 2-FF can mix old and new values, because each bit may settle on a different cycle.
For multi-bit data, the value is **held stable first and only a single toggle bit is synchronized**.
The two clocks are separated in the XDC with `set_clock_groups -asynchronous`.

<br>

## 5. Verification

Each module has its own testbench that compares against expected values and prints `[PASS]` / `[FAIL]`.

| Stage | Testbench | What it checks |
|---|---|---|
| Input | `tb_tick_gen` · `tb_btn_sync` · `tb_cfg_sync` · `tb_input_stage` | frame period, sync latency, toggle CDC |
| Engine | `tb_fsm` · `tb_paddle` · `tb_ball` · `tb_collision` · `tb_score` · `tb_game_engine` | state transitions, movement range, bounce, score |
| Output | `tb_status_out` | per-frame latch + toggle |
| Top | `tb_game` · `tb_axi_lite` · `tb_pong_ip` | AXI read/write, start through scoring |

<details>
<summary><b>Simulation results</b></summary>

```
[PASS] tb_tick_gen        [PASS] tb_collision
[PASS] tb_btn_sync        [PASS] tb_score
[PASS] tb_cfg_sync        [PASS] tb_game_engine
[PASS] tb_input_stage     [PASS] tb_status_out
[PASS] tb_fsm             [PASS] tb_game
[PASS] tb_paddle          [PASS] tb_axi_lite
[PASS] tb_ball            [PASS] tb_pong_ip
```

The top-level testbenches shrink `TICK_MAX` with `defparam` to keep simulation time short.

</details>

<br>

## 6. Build & Run

<details>
<summary><b>① Simulation</b></summary>

From the repository root, in Vivado Tcl mode:

```tcl
source TCL/main.tcl
```

`elab.tcl` checks the RTL, then `run_sim.tcl` runs all 14 testbenches in order.

</details>

<details>
<summary><b>② Hardware (Vivado)</b></summary>

1. Create a project (Board: Zybo Z7-20) and add `IP/` under Settings → IP Repository
2. In the Tcl Console, `source TCL/design_1_bd.tcl` → Create HDL Wrapper
3. Add `XDC/zybo_z7_20.xdc` → Generate Bitstream
4. Export Hardware (include bitstream) → `.xsa`

</details>

<details>
<summary><b>③ Software (Vitis)</b></summary>

1. Create a platform from the XSA (standalone, ps7_cortexa9_0)
2. Create an application → add `SW/main.c` → Build
3. Set the board's JP5 jumper to **JTAG** and Run

</details>

<details>
<summary><b>④ PC Viewer</b></summary>

Close any serial terminal first.

```
pip install pyserial pygame
python PY/pong_viewer.py COM3
```

| Input | Action |
|:---:|---|
| `S` · BTN2 | start |
| BTN0 · BTN1 | paddle up · down |
| `P` | pause |
| `R` | reset |
| `1` `2` `3` | ball speed |

</details>

<br>

## 7. Repository Layout

| Folder | Contents |
|---|---|
| `RTL/` | `axi/` · `core/{input, engine, output}/` · `top/` — 14 Verilog files |
| `TB/` | 14 per-module testbenches |
| `TCL/` | `main.tcl` → `elab.tcl` + `run_sim.tcl`, block design `design_1_bd.tcl` |
| `IP/` | packaged `pong_ip` |
| `XDC/` | button pins, clock groups |
| `SW/` | Vitis standalone `main.c` |
| `PY/` | `pong_viewer.py` |
| `DOC/` | diagrams, demo video |

<br>

## 8. Issues Along the Way

| Issue | Cause · Fix |
|---|---|
| HDMI monitor not detected | Moved output to UART + PC viewer, removed rgb2dvi |
| Board only ran the factory demo | JP5 was on QSPI → set to JTAG |
| `Cannot halt processor core` | Same cause; the demo was holding the core |
| pong_ip assigned to `0x4000_0000` | Changed to `0x43C0_0000` in the Address Editor |
| Methodology TIMING-4 / 27 | Duplicate clock definition when a PS clock feeds clk_wiz; same period, no effect |
| Simulation did not stop after `$finish` | Set `xsim.simulate.runtime` to `all` and removed `run all` |
