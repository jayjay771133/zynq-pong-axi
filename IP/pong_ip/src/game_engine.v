//==============================================================
// game_engine : 2단계 게임 엔진 (25MHz 도메인)
//   - Pong 규칙 처리. leaf 5개를 연결만 함 (로직 없음)
//   - game_fsm         : 제어부 (OVER / PLAY, play, init)
//   - paddle_ctrl      : 데이터부 (패들 위치)
//   - ball_ctrl        : 데이터부 (공 위치, 방향)
//   - collision_detect : 판정부 (flip, hit, miss)
//   - score_counter    : 판정부 (점수, win)
//   - 내부에서만 쓰는 신호 : play, init, dir_x, dir_y, flip_x, flip_y, hit, miss, win
//
//   game_fsm ── play, init ──→ paddle_ctrl, ball_ctrl, collision_detect, score_counter
//   paddle_ctrl ── paddle_y ──→ collision_detect
//   ball_ctrl   ── ball_x/y, dir ──→ collision_detect ── flip_x/y ──→ ball_ctrl
//   collision_detect ── hit ──→ score_counter ── win ──→ game_fsm
//   collision_detect ── miss ──────────────────────────→ game_fsm
//==============================================================
`timescale 1ns/1ps

module game_engine (clk, rst_n,
                    frame_tick, btn_up, btn_down, start, pause, soft_reset,
                    ball_speed, paddle_speed,
                    state, score, ball_x, ball_y, paddle_y);

input         clk;
input         rst_n;
input         frame_tick;
input         btn_up;
input         btn_down;
input         start;
input         pause;
input         soft_reset;
input  [3:0]  ball_speed;
input  [3:0]  paddle_speed;
output [1:0]  state;
output [15:0] score;
output [9:0]  ball_x;
output [9:0]  ball_y;
output [9:0]  paddle_y;

wire          clk;
wire          rst_n;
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

wire          play;
wire          init;
wire          dir_x;
wire          dir_y;
wire          flip_x;
wire          flip_y;
wire          hit;
wire          miss;
wire          win;

game_fsm u_fsm (.clk(clk), .rst_n(rst_n),
                .start(start), .pause(pause), .soft_reset(soft_reset),
                .miss(miss), .win(win),
                .state(state), .play(play), .init(init));

paddle_ctrl u_paddle (.clk(clk), .rst_n(rst_n),
                      .frame_tick(frame_tick), .play(play), .init(init),
                      .btn_up(btn_up), .btn_down(btn_down),
                      .speed(paddle_speed), .paddle_y(paddle_y));

ball_ctrl u_ball (.clk(clk), .rst_n(rst_n),
                  .frame_tick(frame_tick), .play(play), .init(init),
                  .flip_x(flip_x), .flip_y(flip_y),
                  .speed_x(ball_speed), .speed_y(ball_speed),
                  .ball_x(ball_x), .ball_y(ball_y), .dir_x(dir_x), .dir_y(dir_y));

collision_detect u_collision (.frame_tick(frame_tick), .play(play),
                              .ball_x(ball_x), .ball_y(ball_y),
                              .dir_x(dir_x), .dir_y(dir_y), .paddle_y(paddle_y),
                              .speed_x(ball_speed), .speed_y(ball_speed),
                              .flip_x(flip_x), .flip_y(flip_y), .hit(hit), .miss(miss));

score_counter u_score (.clk(clk), .rst_n(rst_n),
                       .init(init), .hit(hit),
                       .score(score), .win(win));

endmodule
