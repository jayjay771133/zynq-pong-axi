//==============================================================
// game_core_top : 25MHz 게임 코어 TOP (세 단계 연결만, 로직 없음)
//   - AXI는 여기까지 안 들어옴. axi_lite_slave가 만든 일반 wire만 받음
//   - 1단계 input_stage : 버튼, AXI 제어, CONFIG를 25MHz 신호로 (CDC 입구)
//   - 2단계 game_engine : Pong 규칙 (fsm, paddle, ball, collision, score)
//   - 3단계 status_out  : 결과를 48비트로 묶어 100MHz 쪽으로 (CDC 보내는 쪽)
//
//   btn, axi_*, cfg_* ─→ input_stage ─→ game_engine ─→ status_out ─→ status_data, status_toggle
//                             │                            ▲
//                             └──────── frame_tick ────────┘
//==============================================================
`timescale 1ns/1ps

module game_core_top (clk, rst_n, btn,
                      axi_start, axi_pause, axi_soft_reset,
                      cfg_data, cfg_toggle,
                      status_data, status_toggle);

input         clk;
input         rst_n;
input  [2:0]  btn;
input         axi_start;
input         axi_pause;
input         axi_soft_reset;
input  [3:0]  cfg_data;
input         cfg_toggle;
output [47:0] status_data;
output        status_toggle;

wire          clk;
wire          rst_n;
wire   [2:0]  btn;
wire          axi_start;
wire          axi_pause;
wire          axi_soft_reset;
wire   [3:0]  cfg_data;
wire          cfg_toggle;
wire   [47:0] status_data;
wire          status_toggle;

wire          frame_tick;
wire          btn_up;
wire          btn_down;
wire          start;
wire          pause;
wire          soft_reset;
wire   [3:0]  ball_speed;
wire   [3:0]  paddle_speed;

wire   [1:0]  state;
wire   [15:0] score;
wire   [9:0]  ball_x;
wire   [9:0]  ball_y;
wire   [9:0]  paddle_y;

input_stage u_input (.clk(clk), .rst_n(rst_n),
                     .btn(btn), .axi_start(axi_start), .axi_pause(axi_pause),
                     .axi_soft_reset(axi_soft_reset),
                     .cfg_data(cfg_data), .cfg_toggle(cfg_toggle),
                     .frame_tick(frame_tick), .btn_up(btn_up), .btn_down(btn_down),
                     .start(start), .pause(pause), .soft_reset(soft_reset),
                     .ball_speed(ball_speed), .paddle_speed(paddle_speed));

game_engine u_engine (.clk(clk), .rst_n(rst_n),
                      .frame_tick(frame_tick), .btn_up(btn_up), .btn_down(btn_down),
                      .start(start), .pause(pause), .soft_reset(soft_reset),
                      .ball_speed(ball_speed), .paddle_speed(paddle_speed),
                      .state(state), .score(score),
                      .ball_x(ball_x), .ball_y(ball_y), .paddle_y(paddle_y));

status_out u_output (.clk(clk), .rst_n(rst_n), .frame_tick(frame_tick),
                     .state(state), .score(score),
                     .ball_x(ball_x), .ball_y(ball_y), .paddle_y(paddle_y),
                     .status_data(status_data), .status_toggle(status_toggle));

endmodule
