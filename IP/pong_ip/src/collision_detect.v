//==============================================================
// collision_detect : 충돌 판정 (조합 로직, 25MHz 도메인)
//   - "다음 프레임에 speed만큼 움직이면 넘어가는가"로 판정
//     -> 그래서 speed_x, speed_y가 입력으로 들어옴
//   - hit : 패들에 맞음 (frame_tick으로 1클럭만)
//   - miss: 패들 놓침 (공이 왼쪽 끝을 넘어감)
//==============================================================
`timescale 1ns/1ps


module collision_detect (frame_tick, play, ball_x, ball_y, dir_x, dir_y,
                         paddle_y, speed_x, speed_y,
                         flip_x, flip_y, hit, miss);

input        frame_tick, play;
input  [9:0] ball_x, ball_y, paddle_y;
input        dir_x, dir_y;
input  [3:0] speed_x, speed_y;
output       flip_x, flip_y, hit, miss;

wire         frame_tick, play, dir_x, dir_y;
wire   [9:0] ball_x, ball_y, paddle_y;
wire   [3:0] speed_x, speed_y;
wire         flip_x, flip_y, hit, miss;

localparam [10:0] SCREEN_W  = 11'd640;
localparam [10:0] SCREEN_H  = 11'd480;
localparam [10:0] BALL_SIZE = 11'd8;
localparam [10:0] PADDLE_X  = 11'd16;    // 패들 왼쪽 x
localparam [10:0] PADDLE_W  = 11'd8;
localparam [10:0] PADDLE_H  = 11'd64;

// ---- 모서리 좌표 (11비트 : 더해도 넘치지 않게) ----
wire [10:0] sx            = {7'd0, speed_x};
wire [10:0] sy            = {7'd0, speed_y};
wire [10:0] ball_left     = {1'b0, ball_x};
wire [10:0] ball_right    = {1'b0, ball_x} + BALL_SIZE;
wire [10:0] ball_top      = {1'b0, ball_y};
wire [10:0] ball_bottom   = {1'b0, ball_y} + BALL_SIZE;
wire [10:0] paddle_top    = {1'b0, paddle_y};
wire [10:0] paddle_bottom = {1'b0, paddle_y} + PADDLE_H;
wire [10:0] paddle_right  = PADDLE_X + PADDLE_W;

wire going_right = dir_x;
wire going_left  = !dir_x;
wire going_down  = dir_y;
wire going_up    = !dir_y;

// ---- 벽 ----
wire hit_top    = going_up    && (ball_top < sy);
wire hit_bottom = going_down  && (ball_bottom + sy > SCREEN_H);
wire hit_right  = going_right && (ball_right  + sx > SCREEN_W);

// ---- 패들 ----
wire in_paddle_zone = (ball_left >= PADDLE_X) && (ball_left < paddle_right + sx);
wire overlap_y      = (ball_bottom > paddle_top) && (ball_top < paddle_bottom);
wire hit_paddle     = going_left && in_paddle_zone && overlap_y;

// ---- 출력 ----
assign flip_x = hit_right || hit_paddle;
assign flip_y = hit_top   || hit_bottom;
assign hit    = frame_tick && play && hit_paddle;
assign miss   = play && going_left && (ball_left < PADDLE_X);

endmodule
