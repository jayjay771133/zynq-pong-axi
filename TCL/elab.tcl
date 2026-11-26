set rtl {
    RTL/core/input/tick_gen.v
    RTL/core/input/btn_sync.v
    RTL/core/input/cfg_sync.v
    RTL/core/input/input_stage.v
    RTL/core/engine/game_fsm.v
    RTL/core/engine/paddle_ctrl.v
    RTL/core/engine/ball_ctrl.v
    RTL/core/engine/collision_detect.v
    RTL/core/engine/score_counter.v
    RTL/core/engine/game_engine.v
    RTL/core/output/status_out.v
    RTL/core/game_core_top.v
    RTL/axi/axi_lite_slave.v
    RTL/top/pong_ip.v
}

read_verilog $rtl
synth_design -rtl -top pong_ip -part xc7z020clg400-1
close_design
