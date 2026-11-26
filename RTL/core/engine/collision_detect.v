//==============================================================
// collision_detect : 충돌 판정 (25MHz 도메인, 판정부, 조합 로직만)
//   - 클럭, FF 없음. 지금 위치와 방향을 보고 바로 판정
//   - "이번 프레임에 speed만큼 움직이면 경계를 넘는가"로 판정
//     (넘은 뒤에 판정하면 공이 벽 속으로 파고듦)
//   - flip_y : 위/아래 벽에 닿음        -> ball_ctrl이 y 방향 반전
//   - flip_x : 오른쪽 벽이나 패들에 닿음 -> ball_ctrl이 x 방향 반전
//   - hit    : 패들에 맞음 (frame_tick일 때만 1클럭) -> score_counter +1
//   - miss   : 패들을 지나 왼쪽 끝으로 감             -> game_fsm OVER
//
//   화면 640 x 480, 공 8 x 8, 패들 x 16 ~ 24, 높이 64
//==============================================================
`timescale 1ns/1ps

module collision_detect (frame_tick, play, ball_x, ball_y, dir_x, dir_y,
                         paddle_y, speed_x, speed_y,
                         flip_x, flip_y, hit, miss);

input        frame_tick;
input        play;
input  [9:0] ball_x;
input  [9:0] ball_y;
input        dir_x;
input        dir_y;
input  [9:0] paddle_y;
input  [3:0] speed_x;
input  [3:0] speed_y;
output       flip_x;
output       flip_y;
output       hit;
output       miss;

wire         frame_tick;
wire         play;
wire   [9:0] ball_x;
wire   [9:0] ball_y;
wire         dir_x;
wire         dir_y;
wire   [9:0] paddle_y;
wire   [3:0] speed_x;
wire   [3:0] speed_y;
wire         flip_x;
wire         flip_y;
wire         hit;
wire         miss;

localparam [10:0] SCREEN_W  = 11'd640;
localparam [10:0] SCREEN_H  = 11'd480;
localparam [10:0] BALL_SIZE = 11'd8;
localparam [10:0] PADDLE_X  = 11'd16;
localparam [10:0] PADDLE_W  = 11'd8;
localparam [10:0] PADDLE_H  = 11'd64;

wire  [10:0] sx;
wire  [10:0] sy;
wire  [10:0] ball_left;
wire  [10:0] ball_right;
wire  [10:0] ball_top;
wire  [10:0] ball_bottom;
wire  [10:0] paddle_top;
wire  [10:0] paddle_bottom;
wire  [10:0] paddle_right;

wire         going_right;
wire         going_left;
wire         going_down;
wire         going_up;

wire         hit_top;
wire         hit_bottom;
wire         hit_right;
wire         in_paddle_zone;
wire         overlap_y;
wire         hit_paddle;

assign sx            = {7'd0, speed_x};
assign sy            = {7'd0, speed_y};
assign ball_left     = {1'b0, ball_x};
assign ball_right    = {1'b0, ball_x} + BALL_SIZE;
assign ball_top      = {1'b0, ball_y};
assign ball_bottom   = {1'b0, ball_y} + BALL_SIZE;
assign paddle_top    = {1'b0, paddle_y};
assign paddle_bottom = {1'b0, paddle_y} + PADDLE_H;
assign paddle_right  = PADDLE_X + PADDLE_W;

assign going_right   = (dir_x == 1'b1) ? 1'b1 : 1'b0;
assign going_left    = (dir_x == 1'b0) ? 1'b1 : 1'b0;
assign going_down    = (dir_y == 1'b1) ? 1'b1 : 1'b0;
assign going_up      = (dir_y == 1'b0) ? 1'b1 : 1'b0;

assign hit_top        = (going_up    == 1'b1 && ball_top < sy)                  ? 1'b1 : 1'b0;
assign hit_bottom     = (going_down  == 1'b1 && ball_bottom + sy > SCREEN_H)    ? 1'b1 : 1'b0;
assign hit_right      = (going_right == 1'b1 && ball_right  + sx > SCREEN_W)    ? 1'b1 : 1'b0;

assign in_paddle_zone = (ball_left >= PADDLE_X && ball_left < paddle_right + sx)  ? 1'b1 : 1'b0;
assign overlap_y      = (ball_bottom > paddle_top && ball_top < paddle_bottom)    ? 1'b1 : 1'b0;
assign hit_paddle     = (going_left == 1'b1 && in_paddle_zone == 1'b1 && overlap_y == 1'b1) ? 1'b1 : 1'b0;

assign flip_x = (hit_right == 1'b1 || hit_paddle == 1'b1) ? 1'b1 : 1'b0;
assign flip_y = (hit_top   == 1'b1 || hit_bottom == 1'b1) ? 1'b1 : 1'b0;
assign hit    = (frame_tick == 1'b1 && play == 1'b1 && hit_paddle == 1'b1)     ? 1'b1 : 1'b0;
assign miss   = (play == 1'b1 && going_left == 1'b1 && ball_left < PADDLE_X)  ? 1'b1 : 1'b0;

endmodule
