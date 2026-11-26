//==============================================================
// ball_ctrl : 공 위치와 방향 (25MHz 도메인, 데이터부)
//   - dir = 1 : 오른쪽 / 아래,  dir = 0 : 왼쪽 / 위
//   - frame_tick && play 일 때만 speed 픽셀씩 이동 (1초에 약 60번)
//   - collision_detect가 flip_x / flip_y를 주면 그 축의 방향을 뒤집고 이동 (반사)
//   - 0 밑으로는 안 내려감 (왼쪽 / 위 끝에서 0에 붙임)
//   - init이 오면 화면 가운데 (316, 236), 오른쪽 아래 방향
//
//   flip_x ─→ new_dir_x ─┐
//   dir_x  ─┘            ├→ ball_x_next ─→ [ball_x FF]
//   ball_x, speed_x ─────┘                 [dir_x  FF]
//   (y도 같은 구조)
//==============================================================
`timescale 1ns/1ps

module ball_ctrl (clk, rst_n, frame_tick, play, init, flip_x, flip_y,
                  speed_x, speed_y, ball_x, ball_y, dir_x, dir_y);

input        clk;
input        rst_n;
input        frame_tick;
input        play;
input        init;
input        flip_x;
input        flip_y;
input  [3:0] speed_x;
input  [3:0] speed_y;
output [9:0] ball_x;
output [9:0] ball_y;
output       dir_x;
output       dir_y;

wire         clk;
wire         rst_n;
wire         frame_tick;
wire         play;
wire         init;
wire         flip_x;
wire         flip_y;
wire   [3:0] speed_x;
wire   [3:0] speed_y;
reg    [9:0] ball_x;
reg    [9:0] ball_y;
reg          dir_x;
reg          dir_y;

localparam [9:0] X_INIT = 10'd316;
localparam [9:0] Y_INIT = 10'd236;

wire         move;
wire         new_dir_x;
wire         new_dir_y;
wire   [9:0] sx;
wire   [9:0] sy;
reg    [9:0] ball_x_next;
reg    [9:0] ball_y_next;

assign move      = (frame_tick == 1'b1 && play == 1'b1) ? 1'b1 : 1'b0;

assign new_dir_x = (flip_x == 1'b1) ? ~dir_x : dir_x;
assign new_dir_y = (flip_y == 1'b1) ? ~dir_y : dir_y;

assign sx        = {6'd0, speed_x};
assign sy        = {6'd0, speed_y};

always @(*) begin
        ball_x_next = ball_x;
        if      (move == 1'b1 && new_dir_x == 1'b1)  ball_x_next = ball_x + sx;
        else if (move == 1'b1 && ball_x >= sx)       ball_x_next = ball_x - sx;
        else if (move == 1'b1)                       ball_x_next = 10'd0;
end

always @(*) begin
        ball_y_next = ball_y;
        if      (move == 1'b1 && new_dir_y == 1'b1)  ball_y_next = ball_y + sy;
        else if (move == 1'b1 && ball_y >= sy)       ball_y_next = ball_y - sy;
        else if (move == 1'b1)                       ball_y_next = 10'd0;
end

always @(posedge clk or negedge rst_n) begin
        if (rst_n == 1'b0) begin
                ball_x <= X_INIT;
                ball_y <= Y_INIT;
                dir_x  <= 1'b1;
                dir_y  <= 1'b1;
        end
        else if (init == 1'b1) begin
                ball_x <= X_INIT;
                ball_y <= Y_INIT;
                dir_x  <= 1'b1;
                dir_y  <= 1'b1;
        end
        else if (move == 1'b1) begin
                ball_x <= ball_x_next;
                ball_y <= ball_y_next;
                dir_x  <= new_dir_x;
                dir_y  <= new_dir_y;
        end
end

endmodule
